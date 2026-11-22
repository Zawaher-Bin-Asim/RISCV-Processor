module mkr_id_stage
    import mkr_pkg::*;
(
input logic         [width-1:0]instruction_i,wb_out_i,
input logic         [width_alu:0]address_wr_i,
input logic         clk_i,rst_ni,reg_wr_i,
output logic        [width-1:0]rdata1_o,rdata2_o,imm_out_o
);

mkr_regfile RF(.address_rd1_i(instruction_i[19:15]),.address_rd2_i(instruction_i[24:20]),.address_wr_i(address_wr_i),.data_in_i(wb_out_i),.clk_i(clk_i), .wr_en_i(reg_wr_i),.rst_ni(rst_ni),.rs1_o(rdata1_o),.rs2_o(rdata2_o));
	
mkr_imm_gen I_GEN(.instruction_i(instruction_i),.imm_out_o(imm_out_o));



endmodule
