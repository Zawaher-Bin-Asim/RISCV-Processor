module mkr_if_stage
    import mkr_pkg::*;
(

    input logic                 clk_i,rst_ni,enable_pc_i,stall_f_i,
    input logic                 [width-1:0]alu_out_i,pc_plus_i,csr_excep_i,
    input logic                 branch_taken_i,excep_taken_i,
    output logic                [width-1:0]instruction_o,pc_out_o

    );
logic [width-1:0]pc_in,csr_mux_out;


mkr_mux2 PC_MUX(.a_i(pc_plus_i),.b_i(alu_out_i),.sel_i(branch_taken_i),.out_o(pc_in));

mkr_mux2 CSR_MUX(.a_i(pc_in),.b_i(csr_excep_i),.sel_i(excep_taken_i),.out_o(csr_mux_out));
        
mkr_pc_reg PC(.clk_i(clk_i), .rst_ni(rst_ni),.enable_pc_i(enable_pc_i),.stall_f_i(stall_f_i),.pc_in_i(csr_mux_out),.pc_out_o(pc_out_o));
	
mkr_instr_mem IM(.addr_i(pc_out_o), .instruction_o(instruction_o));    

endmodule
