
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
// Control Unit
// =============================================================
// Responsibilities:
//   1. Decode instructions using opcode, funct3, and funct7 fields.
//   2. Generate ALU, operand-selection, memory, and write-back controls.
//   3. Identify source registers used by the decode-stage instruction.
//   4. Generate CSRRW and MRET control signals.
//   5. Pipeline control signals and flush ID/EX controls with the datapath.
//
// Supported CSR instructions:
//   - CSRRW
//   - MRET
//
// Submodules:
//   - None.
// =============================================================

module mkr_control_unit
    import mkr_pkg::*;
(
    // Clock and reset
    input  logic                 clk_i,
    input  logic                 rst_ni,

    // Instruction and pipeline control
    input  logic [width-1:0]     instruction_i,
    input  logic                 flush_id_ex_i,

    // Control outputs
    output logic [width_alu-1:0] alu_op_o,
    output logic                 reg_wr_o,
    output logic                 reg_wr_e_o,
    output logic                 reg_wr_m_o,
    output logic                 wr_en_o,
    output logic                 rd_en_o,
    output logic                 rs1_sel_o,
    output logic                 rs2_sel_o,
    output logic                 csr_reg_wr_o,
    output logic                 csr_reg_rd_o,
    output logic                 is_mret_o,

    // Source-register usage for load-use hazard detection
    output logic                 uses_rs1_d_o,
    output logic                 uses_rs2_d_o,

    // Write-back selection
    output logic [1:0]           wb_sel_o
);

    // ---------------------------------------------------------
    // Instruction Fields
    // ---------------------------------------------------------

    logic [6:0] opcode;
    logic [6:0] func7;
    logic [2:0] func3;

    // ---------------------------------------------------------
    // Combinational Decode Controls
    // ---------------------------------------------------------

    logic                  rd_en_d;
    logic                  wr_en_d;
    logic                  reg_wr_d;
    logic                  rs1_sel_d;
    logic                  rs2_sel_d;
    logic                  csr_rd;
    logic                  csr_wr;
    logic                  csr_is_mret;
    logic [1:0]            wb_sel_d;
    logic [width_alu-1:0]  alu_op_d;

    // ---------------------------------------------------------
    // Decode-to-Execute Control Registers
    // ---------------------------------------------------------

    logic                  rd_en_d_reg;
    logic                  wr_en_d_reg;
    logic                  reg_wr_d_reg;
    logic                  rs1_sel_d_reg;
    logic                  rs2_sel_d_reg;
    logic                  csr_reg_rd_d;
    logic                  csr_reg_wr_d;
    logic                  is_mret_d;
    logic [1:0]            wb_sel_d_reg;
    logic [width_alu-1:0]  alu_op_d_reg;

    // ---------------------------------------------------------
    // Execute- and Memory-Stage Control Registers
    // ---------------------------------------------------------

    logic                  rd_en_e;
    logic                  wr_en_e;
    logic                  csr_reg_rd_e;
    logic                  csr_reg_wr_e;
    logic                  is_mret_e;
    logic [1:0]            wb_sel_e;
    logic [1:0]            wb_sel_m;

    // ---------------------------------------------------------
    // Instruction Decode and Control Generation
    // ---------------------------------------------------------

    always_comb begin
        opcode = instruction_i[6:0];
        func7  = instruction_i[31:25];
        func3  = instruction_i[14:12];

        // Safe defaults for unsupported instructions/encodings.
        rd_en_d     = 1'b0;
        wr_en_d     = 1'b0;
        reg_wr_d    = 1'b0;
        rs1_sel_d   = 1'b0;
        rs2_sel_d   = 1'b0;
        csr_rd      = 1'b0;
        csr_wr      = 1'b0;
        csr_is_mret = 1'b0;
        wb_sel_d    = 2'b01;
        alu_op_d    = ADD;

        case (opcode)

            // R-type arithmetic and logical instructions
            R_TYPE: begin
                case (func7)
                    7'b000_0000: begin
                        case (func3)
                            3'b000: begin alu_op_d = ADD;  reg_wr_d = 1'b1; end
                            3'b001: begin alu_op_d = SLL;  reg_wr_d = 1'b1; end
                            3'b010: begin alu_op_d = SLT;  reg_wr_d = 1'b1; end
                            3'b011: begin alu_op_d = SLTU; reg_wr_d = 1'b1; end
                            3'b100: begin alu_op_d = XOR;  reg_wr_d = 1'b1; end
                            3'b101: begin alu_op_d = SRL;  reg_wr_d = 1'b1; end
                            3'b110: begin alu_op_d = OR;   reg_wr_d = 1'b1; end
                            3'b111: begin alu_op_d = AND;  reg_wr_d = 1'b1; end
                            default: begin end
                        endcase
                    end

                    7'b010_0000: begin
                        case (func3)
                            3'b000: begin alu_op_d = SUB; reg_wr_d = 1'b1; end
                            3'b101: begin alu_op_d = SRA; reg_wr_d = 1'b1; end
                            default: begin end
                        endcase
                    end

                    default: begin end
                endcase
            end

            // I-type arithmetic and logical instructions
            I_TYPE: begin
                rs1_sel_d = 1'b0;
                rs2_sel_d = 1'b1;

                case (func3)
                    3'b000: begin alu_op_d = ADD;  reg_wr_d = 1'b1; end
                    3'b010: begin alu_op_d = SLT;  reg_wr_d = 1'b1; end
                    3'b011: begin alu_op_d = SLTU; reg_wr_d = 1'b1; end
                    3'b100: begin alu_op_d = XOR;  reg_wr_d = 1'b1; end
                    3'b110: begin alu_op_d = OR;   reg_wr_d = 1'b1; end
                    3'b111: begin alu_op_d = AND;  reg_wr_d = 1'b1; end

                    3'b001: begin
                        if (func7 == 7'b000_0000) begin
                            alu_op_d = SLL;
                            reg_wr_d = 1'b1;
                        end
                    end

                    3'b101: begin
                        if (func7 == 7'b000_0000) begin
                            alu_op_d = SRL;
                            reg_wr_d = 1'b1;
                        end
                        else if (func7 == 7'b010_0000) begin
                            alu_op_d = SRA;
                            reg_wr_d = 1'b1;
                        end
                    end

                    default: begin end
                endcase
            end

            // Load instructions
            LOAD: begin
                rd_en_d   = 1'b1;
                reg_wr_d  = 1'b1;
                wb_sel_d  = 2'b00;
                rs1_sel_d = 1'b0;
                rs2_sel_d = 1'b1;
                alu_op_d  = ADD;
            end

            // Store instructions
            S_TYPE: begin
                wr_en_d   = 1'b1;
                rs1_sel_d = 1'b0;
                rs2_sel_d = 1'b1;
                alu_op_d  = ADD;
            end

            // Conditional branches
            B_TYPE: begin
                rs1_sel_d = 1'b1;
                rs2_sel_d = 1'b1;
                alu_op_d  = ADD;
            end

            // Load upper immediate
            LUI: begin
                reg_wr_d  = 1'b1;
                rs1_sel_d = 1'b1;
                rs2_sel_d = 1'b1;
                alu_op_d  = UPPER;
            end

            // Add upper immediate to PC
            AUIPC: begin
                reg_wr_d  = 1'b1;
                rs1_sel_d = 1'b1;
                rs2_sel_d = 1'b1;
                alu_op_d  = ADD;
            end

            // Jump and link
            JAL: begin
                reg_wr_d  = 1'b1;
                wb_sel_d  = 2'b10;
                rs1_sel_d = 1'b1;
                rs2_sel_d = 1'b1;
                alu_op_d  = ADD;
            end

            // Jump and link register
            JALR: begin
                reg_wr_d  = 1'b1;
                wb_sel_d  = 2'b10;
                rs1_sel_d = 1'b0;
                rs2_sel_d = 1'b1;
                alu_op_d  = ADD;
            end

            // CSRRW and MRET
            CSR: begin
                if (func3 == 3'b001) begin
                    // CSRRW always writes the CSR. A GPR read/write
                    // is suppressed when rd is x0, as required.
                    csr_wr    = 1'b1;
                    csr_rd    = (instruction_i[11:7] != 5'd0);
                    reg_wr_d  = (instruction_i[11:7] != 5'd0);
                    wb_sel_d  = 2'b11;
                    rs1_sel_d = 1'b0;
                    rs2_sel_d = 1'b1;
                end
                else if (instruction_i == 32'h3020_0073) begin
                    // Exact MRET instruction encoding.
                    csr_is_mret = 1'b1;
                end
            end

            default: begin end

        endcase
    end

    // ---------------------------------------------------------
    // Decode-Stage Source Register Usage
    // ---------------------------------------------------------
    // These outputs describe the instruction currently presented
    // to the control unit (normally the IF/ID instruction). The
    // hazard unit uses them to avoid comparing immediate fields
    // as though they were source-register indexes.

    always_comb begin
        uses_rs1_d_o = 1'b0;
        uses_rs2_d_o = 1'b0;

        case (instruction_i[6:0])
            R_TYPE, S_TYPE, B_TYPE: begin
                uses_rs1_d_o = 1'b1;
                uses_rs2_d_o = 1'b1;
            end

            I_TYPE, LOAD, JALR: begin
                uses_rs1_d_o = 1'b1;
            end

            CSR: begin
                if (instruction_i[14:12] == 3'b001) begin
                    uses_rs1_d_o = 1'b1; // CSRRW
                end
            end

            default: begin end
        endcase
    end

    // ---------------------------------------------------------
    // Decode-to-Execute Control Registers
    // ---------------------------------------------------------
    // flush_id_ex_i clears controls belonging to the instruction
    // being removed from the ID/EX datapath register.

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni || flush_id_ex_i) begin
            rd_en_d_reg   <= 1'b0;
            wr_en_d_reg   <= 1'b0;
            wb_sel_d_reg  <= 2'b01;
            reg_wr_d_reg  <= 1'b0;
            rs1_sel_d_reg <= 1'b0;
            rs2_sel_d_reg <= 1'b0;
            csr_reg_rd_d  <= 1'b0;
            csr_reg_wr_d  <= 1'b0;
            is_mret_d     <= 1'b0;
            alu_op_d_reg  <= ADD;
        end
        else begin
            rd_en_d_reg   <= rd_en_d;
            wr_en_d_reg   <= wr_en_d;
            wb_sel_d_reg  <= wb_sel_d;
            reg_wr_d_reg  <= reg_wr_d;
            rs1_sel_d_reg <= rs1_sel_d;
            rs2_sel_d_reg <= rs2_sel_d;
            csr_reg_rd_d  <= csr_rd;
            csr_reg_wr_d  <= csr_wr;
            is_mret_d     <= csr_is_mret;
            alu_op_d_reg  <= alu_op_d;
        end
    end

    // ---------------------------------------------------------
    // Execute-Stage Control Registers
    // ---------------------------------------------------------

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            rd_en_e      <= 1'b0;
            wr_en_e      <= 1'b0;
            wb_sel_e     <= 2'b01;
            reg_wr_e_o   <= 1'b0;
            csr_reg_rd_e <= 1'b0;
            csr_reg_wr_e <= 1'b0;
            is_mret_e    <= 1'b0;
        end
        else begin
            rd_en_e      <= rd_en_d_reg;
            wr_en_e      <= wr_en_d_reg;
            wb_sel_e     <= wb_sel_d_reg;
            reg_wr_e_o   <= reg_wr_d_reg;
            csr_reg_rd_e <= csr_reg_rd_d;
            csr_reg_wr_e <= csr_reg_wr_d;
            is_mret_e    <= is_mret_d;
        end
    end

    // ---------------------------------------------------------
    // Memory-Stage Control Registers
    // ---------------------------------------------------------

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            wb_sel_m   <= 2'b01;
            reg_wr_m_o <= 1'b0;
        end
        else begin
            wb_sel_m   <= wb_sel_e;
            reg_wr_m_o <= reg_wr_e_o;
        end
    end

    // ---------------------------------------------------------
    // Output Assignments
    // ---------------------------------------------------------

    assign rd_en_o      = rd_en_e;
    assign wr_en_o      = wr_en_e;
    assign wb_sel_o     = wb_sel_m;
    assign reg_wr_o     = reg_wr_m_o;

    assign rs1_sel_o    = rs1_sel_d_reg;
    assign rs2_sel_o    = rs2_sel_d_reg;
    assign alu_op_o     = alu_op_d_reg;

    assign csr_reg_wr_o = csr_reg_wr_e;
    assign csr_reg_rd_o = csr_reg_rd_e;
    assign is_mret_o    = is_mret_e;

endmodule