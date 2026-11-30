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
// Load Store Unit (LSU)
// =============================================================
// Responsibilities:
//   1. Pass the effective address to data memory.
//   2. Pass store data to data memory.
//   3. Forward control-unit read and write enables to data memory.
//
// Submodules:
//   - None.
// =============================================================

module mkr_lsu
    import mkr_pkg::*;
(
    input  logic [width-1:0] data_i,
    input  logic [width-1:0] dbus_address_i,
    input  logic             rd_en_i,
    input  logic             wr_en_i,

    output logic             we_o,
    output logic             re_o,
    output logic [width-1:0] input_data_o,
    output logic [width-1:0] reg_address_o
);

    // The control unit has already decoded the load/store opcode.
    // The LSU therefore only forwards the address, data, and enables.
    assign we_o          = wr_en_i;
    assign re_o          = rd_en_i;
    assign input_data_o  = data_i;
    assign reg_address_o = dbus_address_i;

endmodule