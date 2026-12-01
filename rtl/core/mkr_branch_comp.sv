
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
// Branch Comparator (BRANCH_COMP)
// =============================================================
// Responsibilities:
//   1. Decode branch and jump instructions using opcode and funct3 fields.
//   2. Compare source operands to evaluate branch conditions.
//   3. Support equality and inequality comparisons.
//   4. Support signed and unsigned comparison operations.
//   5. Use subtraction results, sign, overflow, and borrow information
//      to determine conditional branch outcomes.
//   6. Generate the branch decision signal for conditional branches
//      and unconditional jumps (JAL and JALR).
//
// Submodules:
//   - None.
//
// =============================================================

module mkr_branch_comp
    import mkr_pkg::*;
(
    input  logic [width-1:0]     rdata1_i,
    input  logic [width-1:0]     rdata2_i,
    input  logic [width-1:0]     instruction_i,

    output logic                 branch_taken_o
);

    // ---------------------------------------------------------
    // Internal Signals
    // ---------------------------------------------------------

    logic [6:0] opcode;
    logic [2:0] func3;

    logic       cmp_not_zero;
    logic       cmp_overflow;

    logic        cmp_neg;
    logic [32:0] cmp_output;


    // ---------------------------------------------------------
    // Instruction Field Extraction
    // ---------------------------------------------------------

    assign opcode = instruction_i[6:0];
    assign func3  = instruction_i[14:12];


    // ---------------------------------------------------------
    // Operand Subtraction
    // ---------------------------------------------------------
    // Subtract rs2 from rs1.
    //
    // cmp_output[31:0] : Subtraction result.
    // cmp_output[32]   : Borrow indicator for unsigned comparison.
    //
    // The subtraction result is shared by the different
    // branch comparison conditions.

    assign cmp_output = {rdata1_i} - {rdata2_i};


    // ---------------------------------------------------------
    // Zero and Sign Detection
    // ---------------------------------------------------------
    // OR reduction determines whether the subtraction result
    // is non-zero.
    //
    // cmp_neg captures the sign bit of the subtraction result.

    assign cmp_not_zero = |cmp_output[31:0];

    assign cmp_neg = cmp_output[31];


    // ---------------------------------------------------------
    // Signed Subtraction Overflow Detection
    // ---------------------------------------------------------
    // Overflow occurs when:
    //
    // 1. A is positive and B is negative, but A-B is negative.
    // 2. A is negative and B is positive, but A-B is positive.
    //
    // This detects signed overflow during A-B subtraction.
    //
    // Signed less-than is determined using:
    //     Sign bit XOR Overflow bit

    assign cmp_overflow =
          (cmp_neg & ~rdata1_i[31] & rdata2_i[31])
        | (~cmp_neg & rdata1_i[31] & ~rdata2_i[31]);


    // ---------------------------------------------------------
    // Branch Condition Evaluation
    // ---------------------------------------------------------
    // BEQ  : Branch if operands are equal.
    // BNE  : Branch if operands are not equal.
    // BLT  : Branch if rs1 < rs2 (signed).
    // BLTU : Branch if rs1 < rs2 (unsigned).
    // BGE  : Branch if rs1 >= rs2 (signed).
    // BGEU : Branch if rs1 >= rs2 (unsigned).
    //
    // JAL and JALR are unconditional control transfers and
    // therefore always assert branch_taken_o.

    always_comb begin

        case (opcode)

            B_TYPE: begin

                case (func3)

                    BEQ:
                        branch_taken_o = ~cmp_not_zero;

                    BNE:
                        branch_taken_o = cmp_not_zero;

                    BLT:
                        branch_taken_o = cmp_neg ^ cmp_overflow;

                    BLTU:
                        branch_taken_o = cmp_output[32];

                    BGE:
                        branch_taken_o = ~(cmp_neg ^ cmp_overflow);

                    BGEU:
                        branch_taken_o = ~cmp_output[32];

                    default:
                        branch_taken_o = 1'b0;

                endcase

            end

            // Unconditional jump instructions
            JAL, JALR: begin
                branch_taken_o = 1'b1;
            end

            default: begin
                branch_taken_o = 1'b0;
            end

        endcase

    end

endmodule