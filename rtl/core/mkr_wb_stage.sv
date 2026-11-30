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
// Write Back Stage (WB)
// =============================================================
// Responsibilities:
//   1. Select the final result to be written into the register file.
//   2. Support multiple result sources from previous pipeline stages.
//   3. Forward load data, ALU results, jump return addresses,
//      and CSR read data to the register file.
//
// Write-Back Selection:
//   2'b00 : Memory read data.
//   2'b01 : ALU result.
//   2'b10 : PC + 4 (JAL/JALR return address).
//   2'b11 : CSR read data.
//
// Submodules:
//   - None.
//
// =============================================================

module mkr_wb_stage
    import mkr_pkg::*;
(
    // Write-back data sources
    input  logic [width-1:0]    a_i,
    input  logic [width-1:0]    b_i,
    input  logic [width-1:0]    c_i,
    input  logic [width-1:0]    d_i,

    // Write-back source selection
    input  logic [1:0]          sel_i,

    // Selected write-back result
    output logic [width-1:0]   out_o
);

    // ---------------------------------------------------------
    // Write-Back Selection Logic
    // ---------------------------------------------------------
    // Select the appropriate result based on the instruction
    // type and the write-back control signal.

    always_comb begin

        case (sel_i)

            2'b00: out_o = a_i;
            2'b01: out_o = b_i;
            2'b10: out_o = c_i;
            2'b11: out_o = d_i;

            default: out_o = '0;

        endcase

    end

endmodule