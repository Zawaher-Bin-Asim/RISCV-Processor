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
// Instruction Memory (IMEM)
// =============================================================
// Responsibilities:
//   1. Store RISC-V instructions for processor execution.
//   2. Provide asynchronous instruction reads using the PC address.
//   3. Initialize memory contents from an optional HEX file.
//   4. Support simulation-time memory initialization through plusargs.
//
// Memory Interface:
//   - Combinational read based on the input address.
//   - Word-aligned instruction addressing.
//   - No write interface; instruction memory is read-only.
//
// Submodules:
//   - None.
//
// =============================================================

module mkr_instr_mem
    import mkr_pkg::*;
#(
    parameter string INIT_FILE = ""
)
(
    // Instruction address
    input  logic [width-1:0]    addr_i,

    // Fetched instruction
    output logic [width-1:0]    instruction_o
);

    // ---------------------------------------------------------
    // Instruction Memory Array
    // ---------------------------------------------------------

    logic [width-1:0] inst_mem [depth-1:0];


    // ---------------------------------------------------------
    // Memory Initialization
    // ---------------------------------------------------------
    // Initialize instruction memory using the specified HEX file.
    //
    // During simulation, MKR_IMEM_INIT can override the
    // initialization file through a command-line plusarg.

    initial begin

        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, inst_mem);
        end

`ifndef SYNTHESIS
        begin
            string f;

            if ($value$plusargs("MKR_IMEM_INIT=%s", f)) begin
                $readmemh(f, inst_mem);
            end
        end
`endif

    end


    // ---------------------------------------------------------
    // Instruction Read
    // ---------------------------------------------------------
    // Read the instruction corresponding to the input PC.
    //
    // Address bits [address-1:2] select the instruction word.
    // The lower two bits are ignored because instructions are
    // assumed to be 32-bit word-aligned.

    assign instruction_o = inst_mem[addr_i[address-1:2]];

endmodule