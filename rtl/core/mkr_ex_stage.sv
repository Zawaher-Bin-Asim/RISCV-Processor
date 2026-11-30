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
// Execution Stage (EX)
// =============================================================
// Responsibilities:
//   1. Select ALU operands from register data, PC, or immediate values.
//   2. Perform arithmetic and logical operations through the ALU.
//   3. Evaluate branch and jump conditions using the branch comparator.
//   4. Generate the ALU result for subsequent pipeline stages.
//   5. Provide branch decision information for PC redirection.
//
// Submodules:
//   - mkr_alu         : Performs arithmetic, logical, shift, and comparison operations.
//   - mkr_branch_comp : Evaluates branch and jump conditions.
//
// =============================================================

module mkr_ex_stage
    import mkr_pkg::*;
(
    // Execution inputs
    input  logic [width-1:0]     rdata1_i,
    input  logic [width-1:0]     rdata2_i,
    input  logic [width-1:0]     pc_out_i,
    input  logic [width-1:0]     imm_out_i,
    input  logic [width-1:0]     instruction_i,

    // ALU operand selection
    input  logic                 rs1_sel_i,
    input  logic                 rs2_sel_i,

    // ALU operation selection
    input  logic [width_alu-1:0] alu_op_i,

    // Execution outputs
    output logic [width-1:0]     alu_out_o,
    output logic                 branch_taken_o
);

    logic [width-1:0] muxrs1_out;
    logic [width-1:0] muxrs2_out;


    // ---------------------------------------------------------
    // ALU Operand Selection
    // ---------------------------------------------------------
    // Operand A: Register data or PC.
    // Operand B: Register data or immediate.

    always_comb begin
        muxrs1_out = rs1_sel_i ? pc_out_i  : rdata1_i;
        muxrs2_out = rs2_sel_i ? imm_out_i : rdata2_i;
    end


    // ---------------------------------------------------------
    // Arithmetic Logic Unit
    // ---------------------------------------------------------

    mkr_alu ALU
    (
        .operand_a_i    (muxrs1_out),
        .operand_b_i    (muxrs2_out),
        .alu_op_i       (alu_op_i),
        .result_o       (alu_out_o)
    );


    // ---------------------------------------------------------
    // Branch Comparator
    // ---------------------------------------------------------
    // Compares source operands and determines whether a
    // conditional branch or unconditional jump is taken.

    mkr_branch_comp BR_COM
    (
        .rdata1_i       (rdata1_i),
        .rdata2_i       (rdata2_i),
        .instruction_i  (instruction_i),
        .branch_taken_o (branch_taken_o)
    );

endmodule