module mkr_ex_stage
    import mkr_pkg::*;
(
    input logic         [width-1:0]rdata1,rdata2,pc_out,imm_out,instruction,
    input logic         rs1_sel,rs2_sel ,
    input logic         [width_alu-1:0]alu_op,   
    output logic        [width-1:0]alu_out,
    output logic        branch_taken
);

logic [width-1:0]muxrs1_out,muxrs2_out;

mkr_mux2 MUX_RS1 (.a(rdata1),.b(pc_out),.sel(rs1_sel),.out(muxrs1_out));
	
mkr_mux2 MUX_RS2 (.a(rdata2),.b(imm_out),.sel(rs2_sel),.out(muxrs2_out));
	 
mkr_alu alu(.operand_a(muxrs1_out),.operand_b(muxrs2_out),.alu_op(alu_op),.result(alu_out));

mkr_branch_comp BR_COM(.rdata1(rdata1),.rdata2(rdata2),.instruction(instruction), .branch_taken(branch_taken));



endmodule
