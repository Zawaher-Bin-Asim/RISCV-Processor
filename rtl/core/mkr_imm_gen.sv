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

// Immediate Generator (IMM_GEN)
// =============================================================
// Responsibilities:
//   1. Extract immediate fields from the instruction.
//   2. Generate the immediate according to the instruction type.
//   3. Sign-extend or zero-extend the immediate as required.
//
// Supported Instruction Types:
//   R_TYPE : No immediate
//   I_TYPE : I-type immediate and shift amount
//   LOAD   : Load offset
//   S_TYPE : Store offset
//   B_TYPE : Branch offset
//   LUI    : Load upper immediate
//   AUIPC  : Add upper immediate to PC
//   JAL    : Jump offset
//   JALR   : Jump register offset
//   CSR    : CSR immediate
//
// =============================================================

module mkr_imm_gen
    import mkr_pkg::*;
(
    // Instruction input
    input  logic [width-1:0] instruction_i,

    // Generated immediate output
    output logic [width-1:0] imm_out_o
);

    // ---------------------------------------------------------
    // Internal Signals
    // ---------------------------------------------------------

    logic [6:0] opcode;
    logic [2:0] func3;


    // ---------------------------------------------------------
    // Instruction Field Extraction
    // ---------------------------------------------------------

    assign opcode = instruction_i[6:0];
    assign func3  = instruction_i[14:12];


    // ---------------------------------------------------------
    // Immediate Generation Logic
    // ---------------------------------------------------------
    // Select the immediate format based on the instruction
    // opcode.
    //
    // I_TYPE:
    //   Shift instructions use a zero-extended shift amount.
    //   Other I-type instructions use a sign-extended immediate.
    //
    // B_TYPE and JAL:
    //   Generate the immediate with the required sign extension
    //   and alignment bit.
    //
    // LUI and AUIPC:
    //   Place the upper 20-bit immediate in bits [31:12].
    //
    // ---------------------------------------------------------

    always_comb begin

        case (opcode)

            // -------------------------------------------------
            // R-Type Instructions
            // -------------------------------------------------
            // R-type instructions do not use an immediate.

            R_TYPE: begin
                imm_out_o = 'h0;
            end


            // -------------------------------------------------
            // I-Type Instructions
            // -------------------------------------------------
            // Shift instructions (SLLI, SRLI, SRAI) use the
            // zero-extended shift amount.
            //
            // Other I-type instructions use a sign-extended
            // 12-bit immediate.

            I_TYPE: begin

                case (func3)

                    3'b001: begin
                        imm_out_o = {23'b0, instruction_i[24:20]};
                    end

                    3'b101: begin
                        imm_out_o = {23'b0, instruction_i[24:20]};
                    end

                    default: begin
                        imm_out_o = {{20{instruction_i[31]}},
                                     instruction_i[31:20]};
                    end

                endcase

            end


            // -------------------------------------------------
            // Load Instructions
            // -------------------------------------------------
            // Sign-extend the 12-bit load offset.

            LOAD: begin
                imm_out_o = {{20{instruction_i[31]}},
                              instruction_i[31:20]};
            end


            // -------------------------------------------------
            // Store Instructions (S-Type)
            // -------------------------------------------------
            // Combine immediate fields [31:25] and [11:7].
            // Sign-extend the resulting 12-bit immediate.

            S_TYPE: begin
                imm_out_o = {{20{instruction_i[31]}},
                              instruction_i[31:25],
                              instruction_i[11:7]};
            end


            // -------------------------------------------------
            // Branch Instructions (B-Type)
            // -------------------------------------------------
            // Reconstruct the branch immediate from its
            // instruction fields.
            //
            // The least significant bit is always zero because
            // branch targets are two-byte aligned.

            B_TYPE: begin
                imm_out_o = {{20{instruction_i[31]}},
                              instruction_i[7],
                              instruction_i[30:25],
                              instruction_i[11:8],
                              1'b0};
            end


            // -------------------------------------------------
            // Load Upper Immediate (LUI)
            // -------------------------------------------------
            // Place the 20-bit immediate in the upper bits.
            // The lower 12 bits are zero.

            LUI: begin
                imm_out_o = {instruction_i[31:12], 12'b0};
            end


            // -------------------------------------------------
            // Add Upper Immediate to PC (AUIPC)
            // -------------------------------------------------
            // Generate the upper immediate.
            // The lower 12 bits are zero.

            AUIPC: begin
                imm_out_o = {instruction_i[31:12], 12'b0};
            end


            // -------------------------------------------------
            // Jump and Link (JAL)
            // -------------------------------------------------
            // Reconstruct the 20-bit jump offset from the
            // instruction fields.
            //
            // The least significant bit is zero due to
            // instruction alignment.

            JAL: begin
                imm_out_o = {{12{instruction_i[31]}},
                              instruction_i[19:12],
                              instruction_i[20],
                              instruction_i[30:21],
                              1'b0};
            end


            // -------------------------------------------------
            // Jump and Link Register (JALR)
            // -------------------------------------------------
            // Sign-extend the 12-bit immediate.

            JALR: begin
                imm_out_o = {{20{instruction_i[31]}},
                              instruction_i[31:20]};
            end


            // -------------------------------------------------
            // Control and Status Register (CSR) Instructions
            // -------------------------------------------------
            // Sign-extend the 12-bit CSR immediate.

            CSR: begin
                imm_out_o = {{20{instruction_i[31]}},
                              instruction_i[31:20]};
            end


            // -------------------------------------------------
            // Default Case
            // -------------------------------------------------
            // Return zero for unsupported instruction opcodes.

            default: begin
                imm_out_o = 'h0;
            end

        endcase

    end

endmodule