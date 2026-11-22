module mkr_if_stage
    import mkr_pkg::*;
(

    input logic                 clk,reset,enable_pc,stall_f,
    input logic                 [width-1:0]alu_out,pc_plus,csr_excep,
    input logic                 branch_taken,excep_taken,
    output logic                [width-1:0]instruction,pc_out

    );
logic [width-1:0]pc_in,csr_mux_out;


mkr_mux2 PC_MUX(.a(pc_plus),.b(alu_out),.sel(branch_taken),.out(pc_in));

mkr_mux2 CSR_MUX(.a(pc_in),.b(csr_excep),.sel(excep_taken),.out(csr_mux_out));
        
mkr_pc_reg PC(.clk(clk), .reset(reset),.enable_pc(enable_pc),.stall_f(stall_f),.pc_in(csr_mux_out),.pc_out(pc_out));
	
mkr_instr_mem IM(.addr(pc_out), .instruction(instruction));    

endmodule
