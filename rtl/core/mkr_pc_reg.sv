 


//Pc Register

module mkr_pc_reg
    import mkr_pkg::*;
(
    input logic clk,reset,enable_pc,stall_f,
    input logic  [width -1:0]pc_in,
    output logic [width -1:0]pc_out
  
    );
  
 always_ff  @(posedge clk or negedge reset )begin
    if(!reset)begin 
 
        pc_out  <= 'h0;  
   end   
   else begin
        if (!stall_f && enable_pc) begin   
            pc_out <= pc_in;
        end
    end    
 end          
endmodule
