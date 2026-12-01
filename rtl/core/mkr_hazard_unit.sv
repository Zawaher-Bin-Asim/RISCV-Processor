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
// Hazard Detection and Forwarding Unit
// =============================================================
// Responsibilities:
//   1. Detect data hazards between instructions in different
//      pipeline stages.
//   2. Generate forwarding control signals for ALU operands.
//   3. Resolve RAW (Read After Write) hazards through forwarding.
//   4. Detect load-use hazards and generate pipeline stall signals.
//   5. Generate pipeline flush signals for branches, jumps,
//      exceptions, and interrupts.
//
// =============================================================

module mkr_hazard_unit
    import mkr_pkg::*;
(
    // Branch and exception control
    input  logic                  branch_taken_i,
    input  logic                  exception_taken_i,

    // Instruction in execute stage
    input  logic [width-1:0]      instruction_he_i,

    // Source registers in execute stage
    input  logic [width_alu:0]    rs1_e_i,
    input  logic [width_alu:0]    rs2_e_i,

    // Destination registers in memory and write-back stages
    input  logic [width_alu:0]    rd_m_i,
    input  logic [width_alu:0]    rd_w_i,

    // Register write enables for memory and write-back stages
    input  logic                  reg_wr_mem_i,
    input  logic                  reg_wr_wb_i,

    // Source registers in decode stage
    input  logic [width_alu:0]    rs1_d_i,
    input  logic [width_alu:0]    rs2_d_i,

    // Indicate whether the decode instruction uses rs1 and rs2
    input  logic                  uses_rs1_d_i,
    input  logic                  uses_rs2_d_i,

    // Destination register of load instruction in execute stage
    input  logic [width_alu:0]    rd_e_i,

    // Forwarding control outputs
    output logic [1:0]            forward_a_o,
    output logic [1:0]            forward_b_o,

    // Pipeline stall and flush outputs
    output logic                  stall_f_o,
    output logic                  stall_d_o,
    output logic                  flush_e_o,
    output logic                  flush_d_o
);

    // ---------------------------------------------------------
    // Internal Signals
    // ---------------------------------------------------------

    logic lwstall;
    logic redirect_taken;


    // ---------------------------------------------------------
    // Branch and Exception Redirection
    // ---------------------------------------------------------
    // Combine branch/jump redirection with exception, interrupt,
    // and MRET redirection.

    assign redirect_taken = branch_taken_i | exception_taken_i;


    // ---------------------------------------------------------
    // Load-Use Hazard Detection
    // ---------------------------------------------------------
    // Detects a dependency when:
    //   - The instruction in execute stage is a LOAD.
    //   - Its destination register matches a source register
    //     actually used by the instruction in decode stage.
    //
    // Register x0 is excluded because it always contains zero.

    assign lwstall = (instruction_he_i[6:0] == LOAD) &&
                     (rd_e_i != '0) &&
                     ((uses_rs1_d_i && (rs1_d_i == rd_e_i)) ||
                      (uses_rs2_d_i && (rs2_d_i == rd_e_i)));


    // ---------------------------------------------------------
    // Forwarding Logic - Operand A (RS1)
    // ---------------------------------------------------------
    // Selects the most recent available value for ALU operand A.
    //
    // 2'b10 : Forward from memory stage.
    // 2'b01 : Forward from write-back stage.
    // 2'b00 : Use register file data.
    //
    // Memory-stage forwarding has priority over write-back.

    always_comb begin

        if ((rs1_e_i == rd_m_i) &&
            (rd_m_i != '0) &&
            reg_wr_mem_i) begin

            // Forward from memory stage
            forward_a_o = 2'b10;

        end
        else if ((rs1_e_i == rd_w_i) &&
                 (rd_w_i != '0) &&
                 reg_wr_wb_i) begin

            // Forward from write-back stage
            forward_a_o = 2'b01;

        end
        else begin

            // Use register file data
            forward_a_o = 2'b00;

        end

    end


    // ---------------------------------------------------------
    // Forwarding Logic - Operand B (RS2)
    // ---------------------------------------------------------
    // Selects the most recent available value for ALU operand B.
    //
    // 2'b10 : Forward from memory stage.
    // 2'b01 : Forward from write-back stage.
    // 2'b00 : Use register file data.
    //
    // Memory-stage forwarding has priority over write-back.

    always_comb begin

        if ((rs2_e_i == rd_m_i) &&
            (rd_m_i != '0) &&
            reg_wr_mem_i) begin

            // Forward from memory stage
            forward_b_o = 2'b10;

        end
        else if ((rs2_e_i == rd_w_i) &&
                 (rd_w_i != '0) &&
                 reg_wr_wb_i) begin

            // Forward from write-back stage
            forward_b_o = 2'b01;

        end
        else begin

            // Use register file data
            forward_b_o = 2'b00;

        end

    end


    // ---------------------------------------------------------
    // Pipeline Stall and Execute Flush Control
    // ---------------------------------------------------------
    // Redirection has the highest priority.
    //
    // On a branch, jump, exception, or interrupt:
    //   - Flush the decode and execute pipeline stages.
    //
    // On a load-use hazard:
    //   - Stall the fetch stage.
    //   - Stall the decode stage.
    //   - Flush the execute stage to insert a bubble.

    always_comb begin

        // Default control values
        stall_f_o = 1'b0;
        stall_d_o = 1'b0;
        flush_e_o = 1'b0;

        if (redirect_taken) begin

            // Flush younger instructions on redirection
            flush_e_o = 1'b1;

        end
        else if (lwstall) begin

            // Stall fetch and decode stages
            stall_f_o = 1'b1;
            stall_d_o = 1'b1;

            // Insert a bubble into execute stage
            flush_e_o = 1'b1;

        end

    end


    // ---------------------------------------------------------
    // Decode Stage Flush Control
    // ---------------------------------------------------------
    // Flush the decode stage when a branch, jump, exception,
    // or interrupt redirects program execution.

    assign flush_d_o = redirect_taken;

endmodule