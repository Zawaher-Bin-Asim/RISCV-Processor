// =============================================================
// Copyright (c) 2026 <Zawaher Bin Asim>
//
// SPDX-License-Identifier: Apache-2.0
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at:
//
//     https://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND,
// either express or implied.
// See the License for the specific language governing
// permissions and limitations under the License.
// =============================================================

// =============================================================
// RISC-V Processor Datapath
// =============================================================
// Responsibilities:
//   1. Connect the IF, ID, EX, MEM, and WB datapath components.
//   2. Maintain the pipeline registers between stages.
//   3. Integrate hazard detection and operand forwarding.
//   4. Connect the load/store path to data memory.
//   5. Integrate machine-level CSR and interrupt handling.
//
// Submodules:
//   - mkr_if_stage        : Instruction fetch and PC control.
//   - mkr_id_stage        : Register-file reads and immediate generation.
//   - mkr_ex_stage        : ALU execution and branch comparison.
//   - mkr_hazard_unit    : Forwarding selection, stalls, and flushes.
//   - mkr_forwarding_mux : Selects forwarded operands.
//   - mkr_lsu             : Data-memory address and data path.
//   - mkr_data_mem        : Data memory.
//   - mkr_csr_regfile     : Machine-level CSR and interrupt state.
//   - mkr_wb_stage        : Register write-back selection.
// =============================================================

module mkr_datapath
    import mkr_pkg::*;
    import mkr_pipe_pkg::*;
(
    // Clock and reset
    input  logic                  clk_i,
    input  logic                  rst_ni,

    // Control-unit inputs
    input  logic [width_alu-1:0]  alu_op_i,
    input  logic                  reg_wr_i,
    input  logic                  csr_reg_wr_i,
    input  logic                  csr_reg_rd_i,
    input  logic                  is_mret_i,
    input  logic                  reg_wr_e_i,
    input  logic                  reg_wr_m_i,
    input  logic                  rs1_sel_i,
    input  logic                  rs2_sel_i,
    input  logic                  rd_en_i,
    input  logic                  wr_en_i,
    input  logic                  enable_f_i,
    input  logic                  enable_pc_i,
    input  logic                  uses_rs1_d_i,
    input  logic                  uses_rs2_d_i,
    input  logic [1:0]            wb_sel_i,

    // Machine-level interrupt inputs (synchronous to clk_i)
    input  logic                  irq_software_i,
    input  logic                  irq_timer_i,
    input  logic                  irq_external_i,

    // Datapath outputs
    output logic [width-1:0]      alu_out_o,
    output logic [width-1:0]      fetch_instruction_o,

    // Connect to mkr_control_unit.flush_id_ex_i
    output logic                  flush_id_ex_o
);

    // ---------------------------------------------------------
    // Pipeline and Datapath Signals
    // ---------------------------------------------------------

    logic [width-1:0] instruction;
    logic [width-1:0] pc_out;
    logic [width-1:0] pc_plus;

    logic [width-1:0] rdata1;
    logic [width-1:0] rdata2;
    logic [width-1:0] imm_out;
    logic [width-1:0] mem_out;
    logic [width-1:0] wb_out;

    logic [width-1:0] forward_a_mux;
    logic [width-1:0] forward_b_mux;
    logic [width-1:0] mem_forward_data;

    logic [width-1:0] lsu_write_data;
    logic [width-1:0] lsu_address;
    logic             lsu_we;
    logic             lsu_re;

    logic             branch_taken;
    logic             stall_f;
    logic             stall_d;
    logic             flush_e;
    logic             flush_d;

    logic [1:0]       forward_a;
    logic [1:0]       forward_b;

    logic [width-1:0] csr_excep_pc;
    logic [width-1:0] csr_rd_data;
    logic             excep_taken;

    logic [width_alu:0] rs1_e;
    logic [width_alu:0] rs2_e;
    logic [width_alu:0] rs1_d;
    logic [width_alu:0] rs2_d;
    logic [width_alu:0] rd_e;
    logic [width_alu:0] rd_m;
    logic [width_alu:0] rd_w;

    mkr_pipe_fetch_t   pip_dp_fetch;
    mkr_pipe_decode_t  pip_dp_decode;
    mkr_pipe_execute_t pip_dp_execute;
    mkr_pipe_memory_t  pip_dp_memory;

    assign fetch_instruction_o = pip_dp_fetch.instruction_f;
    assign pc_plus             = pc_out + 4;

    assign rs1_e = pip_dp_decode.instruction_d[19:15];
    assign rs2_e = pip_dp_decode.instruction_d[24:20];
    assign rs1_d = pip_dp_fetch.instruction_f[19:15];
    assign rs2_d = pip_dp_fetch.instruction_f[24:20];
    assign rd_e  = pip_dp_decode.instruction_d[11:7];
    assign rd_m  = pip_dp_execute.instruction_e[11:7];
    assign rd_w  = pip_dp_memory.instruction_m[11:7];

    // Keep datapath and control-unit ID/EX entries synchronized.
    assign flush_id_ex_o = flush_e;

    // ---------------------------------------------------------
    // Instruction Fetch Stage
    // ---------------------------------------------------------

    mkr_if_stage Fetch (
        .clk_i          (clk_i),
        .rst_ni         (rst_ni),
        .enable_pc_i    (enable_pc_i),
        .stall_f_i      (stall_f),
        .branch_taken_i (branch_taken),
        .excep_taken_i  (excep_taken),
        .pc_plus_i      (pc_plus),
        .alu_out_i      (alu_out_o),
        .csr_excep_i    (csr_excep_pc),
        .instruction_o  (instruction),
        .pc_out_o       (pc_out)
    );

    // IF/ID: a redirect flushes the fetched instruction; a load-use
    // stall holds the current instruction and its associated PC.
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            pip_dp_fetch.pc_out_f      <= '0;
            pip_dp_fetch.instruction_f <= 32'h0000_0013;
        end
        else if (flush_d) begin
            pip_dp_fetch.pc_out_f      <= '0;
            pip_dp_fetch.instruction_f <= 32'h0000_0013;
        end
        else if (enable_f_i && !stall_d) begin
            pip_dp_fetch.pc_out_f      <= pc_out;
            pip_dp_fetch.instruction_f <= instruction;
        end
    end

    // ---------------------------------------------------------
    // Instruction Decode Stage
    // ---------------------------------------------------------

    mkr_id_stage Decode (
        .instruction_i  (pip_dp_fetch.instruction_f),
        .address_wr_i   (pip_dp_memory.instruction_m[11:7]),
        .wb_out_i       (wb_out),
        .clk_i          (clk_i),
        .rst_ni         (rst_ni),
        .reg_wr_i       (reg_wr_i),
        .rdata1_o       (rdata1),
        .rdata2_o       (rdata2),
        .imm_out_o      (imm_out)
    );

    // ID/EX: flush inserts a NOP. During a load-use stall, IF/ID
    // is held and this register receives a bubble.
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni || flush_e) begin
            pip_dp_decode.rdata1_d      <= '0;
            pip_dp_decode.rdata2_d      <= '0;
            pip_dp_decode.imm_out_d     <= '0;
            pip_dp_decode.pc_out_d      <= '0;
            pip_dp_decode.instruction_d <= 32'h0000_0013;
        end
        else begin
            pip_dp_decode.instruction_d <= pip_dp_fetch.instruction_f;
            pip_dp_decode.rdata1_d      <= rdata1;
            pip_dp_decode.rdata2_d      <= rdata2;
            pip_dp_decode.imm_out_d     <= imm_out;
            pip_dp_decode.pc_out_d      <= pip_dp_fetch.pc_out_f;
        end
    end

    // ---------------------------------------------------------
    // Hazard Detection and Forwarding Unit
    // ---------------------------------------------------------
    // Source-usage flags are generated by the control unit from
    // the IF/ID instruction and prevent immediate fields from
    // being mistaken for source-register indexes.

    mkr_hazard_unit HAZARD_UNIT (
        .branch_taken_i       (branch_taken),
        .exception_taken_i    (excep_taken),
        .instruction_he_i     (pip_dp_decode.instruction_d),
        .rs1_e_i              (rs1_e),
        .rs2_e_i              (rs2_e),
        .rd_m_i               (rd_m),
        .rd_w_i               (rd_w),
        .reg_wr_mem_i         (reg_wr_e_i),
        .reg_wr_wb_i          (reg_wr_m_i),
        .rs1_d_i              (rs1_d),
        .rs2_d_i              (rs2_d),
        .uses_rs1_d_i         (uses_rs1_d_i),
        .uses_rs2_d_i         (uses_rs2_d_i),
        .rd_e_i               (rd_e),
        .forward_a_o          (forward_a),
        .forward_b_o          (forward_b),
        .stall_f_o            (stall_f),
        .stall_d_o            (stall_d),
        .flush_e_o            (flush_e),
        .flush_d_o            (flush_d)
    );

    // ---------------------------------------------------------
	// MEM-Stage Forwarding Result Selection
	// ---------------------------------------------------------
	// This logic ensures that the forwarding unit provides the
	// correct result of the instruction currently in the MEM stage.
	//
	// Since different instructions generate their final results
	// from different sources, forwarding only the ALU output would
	// produce incorrect values for load, jump, and CSR instructions.
	//
	// Therefore, this logic selects the actual value that will be
	// written into the destination register (rd), allowing dependent
	// instructions in the EX stage to receive the correct data
	// without unnecessarily waiting for the WB stage.
	// ---------------------------------------------------------

    always_comb begin
        case (pip_dp_execute.instruction_e[6:0])
            LOAD: begin
                mem_forward_data = mem_out;
            end

            JAL, JALR: begin
                mem_forward_data = pip_dp_execute.pc_out_e + 4;
            end

            CSR: begin
                mem_forward_data = csr_rd_data;
            end

            default: begin
                mem_forward_data = pip_dp_execute.alu_out_e;
            end
        endcase
    end

    mkr_forwarding_mux FORWARDING_MUX_A (
        .mem_i  (mem_forward_data),
        .wb_i   (wb_out),
        .in_i   (pip_dp_decode.rdata1_d),
        .sel_i  (forward_a),
        .out_o  (forward_a_mux)
    );

    mkr_forwarding_mux FORWARDING_MUX_B (
        .mem_i  (mem_forward_data),
        .wb_i   (wb_out),
        .in_i   (pip_dp_decode.rdata2_d),
        .sel_i  (forward_b),
        .out_o  (forward_b_mux)
    );

    // ---------------------------------------------------------
    // Execute Stage
    // ---------------------------------------------------------

    mkr_ex_stage Execute (
        .instruction_i  (pip_dp_decode.instruction_d),
        .rdata1_i       (forward_a_mux),
        .rdata2_i       (forward_b_mux),
        .pc_out_i       (pip_dp_decode.pc_out_d),
        .imm_out_i      (pip_dp_decode.imm_out_d),
        .rs1_sel_i      (rs1_sel_i),
        .rs2_sel_i      (rs2_sel_i),
        .alu_op_i       (alu_op_i),
        .alu_out_o      (alu_out_o),
        .branch_taken_o (branch_taken)
    );

    // EX/MEM: preserve the instruction, operands, and results for MEM.
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            pip_dp_execute.instruction_e   <= '0;
            pip_dp_execute.rdata2_e        <= '0;
            pip_dp_execute.alu_out_e       <= '0;
            pip_dp_execute.pc_out_e        <= '0;
            pip_dp_execute.forward_a_mux_e <= '0;
            pip_dp_execute.imm_out_e       <= '0;
        end
        else begin
            pip_dp_execute.instruction_e   <= pip_dp_decode.instruction_d;
            pip_dp_execute.rdata2_e        <= forward_b_mux;
            pip_dp_execute.alu_out_e       <= alu_out_o;
            pip_dp_execute.pc_out_e        <= pip_dp_decode.pc_out_d;
            pip_dp_execute.forward_a_mux_e <= forward_a_mux;
            pip_dp_execute.imm_out_e       <= pip_dp_decode.imm_out_d;
        end
    end

    // ---------------------------------------------------------
    // Load/Store Unit and Data Memory
    // ---------------------------------------------------------
    // The control unit decodes LOAD/STORE. The LSU forwards the
    // registered enables, effective address, and store data.

    mkr_lsu LSU (
        .data_i         (pip_dp_execute.rdata2_e),
        .dbus_address_i (pip_dp_execute.alu_out_e),
        .rd_en_i        (rd_en_i),
        .wr_en_i        (wr_en_i),
        .we_o           (lsu_we),
        .re_o           (lsu_re),
        .input_data_o   (lsu_write_data),
        .reg_address_o  (lsu_address)
    );

    mkr_data_mem Memory (
        .addr_i     (lsu_address),
        .data_in_i  (lsu_write_data),
        .clk_i      (clk_i),
        .rd_en_i    (lsu_re),
        .wr_en_i    (lsu_we),
        .func3_i    (pip_dp_execute.instruction_e[14:12]),
        .mem_out_o  (mem_out)
    );

    // ---------------------------------------------------------
    // CSR and Machine Interrupts
    // ---------------------------------------------------------
    // CSRRW supplies rs1 as CSR write data and receives the old
    // CSR value through the read-data/write-back path.

    mkr_csr_regfile CSR_REG_FILE (
        .clk_i           (clk_i),
        .rst_ni          (rst_ni),
        .pc_i            (pip_dp_execute.pc_out_e),
        .wdata_i         (pip_dp_execute.forward_a_mux_e),
        .address_i       (pip_dp_execute.imm_out_e[11:0]),
        .reg_wr_i        (csr_reg_wr_i),
        .reg_rd_i        (csr_reg_rd_i),
        .is_mret_i       (is_mret_i),
        .irq_software_i  (irq_software_i),
        .irq_timer_i     (irq_timer_i),
        .irq_external_i  (irq_external_i),
        .excep_taken_o   (excep_taken),
        .excep_pc_o      (csr_excep_pc),
        .rd_data_o       (csr_rd_data)
    );

    // ---------------------------------------------------------
    // MEM/WB Pipeline Register
    // ---------------------------------------------------------

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            pip_dp_memory.instruction_m <= '0;
            pip_dp_memory.mem_out_m     <= '0;
            pip_dp_memory.alu_out_m     <= '0;
            pip_dp_memory.pc_plus_m     <= '0;
            pip_dp_memory.csr_rd_data_m <= '0;
        end
        else begin
            pip_dp_memory.instruction_m <= pip_dp_execute.instruction_e;
            pip_dp_memory.mem_out_m     <= mem_out;
            pip_dp_memory.alu_out_m     <= pip_dp_execute.alu_out_e;
            pip_dp_memory.pc_plus_m     <= pip_dp_execute.pc_out_e + 4;
            pip_dp_memory.csr_rd_data_m <= csr_rd_data;
        end
    end

    // ---------------------------------------------------------
    // Write-Back Stage
    // ---------------------------------------------------------

    mkr_wb_stage WriteBack (
        .a_i    (pip_dp_memory.mem_out_m),
        .b_i    (pip_dp_memory.alu_out_m),
        .c_i    (pip_dp_memory.pc_plus_m),
        .d_i    (pip_dp_memory.csr_rd_data_m),
        .sel_i  (wb_sel_i),
        .out_o  (wb_out)
    );

endmodule