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
// Instruction Fetch Stage (IF)
// =============================================================
// Responsibilities:
//   1. Select the next PC using branch and exception signals.
//   2. Maintain the Program Counter (PC).
//   3. Fetch the instruction from instruction memory.
//
// PC Selection Priority:
//   1. Sequential PC (pc_plus_i)
//   2. Branch target (alu_out_i)
//   3. Exception target (csr_excep_i)
//
// PC Update:
//   - Update when enable_pc_i = 1 and stall_f_i = 0.
//   - Otherwise, hold the current PC.
//
// =============================================================

module mkr_if_stage
    import mkr_pkg::*;
(
    // Clock and reset
    input  logic                 clk_i,
    input  logic                 rst_ni,

    // PC control signals
    input  logic                 enable_pc_i,
    input  logic                 stall_f_i,

    // PC selection inputs
    input  logic [width-1:0]     alu_out_i,
    input  logic [width-1:0]     pc_plus_i,
    input  logic [width-1:0]     csr_excep_i,

    // Branch and exception control
    input  logic                 branch_taken_i,
    input  logic                 excep_taken_i,

    // Fetch stage outputs
    output logic [width-1:0]     instruction_o,
    output logic [width-1:0]     pc_out_o
);

    // ---------------------------------------------------------
    // Internal Signals
    // ---------------------------------------------------------

    logic [width-1:0] pc_next;


    // ---------------------------------------------------------
    // Next PC Selection Logic
    // ---------------------------------------------------------
    // Default: Select sequential PC.
    // Branch : Select ALU output.
    // Exception: Select CSR exception address.
    //
    // Exception selection overrides branch selection,
    // matching the priority of the original mux arrangement.

    always_comb begin

        pc_next = pc_plus_i;

        if (branch_taken_i) begin
            pc_next = alu_out_i;
        end

        if (excep_taken_i) begin
            pc_next = csr_excep_i;
        end

    end


    // ---------------------------------------------------------
    // Program Counter Register
    // ---------------------------------------------------------
    // Asynchronous active-low reset.
    //
    // Update PC when:
    //   enable_pc_i = 1
    //   stall_f_i   = 0
    //
    // Otherwise, retain the current PC value.

    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni) begin
            pc_out_o <= '0;
        end

        else if (enable_pc_i && !stall_f_i) begin
            pc_out_o <= pc_next;
        end

    end


    // ---------------------------------------------------------
    // Instruction Memory
    // ---------------------------------------------------------
    // Fetch instruction using the current PC address.

    mkr_instr_mem IM
    (
        .addr_i         (pc_out_o),
        .instruction_o  (instruction_o)
    );

endmodule