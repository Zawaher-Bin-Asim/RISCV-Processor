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
// Data Memory (DMEM)
// =============================================================
// Responsibilities:
//   1. Store and retrieve processor data.
//   2. Support byte, halfword, and word load operations.
//   3. Support byte, halfword, and word store operations.
//   4. Initialize memory from an optional HEX file.
//   5. Provide simulation-time memory initialization and dump
//      support through plusargs.
//
// Memory Interface:
//   - Combinational read when rd_en_i is asserted.
//   - Falling-edge write when wr_en_i is asserted.
//   - Byte addresses are converted to word indices.
//   - Halfword accesses must be halfword-aligned.
//
// Submodules:
//   - None.
// =============================================================

module mkr_data_mem
    import mkr_pkg::*;
#(
    parameter string INIT_FILE = ""
)
(
    // Memory address and write data
    input  logic [width-1:0]    addr_i,
    input  logic [width-1:0]    data_in_i,

    // Clock and memory controls
    input  logic                clk_i,
    input  logic                rd_en_i,
    input  logic                wr_en_i,

    // Load/store operation
    input  logic [2:0]          func3_i,

    // Read data
    output logic [width-1:0]   mem_out_o
);

    // ---------------------------------------------------------
    // Internal Signals
    // ---------------------------------------------------------

    logic [width-1:0] memory [depth-1:0];
    logic [15:0]      hw_data;
    logic [7:0]       b_data;


    // ---------------------------------------------------------
    // Memory Initialization
    // ---------------------------------------------------------
    // INIT_FILE provides the default initialization file.
    // MKR_DMEM_INIT can override it during simulation.

    initial begin
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, memory);
        end

`ifndef SYNTHESIS
        begin
            string f;
            if ($value$plusargs("MKR_DMEM_INIT=%s", f)) begin
                $readmemh(f, memory);
            end
        end
`endif
    end


    // ---------------------------------------------------------
    // Combinational Memory Read
    // ---------------------------------------------------------
    // Address bits [1:0] select the byte lane within a word.
    // Halfword accesses select the lower or upper 16 bits.
    // LB/LH sign-extend; LBU/LHU zero-extend.

    always_comb begin
        mem_out_o = '0;
        b_data    = '0;
        hw_data   = '0;

        if (rd_en_i) begin
            case (func3_i)

                // Load Byte (signed)
                LB: begin
                    case (addr_i[1:0])
                        2'b00: b_data = memory[addr_i >> 2][7:0];
                        2'b01: b_data = memory[addr_i >> 2][15:8];
                        2'b10: b_data = memory[addr_i >> 2][23:16];
                        2'b11: b_data = memory[addr_i >> 2][31:24];
                    endcase
                    mem_out_o = {{24{b_data[7]}}, b_data};
                end

                // Load Byte Unsigned
                LBU: begin
                    case (addr_i[1:0])
                        2'b00: b_data = memory[addr_i >> 2][7:0];
                        2'b01: b_data = memory[addr_i >> 2][15:8];
                        2'b10: b_data = memory[addr_i >> 2][23:16];
                        2'b11: b_data = memory[addr_i >> 2][31:24];
                    endcase
                    mem_out_o = {24'b0, b_data};
                end

                // Load Halfword (signed); require halfword alignment
                LH: begin
                    if (!addr_i[0]) begin
                        if (addr_i[1]) begin
                            hw_data = memory[addr_i >> 2][31:16];
                        end
                        else begin
                            hw_data = memory[addr_i >> 2][15:0];
                        end
                        mem_out_o = {{16{hw_data[15]}}, hw_data};
                    end
                end

                // Load Halfword Unsigned; require halfword alignment
                LHU: begin
                    if (!addr_i[0]) begin
                        if (addr_i[1]) begin
                            hw_data = memory[addr_i >> 2][31:16];
                        end
                        else begin
                            hw_data = memory[addr_i >> 2][15:0];
                        end
                        mem_out_o = {16'b0, hw_data};
                    end
                end

                // Load Word
                LW: begin
                    mem_out_o = memory[addr_i >> 2];
                end

                default: begin
                    mem_out_o = '0;
                end

            endcase
        end
    end


    // ---------------------------------------------------------
    // Falling-Edge Memory Write
    // ---------------------------------------------------------
    // Store operations update only the selected byte lanes.
    // Unselected bytes in the word retain their previous values.

    always_ff @(negedge clk_i) begin
        if (wr_en_i) begin
            case (func3_i)

                // Store Word
                SW: begin
                    memory[addr_i >> 2] <= data_in_i;
                end

                // Store Halfword; require halfword alignment
                SH: begin
                    if (!addr_i[0]) begin
                        if (addr_i[1]) begin
                            memory[addr_i >> 2][31:16] <= data_in_i[15:0];
                        end
                        else begin
                            memory[addr_i >> 2][15:0] <= data_in_i[15:0];
                        end
                    end
                end

                // Store Byte
                SB: begin
                    case (addr_i[1:0])
                        2'b00: memory[addr_i >> 2][7:0]   <= data_in_i[7:0];
                        2'b01: memory[addr_i >> 2][15:8]  <= data_in_i[7:0];
                        2'b10: memory[addr_i >> 2][23:16] <= data_in_i[7:0];
                        2'b11: memory[addr_i >> 2][31:24] <= data_in_i[7:0];
                    endcase
                end

                // Unsupported store operation: leave memory unchanged
                default: begin
                end

            endcase

`ifndef SYNTHESIS
            // Simulation-only memory dump using MKR_DMEM_DUMP.
            begin
                string f;
                if ($value$plusargs("MKR_DMEM_DUMP=%s", f)) begin
                    $writememh(f, memory);
                end
            end
`endif
        end
    end

endmodule