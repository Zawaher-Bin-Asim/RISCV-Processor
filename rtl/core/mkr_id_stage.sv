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
// Instruction Decode Stage (ID)
// =============================================================
// Responsibilities:
//   1. Read source operands from the register file.
//   2. Generate the immediate value from the instruction.
//   3. Provide register write-back data to the register file.
//
// Submodules:
//   - mkr_regfile : Register file with two read ports and one
//                   write port.
//   - mkr_imm_gen : Immediate generation for RISC-V instructions.
//
// =============================================================

module mkr_id_stage
    import mkr_pkg::*;
(
    // Instruction and write-back inputs
    input  logic [width-1:0]       instruction_i,
    input  logic [width-1:0]       wb_out_i,

    // Register file write address
    input  logic [width_alu:0]     address_wr_i,

    // Clock, reset, and register write control
    input  logic                   clk_i,
    input  logic                   rst_ni,
    input  logic                   reg_wr_i,

    // Decode stage outputs
    output logic [width-1:0]       rdata1_o,
    output logic [width-1:0]       rdata2_o,
    output logic [width-1:0]       imm_out_o
);

    // ---------------------------------------------------------
    // Register File
    // ---------------------------------------------------------
    // Read register addresses are extracted directly from the
    // instruction:
    //
    // rs1 = instruction_i[19:15]
    // rs2 = instruction_i[24:20]
    //
    // The register file provides two source operands.
    // Write-back data is written when reg_wr_i is asserted.

    mkr_regfile RF
    (
        .address_rd1_i     (instruction_i[19:15]),
        .address_rd2_i     (instruction_i[24:20]),
        .address_wr_i      (address_wr_i),

        .data_in_i         (wb_out_i),

        .clk_i             (clk_i),
        .wr_en_i           (reg_wr_i),
        .rst_ni            (rst_ni),

        .rs1_o             (rdata1_o),
        .rs2_o             (rdata2_o)
    );


    // ---------------------------------------------------------
    // Immediate Generator
    // ---------------------------------------------------------
    // Generates the immediate value based on the instruction
    // 

    mkr_imm_gen I_GEN
    (
        .instruction_i     (instruction_i),
        .imm_out_o         (imm_out_o)
    );

endmodule