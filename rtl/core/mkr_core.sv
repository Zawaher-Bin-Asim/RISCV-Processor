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
// RISC-V Processor Core
// =============================================================
// Responsibilities:
//   1. Integrate the processor datapath and control unit.
//   2. Route the fetched instruction to the control unit.
//   3. Route decoded control signals to the datapath.
//   4. Connect source-register usage information to hazard detection.
//   5. Connect ID/EX flush feedback between datapath and control unit.
//   6. Pass machine-level software, timer, and external interrupts
//      from the platform to the datapath/CSR subsystem.
//
// Submodules:
//   - mkr_datapath    : Five-stage processor datapath, pipeline,
//                       hazard handling, forwarding, memory, and CSR.
//   - mkr_control_unit: Instruction decoding and pipelined controls.
//
// Interrupt inputs are expected to be synchronous to clk_i. Any
// asynchronous interrupt source must be synchronized before it
// reaches this core.
// =============================================================

module mkr_core
    import mkr_pkg::*;
(
    // Clock, reset, and pipeline enables
    input  logic                 clk_i,
    input  logic                 rst_ni,
    input  logic                 enable_f_i,
    input  logic                 enable_pc_i,

    // Machine-level interrupt inputs
    input  logic                 irq_software_i,
    input  logic                 irq_timer_i,
    input  logic                 irq_external_i,

    // Core outputs
    output logic [width-1:0]     alu_out_o,
    output logic [width-1:0]     fetch_instruction_o
);

    // ---------------------------------------------------------
    // Control Signals
    // ---------------------------------------------------------

    logic [width_alu-1:0] alu_op;

    logic reg_wr;
    logic reg_wr_e;
    logic reg_wr_m;
    logic rs1_sel;
    logic rs2_sel;
    logic rd_en;
    logic wr_en;
    logic csr_reg_wr;
    logic csr_reg_rd;
    logic is_mret;

    logic [1:0] wb_sel;

    // Hazard/decode interface signals
    logic uses_rs1_d;
    logic uses_rs2_d;
    logic flush_id_ex;


    // ---------------------------------------------------------
    // Processor Datapath
    // ---------------------------------------------------------
    // The datapath contains the five pipeline stages, pipeline
    // registers, forwarding network, hazard unit, LSU, data memory,
    // and CSR register file.
    //
    // Source-usage signals are supplied by the control unit so the
    // hazard unit does not mistake immediate fields for rs indexes.
    // The ID/EX flush is returned to the control unit to clear the
    // matching pipelined control signals.

    mkr_datapath DP (
        // Clock and reset
        .clk_i              (clk_i),
        .rst_ni             (rst_ni),

        // Control-unit outputs
        .alu_op_i           (alu_op),
        .reg_wr_i           (reg_wr),
        .csr_reg_wr_i       (csr_reg_wr),
        .csr_reg_rd_i       (csr_reg_rd),
        .is_mret_i          (is_mret),
        .reg_wr_e_i         (reg_wr_e),
        .reg_wr_m_i         (reg_wr_m),
        .rs1_sel_i          (rs1_sel),
        .rs2_sel_i          (rs2_sel),
        .rd_en_i            (rd_en),
        .wr_en_i            (wr_en),
        .enable_f_i         (enable_f_i),
        .enable_pc_i        (enable_pc_i),
        .uses_rs1_d_i       (uses_rs1_d),
        .uses_rs2_d_i       (uses_rs2_d),
        .wb_sel_i           (wb_sel),

        // Machine-level interrupts
        .irq_software_i     (irq_software_i),
        .irq_timer_i        (irq_timer_i),
        .irq_external_i     (irq_external_i),

        // Datapath outputs
        .alu_out_o          (alu_out_o),
        .fetch_instruction_o(fetch_instruction_o),
        .flush_id_ex_o      (flush_id_ex)
    );


    // ---------------------------------------------------------
    // Processor Control Unit
    // ---------------------------------------------------------
    // Decodes the instruction currently in IF/ID and generates
    // control signals for the datapath. It also identifies the
    // source registers used by that instruction for load-use
    // hazard detection.
    //
    // flush_id_ex is fed back from the datapath so the control
    // pipeline inserts a bubble whenever the datapath ID/EX entry
    // is flushed.

    mkr_control_unit CT (
        // Clock and reset
        .clk_i              (clk_i),
        .rst_ni             (rst_ni),

        // Instruction and pipeline flush
        .instruction_i      (fetch_instruction_o),
        .flush_id_ex_i      (flush_id_ex),

        // ALU and register-file controls
        .alu_op_o           (alu_op),
        .reg_wr_o           (reg_wr),
        .reg_wr_e_o         (reg_wr_e),
        .reg_wr_m_o         (reg_wr_m),
        .rs1_sel_o          (rs1_sel),
        .rs2_sel_o          (rs2_sel),

        // Load/store controls
        .rd_en_o            (rd_en),
        .wr_en_o            (wr_en),

        // CSR controls
        .csr_reg_wr_o       (csr_reg_wr),
        .csr_reg_rd_o       (csr_reg_rd),
        .is_mret_o          (is_mret),

        // Source-register usage for hazard detection
        .uses_rs1_d_o       (uses_rs1_d),
        .uses_rs2_d_o       (uses_rs2_d),

        // Write-back selection
        .wb_sel_o           (wb_sel)
    );

endmodule