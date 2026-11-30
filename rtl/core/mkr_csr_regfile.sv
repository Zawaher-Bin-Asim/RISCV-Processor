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
// CSR Register File
// =============================================================
// Responsibilities:
//   1. Provide CSRRW read and write access to the implemented CSRs.
//   2. Maintain machine interrupt enable and status state.
//   3. Track software, timer, and external interrupt-pending inputs.
//   4. Generate interrupt trap cause and trap-vector address.
//   5. Save the interrupt return PC and support MRET.
//
// Implemented CSRs:
//   - MSTATUS, MIE, MIP, MTVEC, MEPC, and MCAUSE.
//
// Interrupt priority:
//   - Machine external, machine software, machine timer.
//
// This implementation assumes a machine-mode-only core and
// 32-bit, non-compressed instructions.
// =============================================================

module mkr_csr_regfile
    import mkr_pkg::*;
    import mkr_csr_pkg::*;
(
    // Clock and reset
    input  logic                  clk_i,
    input  logic                  rst_ni,

    // CSR access interface
    input  logic [width-1:0]      pc_i,
    input  logic [width-1:0]      wdata_i,
    input  logic [addr_width-1:0] address_i,
    input  logic                  reg_wr_i,
    input  logic                  reg_rd_i,
    input  logic                  is_mret_i,

    // Machine-level interrupt inputs (synchronous to clk_i)
    input  logic                  irq_software_i,
    input  logic                  irq_timer_i,
    input  logic                  irq_external_i,

    // Trap outputs
    output logic                  excep_taken_o,
    output logic [width-1:0]     excep_pc_o,
    output logic [width-1:0]     rd_data_o
);

    // ---------------------------------------------------------
    // CSR Storage and Internal Signals
    // ---------------------------------------------------------

    logic [width-1:0] csr_mstatus_reg;
    logic [width-1:0] csr_mie_reg;
    logic [width-1:0] csr_mcause_reg;
    logic [width-1:0] csr_mepc_reg;
    logic [width-1:0] csr_mtvec_reg;
    logic [width-1:0] csr_mip_value;

    logic csr_mstatus_wr_flag;
    logic csr_mie_wr_flag;
    logic csr_mcause_wr_flag;
    logic csr_mepc_wr_flag;
    logic csr_mtvec_wr_flag;

    logic               interrupt_occured;
    logic [4:0]         interrupt_cause;
    logic [width-1:0]   mtvec_base;
    logic [width-1:0]   vector_offset;
    logic [width-1:0]   vector_address;

    // ---------------------------------------------------------
    // Interrupt Pending and Priority
    // ---------------------------------------------------------
    // MIP bits are driven by the platform interrupt inputs.
    // The implemented external pending bits are read-only here.

    always_comb begin
        csr_mip_value = '0;
        csr_mip_value[3]  = irq_software_i; // MSIP
        csr_mip_value[7]  = irq_timer_i;    // MTIP
        csr_mip_value[11] = irq_external_i; // MEIP
    end

    // Machine interrupt priority: MEI, MSI, then MTI.
    always_comb begin
        interrupt_cause = 5'd0;

        if (irq_external_i && csr_mie_reg[11]) begin
            interrupt_cause = 5'd11;
        end
        else if (irq_software_i && csr_mie_reg[3]) begin
            interrupt_cause = 5'd3;
        end
        else if (irq_timer_i && csr_mie_reg[7]) begin
            interrupt_cause = 5'd7;
        end
    end

    assign interrupt_occured = csr_mstatus_reg[3] &&
                               ((irq_external_i && csr_mie_reg[11]) ||
                                (irq_software_i && csr_mie_reg[3]) ||
                                (irq_timer_i && csr_mie_reg[7]));

    assign excep_taken_o = is_mret_i || interrupt_occured;

    // ---------------------------------------------------------
    // Trap Vector Generation
    // ---------------------------------------------------------
    // MTVEC mode 0 uses the base address for all traps.
    // MTVEC mode 1 adds 4*cause for interrupt vectors.

    assign mtvec_base    = {csr_mtvec_reg[width-1:2], 2'b00};
    assign vector_offset = {{(width-7){1'b0}}, interrupt_cause, 2'b00};
    assign vector_address = mtvec_base + vector_offset;

    always_comb begin
        if (is_mret_i) begin
            excep_pc_o = csr_mepc_reg;
        end
        else if (interrupt_occured && csr_mtvec_reg[0]) begin
            excep_pc_o = vector_address;
        end
        else begin
            excep_pc_o = mtvec_base;
        end
    end

    // ---------------------------------------------------------
    // CSR Read Logic
    // ---------------------------------------------------------
    // CSRRW with rd=x0 suppresses the CSR read in the control unit.

    always_comb begin
        rd_data_o = '0;

        if (reg_rd_i) begin
            case (address_i)
                mstatus: begin
                    rd_data_o[3]     = csr_mstatus_reg[3];
                    rd_data_o[7]     = csr_mstatus_reg[7];
                    rd_data_o[12:11] = csr_mstatus_reg[12:11];
                end

                mie: begin
                    rd_data_o[3]  = csr_mie_reg[3];
                    rd_data_o[7]  = csr_mie_reg[7];
                    rd_data_o[11] = csr_mie_reg[11];
                end

                mtvec:  rd_data_o = csr_mtvec_reg;
                mepc:   rd_data_o = csr_mepc_reg;
                mcause: rd_data_o = csr_mcause_reg;
                mip:    rd_data_o = csr_mip_value;

                default: rd_data_o = '0;
            endcase
        end
    end

    // ---------------------------------------------------------
    // CSR Write Address Decoding
    // ---------------------------------------------------------

    always_comb begin
        csr_mstatus_wr_flag = 1'b0;
        csr_mie_wr_flag     = 1'b0;
        csr_mtvec_wr_flag   = 1'b0;
        csr_mepc_wr_flag    = 1'b0;
        csr_mcause_wr_flag  = 1'b0;

        if (reg_wr_i) begin
            case (address_i)
                mstatus: csr_mstatus_wr_flag = 1'b1;
                mie:     csr_mie_wr_flag     = 1'b1;
                mtvec:   csr_mtvec_wr_flag   = 1'b1;
                mepc:    csr_mepc_wr_flag    = 1'b1;
                mcause:  csr_mcause_wr_flag  = 1'b1;
                default: begin end
            endcase
        end
    end

    // ---------------------------------------------------------
    // MSTATUS Register
    // ---------------------------------------------------------
    // MIE is saved into MPIE on trap entry and restored on MRET.
    // MPP is set to machine mode because this core implements M-mode only.

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            csr_mstatus_reg <= '0;
            csr_mstatus_reg[12:11] <= 2'b11;
        end
        else if (is_mret_i) begin
            csr_mstatus_reg[3]     <= csr_mstatus_reg[7];
            csr_mstatus_reg[7]     <= 1'b1;
            csr_mstatus_reg[12:11] <= 2'b11;
        end
        else if (interrupt_occured) begin
            csr_mstatus_reg[7]     <= csr_mstatus_reg[3];
            csr_mstatus_reg[3]     <= 1'b0;
            csr_mstatus_reg[12:11] <= 2'b11;
        end
        else if (csr_mstatus_wr_flag) begin
            csr_mstatus_reg[3]     <= wdata_i[3];
            csr_mstatus_reg[7]     <= wdata_i[7];
            csr_mstatus_reg[12:11] <= 2'b11;
        end
    end

    // ---------------------------------------------------------
    // MIE Register
    // ---------------------------------------------------------
    // Implements machine software, timer, and external enables.

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            csr_mie_reg <= '0;
        end
        else if (csr_mie_wr_flag) begin
            csr_mie_reg[3]  <= wdata_i[3];
            csr_mie_reg[7]  <= wdata_i[7];
            csr_mie_reg[11] <= wdata_i[11];
        end
    end

    // ---------------------------------------------------------
    // MTVEC Register
    // ---------------------------------------------------------
    // Supports direct mode (0) and vectored mode (1).
    // MTVEC[1] is reserved and is written as zero.

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            csr_mtvec_reg <= '0;
        end
        else if (csr_mtvec_wr_flag) begin
            csr_mtvec_reg <= {wdata_i[width-1:2], 1'b0, wdata_i[0]};
        end
    end

    // ---------------------------------------------------------
    // MEPC Register
    // ---------------------------------------------------------
    // Save the interrupted instruction PC on trap entry.
    // CSRRW can also write MEPC. Low two bits are cleared because
    // this implementation uses fixed 32-bit instructions.

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            csr_mepc_reg <= '0;
        end
        else if (interrupt_occured) begin
            csr_mepc_reg <= {pc_i[width-1:2], 2'b00};
        end
        else if (csr_mepc_wr_flag) begin
            csr_mepc_reg <= {wdata_i[width-1:2], 2'b00};
        end
    end

    // ---------------------------------------------------------
    // MCAUSE Register
    // ---------------------------------------------------------
    // The interrupt flag is stored in the most-significant bit;
    // the selected machine interrupt cause is stored in the low bits.

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            csr_mcause_reg <= '0;
        end
        else if (interrupt_occured) begin
            csr_mcause_reg <= {1'b1, {(width-6){1'b0}}, interrupt_cause};
        end
        else if (csr_mcause_wr_flag) begin
            csr_mcause_reg <= wdata_i;
        end
    end

endmodule