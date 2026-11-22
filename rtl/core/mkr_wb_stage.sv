//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/23/2024 02:01:51 AM
// Design Name: 
// Module Name: wb_mux
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module mkr_wb_stage
    import mkr_pkg::*;
(
input logic [width-1:0]a_i,b_i,c_i,d_i,
input logic [1:0]sel_i,
output logic [width-1:0]out_o
);

always_comb
    case(sel_i)
        2'b00:out_o = a_i;
        2'b01:out_o = b_i;
        2'b10:out_o = c_i;
        2'b11:out_o = d_i;
    default : out_o = 'h0;
    endcase
endmodule
