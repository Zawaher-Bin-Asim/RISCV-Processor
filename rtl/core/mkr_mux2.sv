// 2:1 mux. Replaces the four identical copies pc_mux21, csr_mux21,
// reg_mux21 and mux that the flat repo had.

module mkr_mux2
    import mkr_pkg::*;
(
input logic [width -1 :0]a,b,
input logic sel,
output logic [width-1:0]out
);
always @(a,b,sel)begin
  case(sel)
    1'b0 :  out = a ;
    1'b1 :  out = b ;
    default : out = 'h0;
    endcase      

end
   

endmodule
