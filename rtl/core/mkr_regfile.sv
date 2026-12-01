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

// Register file: 32 registers with two asynchronous read ports
// and one falling-edge synchronous write port.
// Register x0 is hardwired to zero.

module mkr_regfile
    import mkr_pkg::*;
(
    // Clock and reset
    input  logic                clk_i,
    input  logic                rst_ni,

    // Write control and data
    input  logic                wr_en_i,
    input  logic [width-1:0]    data_in_i,

    // Register addresses
    input  logic [4:0]          address_rd1_i,
    input  logic [4:0]          address_rd2_i,
    input  logic [4:0]          address_wr_i,

    // Read data outputs
    output logic [width-1:0]    rs1_o,
    output logic [width-1:0]    rs2_o
);

    integer i;

    logic [width-1:0] reg_file [width-1:0];


    // Asynchronous read; x0 always returns zero.
    always_comb begin
        rs1_o = (address_rd1_i == 5'd0) ? '0 : reg_file[address_rd1_i];
        rs2_o = (address_rd2_i == 5'd0) ? '0 : reg_file[address_rd2_i];
    end


    // Falling-edge write with asynchronous active-low reset.
    // Writes to x0 are ignored.
    always_ff @(negedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            for (i = 1; i < width; i++) begin
                reg_file[i] <= '0;
            end
        end
        else if (wr_en_i && (address_wr_i != 5'd0)) begin
            reg_file[address_wr_i] <= data_in_i;
        end
    end

endmodule