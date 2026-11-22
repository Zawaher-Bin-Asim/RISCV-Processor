module mkr_id_stage
    import mkr_pkg::*;
(
input logic         [width-1:0]instruction,wb_out,
input logic         [width_alu:0]address_wr,
input logic         clk,reset,reg_wr,
output logic        [width-1:0]rdata1,rdata2,imm_out
);

mkr_regfile RF(.address_rd1(instruction[19:15]),.address_rd2(instruction[24:20]),.address_wr(address_wr),.data_in(wb_out),.clk(clk), .wr_en(reg_wr),.reset(reset),.rs1(rdata1),.rs2(rdata2));
	
mkr_imm_gen I_GEN(.instruction(instruction),.imm_out(imm_out));



endmodule
