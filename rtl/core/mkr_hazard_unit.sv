module mkr_hazard_unit
    import mkr_pkg::*;
(
input logic      branch_taken_i,
input logic      [width-1:0]instruction_he_i,       //instruction in execute stage   
input logic      [width_alu:0]rs1_e_i,rs2_e_i,      //rs1 and rs2 are source registers that are currently inexecute stage
input logic      [width_alu:0]rd_m_i,rd_w_i,        //rd_m and rd_w are the destination register of instructions that are currently in memory and write back stage
input logic      reg_wr_hm_i,reg_wr_hw_i,             // register write signals of the corresponding instructions to know whether they are to be written or not
input logic      [width_alu:0]rs1_d_i,rs2_d_i,     //rs1 and rs2 are source registers that are currently decode stage
input logic      [width_alu:0]rd_e_i,             //rd_e  is the destination register of instruction that is currently in execute stage(LOAD)

output logic     [1:0]forward_a_o,forward_b_o, 
output logic     stall_f_o,stall_d_o,flush_e_o,flush_d_o
);
logic lwstall;
assign lwstall = (instruction_he_i[6:0]== LOAD)&&((rs1_d_i ==  rd_e_i)| (rs2_d_i ==  rd_e_i));
////////////////////////////////RS1//////////////////////////////////////////////////////    
always_comb begin 
if (((rs1_e_i == rd_m_i) & reg_wr_hm_i) & (rs1_e_i != 0))begin   //forward from memory stage
     forward_a_o = 2'b10;
end
else if (((rs1_e_i == rd_w_i) & reg_wr_hw_i) & (rs1_e_i != 0)) begin   //forward from write back stage 
   forward_a_o = 2'b01; 
end
else begin
     forward_a_o = 2'b00;
end
end
///////////////////////////////////////////////////////////////////////////////////////////////

////////////////////////////////RS2//////////////////////////////////////////////////////    
always_comb begin
if (((rs2_e_i == rd_m_i) & reg_wr_hm_i) & (rs2_e_i != 0))begin   //forward from memory stage
     forward_b_o = 2'b10;
end
else if (((rs2_e_i == rd_w_i) & reg_wr_hw_i) & (rs2_e_i != 0)) begin   //forward from write back stage 
    forward_b_o = 2'b01; 
end
else begin
     forward_b_o = 2'b00;
end
end
///////////////////////////////////////////////////////////////////////////////////////////////

/////////////////////////////LOAD//////////////////////////////////////////////////////////////
always_comb begin 
    if (lwstall)begin
        stall_f_o = 1'b1;
        stall_d_o = 1'b1;
        flush_e_o = 1'b1;
    end   
    else begin
     if (branch_taken_i)begin    
        flush_e_o = 1'b1;
    end
    else begin
        stall_f_o = 1'b0;
        stall_d_o = 1'b0;
        flush_e_o = 1'b0;
    end
end
end
////////////////////////////////////////////////////////////////////////////////////////////////////

//////////////////////////////BRANCH///////////////////////////////////////////////////////////////
always_comb begin 
    if (branch_taken_i) begin
        flush_d_o = 1'b1;
      
    end
    else begin
        flush_d_o = 1'b0;

        
    end
    
end


endmodule
