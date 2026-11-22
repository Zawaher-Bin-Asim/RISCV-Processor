module mkr_forwarding_mux
    import mkr_pkg::*;
(
  input logic  [width-1:0]mem_i,wb_i,in_i,
  input logic [1:0]sel_i,
  output logic [width-1:0] out_o
);

always_comb begin 
    case (sel_i)
		2'b10	: out_o = mem_i;
		2'b01	: out_o = wb_i;
		2'b00	: out_o = in_i;
			default: out_o = 'h0;
		endcase
		
	end
    
    
endmodule
