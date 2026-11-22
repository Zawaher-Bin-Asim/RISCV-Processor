module mkr_data_mem
    import mkr_pkg::*;
#(
    parameter string INIT_FILE = ""
) (
input logic [width-1:0]addr_i,data_in_i,
input logic clk_i ,rd_en_i,wr_en_i,
input logic [2:0]func3_i,
output logic [width-1:0]mem_out_o
);

load_op_e load;
logic [width-1:0]memory[depth-1:0];
logic [15:0] hw_data;
logic [7:0] b_data;

initial begin
         if (INIT_FILE != "") $readmemh(INIT_FILE, memory);
`ifndef SYNTHESIS
        // simulation override: +MKR_DMEM_INIT=<file>
        begin
            string f;
            if ($value$plusargs("MKR_DMEM_INIT=%s", f)) $readmemh(f, memory);
        end
`endif
    end
	
	always_comb begin
		if (rd_en_i == 1'b1) begin
			case (func3_i)
				LB: begin
					b_data = memory[addr_i >> 2][7:0]; // Extract byte (lower 8 bits)
					mem_out_o = {{24{b_data[7]}},b_data};
				end
				LBU: begin
					b_data = memory[addr_i >> 2][7:0]; // Extract byte (lower 8 bits)
					mem_out_o = {24'b0,b_data};
				end
				LH: begin
					hw_data = memory[addr_i >> 2][15:0]; // Extract half-word (lower 16 bits)
					mem_out_o = {{16{hw_data[15]}},hw_data};
				end
				LHU: begin
					hw_data = memory[addr_i >> 2][15:0]; // Extract half-word (lower 16 bits)
					mem_out_o = {16'b0,hw_data};
				end
				LW: begin
					mem_out_o = memory[addr_i >> 2]; // Address shifted by 2 bits to convert byte address to word address
				end
			default: mem_out_o = 32'b0;
				
			endcase
		end
	end


    always_ff @(negedge clk_i) begin
		if (wr_en_i == 1'b1) begin
			case (func3_i)
				SW: begin
					memory[addr_i >> 2] <=   data_in_i;


				end
				SH: begin
					memory[addr_i >> 2] <=   data_in_i[15:0];
				end
				SB: begin
					memory[addr_i >> 2] <=   data_in_i[7:0];
				end	
			default : 		memory[addr_i >> 2] <=   'h0;
			endcase		
			`ifndef SYNTHESIS
            // simulation-only dump: +MKR_DMEM_DUMP=<file>
            begin
                string f;
                if ($value$plusargs("MKR_DMEM_DUMP=%s", f)) $writememh(f, memory);
            end
`endif
		end
	
	end



endmodule
