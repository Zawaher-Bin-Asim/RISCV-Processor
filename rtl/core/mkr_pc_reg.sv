 


//Pc Register

module mkr_pc_reg
    import mkr_pkg::*;
(
    input logic clk_i,rst_ni,enable_pc_i,stall_f_i,
    input logic  [width -1:0]pc_in_i,
    output logic [width -1:0]pc_out_o
  
    );
  
 always_ff  @(posedge clk_i or negedge rst_ni )begin
    if(!rst_ni)begin 
 
        pc_out_o  <= 'h0;  
   end   
   else begin
        if (!stall_f_i && enable_pc_i) begin   
            pc_out_o <= pc_in_i;
        end
    end    
 end          
endmodule
