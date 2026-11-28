//Register File

module mkr_regfile
    import mkr_pkg::*;
(

input reg clk_i,
input bit rst_ni ,wr_en_i,
input logic [width-1:0]data_in_i,
input logic [4:0]address_rd1_i,address_rd2_i,address_wr_i,
output  logic [width-1 :0]rs1_o,rs2_o
 );
integer i; 

reg [width-1:0]reg_file[width-1 :0];

// Asynchronous Read (x0 is hard-wired to zero, so no initial block is needed)
always_comb begin 
    rs1_o = (address_rd1_i == 5'd0) ? '0 : reg_file[address_rd1_i];
    rs2_o = (address_rd2_i == 5'd0) ? '0 : reg_file[address_rd2_i];
end

// Synchronous Write 
always_ff @(negedge  clk_i or negedge rst_ni )begin

    if (!rst_ni)begin
        for(i = 1; i < width ; i++)begin
            reg_file[i] <= 'h0;
        end
   end
   else begin
    if (wr_en_i && (address_wr_i != 0))begin    
        reg_file[address_wr_i] <=  data_in_i;
     end 
   end           
end
endmodule
