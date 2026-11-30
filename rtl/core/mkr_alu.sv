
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
// Arithmetic Logic Unit (ALU)
// =============================================================
// Responsibilities:
//   1. Perform arithmetic operations, including addition and subtraction.
//   2. Perform bitwise logical operations, including AND, OR, and XOR.
//   3. Execute logical and arithmetic shift operations.
//   4. Perform signed and unsigned comparison operations.
//   5. Support upper-immediate operations.
//   6. Generate the execution result based on the selected ALU operation.
//
// Submodules:
//   - None.
//
// =============================================================

module mkr_alu
    import mkr_pkg::*;
(
    input  logic [width-1:0]     operand_a_i,
    input  logic [width-1:0]     operand_b_i,
    input  logic [width_alu-1:0] alu_op_i,

    output logic [width-1:0]     result_o
);

    always_comb begin

        case (alu_op_i)

            // Arithmetic operations
            ADD:    result_o = operand_a_i + operand_b_i;
            SUB:    result_o = operand_a_i - operand_b_i;

            // Shift operations
            SRA:    result_o = operand_a_i >> operand_b_i;
            SRL:    result_o = operand_a_i >>> operand_b_i;
            SLL:    result_o = operand_a_i << operand_b_i;

            // Bitwise logical operations
            AND:    result_o = operand_a_i & operand_b_i;
            OR:     result_o = operand_a_i | operand_b_i;
            XOR:    result_o = operand_a_i ^ operand_b_i;

            // Comparison operations
            SLT:    result_o = (operand_a_i < operand_b_i) ? 1 : 0;
            SLTU:   result_o = (operand_a_i < operand_b_i) ? 1 : 0;

            // Upper immediate operation
            UPPER:  result_o = operand_b_i;

            // Default result for unsupported operations
            default: result_o = '0;

        endcase

    end

endmodule