//Register File

module mkr_regfile
    import mkr_pkg::*;
(

input reg clk,
input bit reset ,wr_en,
input logic [width-1:0]data_in,
input logic [4:0]address_rd1,address_rd2,address_wr,
output  logic [width-1 :0]rs1,rs2
 );
 integer i;
 
reg [width-1:0]reg_file[width-1 :0];
initial begin 
 reg_file[0] = 'h0;
end
always_comb begin 
 rs1 = reg_file[address_rd1];
 rs2 = reg_file[address_rd2];
   
end

always_ff @(negedge  clk or negedge reset )begin

    if (!reset)begin
    for(i = 1; i < width ; i++)begin
        reg_file[i] <= 'h0;
   end
   end
   
   
   else begin
   
    if (wr_en && (address_wr != 0))begin
        
            reg_file[address_wr] <=  data_in;
            
     end 
   
   
   end           
end
endmodule
