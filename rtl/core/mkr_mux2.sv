// 2:1 mux. Replaces the four identical copies pc_mux21, csr_mux21,
// reg_mux21 and mux that the flat repo had.

module mkr_mux2
    import mkr_pkg::*;
(
input logic [width -1 :0]a_i,b_i,
input logic sel_i,
output logic [width-1:0]out_o
);
always @(a_i,b_i,sel_i)begin
  case(sel_i)
    1'b0 :  out_o = a_i ;
    1'b1 :  out_o = b_i ;
    default : out_o = 'h0;
    endcase      

end
   

endmodule
