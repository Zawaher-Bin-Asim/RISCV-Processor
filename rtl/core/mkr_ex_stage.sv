module mkr_ex_stage
    import mkr_pkg::*;
(
    input logic         [width-1:0]rdata1_i,rdata2_i,pc_out_i,imm_out_i,instruction_i,
    input logic         rs1_sel_i,rs2_sel_i ,
    input logic         [width_alu-1:0]alu_op_i,   
    output logic        [width-1:0]alu_out_o,
    output logic        branch_taken_o
);

logic [width-1:0]muxrs1_out,muxrs2_out;

mkr_mux2 MUX_RS1 (.a_i(rdata1_i),.b_i(pc_out_i),.sel_i(rs1_sel_i),.out_o(muxrs1_out));
	
mkr_mux2 MUX_RS2 (.a_i(rdata2_i),.b_i(imm_out_i),.sel_i(rs2_sel_i),.out_o(muxrs2_out));
	 
mkr_alu alu(.operand_a_i(muxrs1_out),.operand_b_i(muxrs2_out),.alu_op_i(alu_op_i),.result_o(alu_out_o));

mkr_branch_comp BR_COM(.rdata1_i(rdata1_i),.rdata2_i(rdata2_i),.instruction_i(instruction_i), .branch_taken_o(branch_taken_o));



endmodule
