module mkr_datapath
    import mkr_pkg::*;
    import mkr_uart_pkg::*;
    import mkr_pipe_pkg::*;
(
    input logic [width_alu-1:0]alu_op_i,
	input logic clk_i, rst_ni, reg_wr_i,csr_reg_wr_i,csr_reg_rd_i,is_mret_i,reg_wr_e_i,reg_wr_m_i,rs1_sel_i,rs2_sel_i,rd_en_i,wr_en_i,enable_f_i,enable_pc_i,
	input logic [1:0]wb_sel_i,
	input logic  [width-1:0]clk_rate_i,interrupt_i,
	output logic [width-1:0]alu_out_o,
	output logic [width-1:0]fetch_instruction_o,
	output logic uart_out_o,
	output logic transmission_interrupt_o,receiving_interrupt_o
	);
	
	logic data_transmitted;   //completion of transmission signal for uart
	logic branch_taken;
	logic [width_alu:0]address_wr;
	logic [width-1:0]instruction;

	logic [width-1:0]pc_out,pc_plus;
	logic [width-1:0]rdata1,rdata2,imm_out,mem_out,wb_out;
	logic [width-1:0]forward_a_mux,forward_b_mux;
	
	logic  [width-1:0]mem_phase_out; //output of memory phase
	
	
	
	mkr_pipe_fetch_t                pip_dp_fetch;
	mkr_pipe_decode_t               pip_dp_decode;
	mkr_pipe_execute_t              pip_dp_execute;
	mkr_pipe_memory_t               pip_dp_memory;
	mkr_lsu_out_t					lsu_out;
	mkr_uart_regfile_t                uart_reg;

    assign fetch_instruction_o = pip_dp_fetch.instruction_f;
	
	/////////////////////////////Hazarad///////////////////////////////
	logic 		[width-1:0]instruction_he;
	logic       [width_alu:0]rs1_e,rs2_e,rs1_d,rs2_d,rd_hm,rd_w,rd_e,rd_m;
	logic        reg_wr_hm,reg_wr_hw;             // register write signals of the corresponding instructions to know whether they are to be written or not
	logic 		[1:0]forward_a,forward_b;
	logic 		stall_f,stall_d,flush_e,flush_d;
	



	/////////////////////////////////CSR/////////////////////////////////////////////////////
	logic [width-1:0]csr_excep_pc,csr_rd_data;
	logic excep_taken;
	////////////////////////////////////////////////////////////////////////////////////////
	assign  pc_plus = pc_out + 4;
	
     
	 mkr_if_stage Fetch(
		.clk_i(clk_i),.rst_ni(rst_ni),.enable_pc_i(enable_pc_i),.stall_f_i(stall_f),
		.branch_taken_i(branch_taken),
		.excep_taken_i(excep_taken),
		.pc_plus_i(pc_plus),
		.alu_out_i(alu_out_o),
		.csr_excep_i(csr_excep_pc),
		.instruction_o(instruction),.pc_out_o(pc_out)
		);
     
	 //Fetch Register   for Pipelining////////////////////////////////////////////////

	 always @(posedge clk_i or negedge rst_ni)begin
		if (!rst_ni)begin
			pip_dp_fetch.pc_out_f <= 'h0;
		
		end
		else if (flush_d || !rst_ni)begin

			pip_dp_fetch.instruction_f <= 'h13;

		end

		else begin
			if (enable_f_i && !stall_d) begin
				pip_dp_fetch.pc_out_f <= pc_out;
				pip_dp_fetch.instruction_f <= instruction;
				
			end
		end

	 end
	 ////////////////////////////////////////////////////////////////////////////////

	 mkr_id_stage Decode(
					.instruction_i(pip_dp_fetch.instruction_f),
					.address_wr_i(pip_dp_memory.instruction_m[11:7]),
					.wb_out_i(wb_out),
					.clk_i(clk_i),.rst_ni(rst_ni),.reg_wr_i(reg_wr_i),
					.rdata1_o(rdata1),.rdata2_o(rdata2),
					.imm_out_o(imm_out)
					);
					
	 //Decode  Register   for Pipelining////////////////////////////////////////////////

	 always @(posedge clk_i or negedge rst_ni)begin
		if (!rst_ni || flush_e)begin
			pip_dp_decode.rdata1_d <= 'h0;
			pip_dp_decode.rdata2_d <= 'h0;
			pip_dp_decode.imm_out_d <= 'h0;
			pip_dp_decode.pc_out_d <= 'h0;
			pip_dp_decode.instruction_d <= 'h13;
		end
		else begin
			pip_dp_decode.instruction_d <= pip_dp_fetch.instruction_f;
			pip_dp_decode.rdata1_d <= rdata1;
			pip_dp_decode.rdata2_d <= rdata2;
			pip_dp_decode.imm_out_d <= imm_out;
			pip_dp_decode.pc_out_d <= pip_dp_fetch.pc_out_f;
			

			end

	 end
	 ////////////////////////////////////////////////////////////////////////////////

	////////////////////////HAZARD UNIT//////////////////////////////////////////////
	mkr_hazard_unit HAZARD_UNIT(
				.instruction_he_i(pip_dp_decode.instruction_d),       										//instruction in execute stage   
				.rs1_e_i(pip_dp_decode.instruction_d[19:15]),.rs2_e_i(pip_dp_decode.instruction_d[24:20]),      						 //rs1 and rs2 are source registers that are currently inexecute stage
				.rd_m_i(pip_dp_execute.instruction_e[11:7]),.rd_w_i(pip_dp_memory.instruction_m[11:7]),        //rd_m and rd_w are the destination register of instructions that are currently in memory and write back stage
				.reg_wr_hm_i(reg_wr_e_i),.reg_wr_hw_i(reg_wr_m_i),             										// register write signals of the corresponding instructions to know whether they are to be written or not
				.rs1_d_i(pip_dp_fetch.instruction_f[19:15]),.rs2_d_i(pip_dp_fetch.instruction_f[24:20]),     														//rs1 and rs2 are source registers that are currently decode stage
				.rd_e_i(pip_dp_decode.instruction_d[11:7]),             										//rd_e  is the destination register of instruction that is currently in execute stage(LOAD)
				.branch_taken_i(branch_taken),			
				.forward_a_o(forward_a),.forward_b_o(forward_b), 
				.stall_f_o(stall_f),.stall_d_o(stall_d),.flush_e_o(flush_e),.flush_d_o(flush_d)
			);



	////////////FORWARDING MUXES////////////////////////////////////////////////////
	
	 mkr_forwarding_mux  FORWARDING_MUX_A(
  			.mem_i(pip_dp_execute.alu_out_e),.wb_i(wb_out),.in_i(pip_dp_decode.rdata1_d),.sel_i(forward_a),.out_o(forward_a_mux)
	);

	mkr_forwarding_mux  FORWARDING_MUX_B(
  			.mem_i(pip_dp_execute.alu_out_e),.wb_i(wb_out),.in_i(pip_dp_decode.rdata2_d),.sel_i(forward_b),.out_o(forward_b_mux)
	);

	
		
	////////////////////////////////////////////////////////////////////////////////

	 mkr_ex_stage Execute(
						.instruction_i(pip_dp_decode.instruction_d),		
						.rdata1_i(forward_a_mux),
						.rdata2_i(forward_b_mux),
						.pc_out_i(pip_dp_decode.pc_out_d),
						.imm_out_i(pip_dp_decode.imm_out_d),
						.rs1_sel_i(rs1_sel_i),.rs2_sel_i(rs2_sel_i),
						.alu_op_i(alu_op_i),.alu_out_o(alu_out_o),.branch_taken_o(branch_taken)
						);
					
//Execute  Register   for Pipelining////////////////////////////////////////////////

	 always @(posedge clk_i or negedge rst_ni)begin
		if (!rst_ni)begin
			pip_dp_execute.instruction_e <= 'h0;
			pip_dp_execute.rdata2_e <= 'h0;
			pip_dp_execute.alu_out_e <= 'h0;
			pip_dp_execute.pc_out_e <= 'h0;
			pip_dp_execute.forward_a_mux_e <= 'h0;
			pip_dp_execute.imm_out_e <= 'h0;

		end
		else begin
			pip_dp_execute.instruction_e <= pip_dp_decode.instruction_d;
			pip_dp_execute.rdata2_e <= forward_b_mux;  //data to memory is now change to the output of forward_b mux
			pip_dp_execute.alu_out_e <= alu_out_o;
			pip_dp_execute.pc_out_e <= pip_dp_decode.pc_out_d;
			pip_dp_execute.forward_a_mux_e <= forward_a_mux;
			pip_dp_execute.imm_out_e <= pip_dp_decode.imm_out_d;

			end

	 end
	 ////////////////////////////////////////////////////////////////////////////////


	mkr_lsu LSU(
                   .instruction_i(pip_dp_execute.instruction_e),.data_i(pip_dp_execute.rdata2_e),.dbus_address_i(pip_dp_execute.alu_out_e),
			       .we_o(lsu_out.we),.re_o(lsu_out.re),.uart_sel_o(lsu_out.uart_sel),.dmem_sel_o(lsu_out.dmem_sel),
        		   .input_data_o(lsu_out.input_data),.reg_address_o(lsu_out.reg_address)
);

	 mkr_data_mem Memory(
					.addr_i(lsu_out.reg_address),
					.data_in_i(lsu_out.input_data),
					.clk_i(clk_i) ,.rd_en_i(lsu_out.re),.wr_en_i(lsu_out.we),
					.func3_i(pip_dp_execute.instruction_e[14:12]),.mem_out_o(mem_out)
				);

	mkr_uart_regs UART_REGFILE(
         .clk_i(clk_i),.rst_ni(rst_ni),.uart_sel_i(lsu_out.uart_sel),.we_i(lsu_out.we),.rx_wr_i(uart_reg.uart_stop),.re_i(lsu_out.re),.data_transmitted_i(data_transmitted),
         .address_i(lsu_out.reg_address),.data_in_i(lsu_out.input_data),.rx_in_i(uart_reg.rx_data_out),
		.read_out_o(uart_reg.read_out),.uart_baud_rate_o(uart_reg.uart_baud_rate),
		.uart_data_o(uart_reg.uart_data),
		.load_signal_o(uart_reg.load_signal),.tx_signal_o(uart_reg.tx_signal),.stop_bit_o(uart_reg.stop_bit),.transmission_interrupt_o(transmission_interrupt_o),
		.receiving_interrupt_o(receiving_interrupt_o)
    );
//////////////////////////////////////MUX FOR SELECTING THE MEMORY PHASE OUTPUT BETWEEN UART AND MEMORY///////////////////////////////////
	always_comb begin
		case (lsu_out.dmem_sel)
			1'b1	: mem_phase_out = mem_out;
			1'b0    : mem_phase_out = uart_reg.read_out;
			default: mem_phase_out = mem_out;
		endcase		
		
	end

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////


	mkr_uart_top UART(
    		.clk_i(clk_i),.rst_ni(rst_ni),.tx_start_i(uart_reg.tx_signal),.load_i(uart_reg.load_signal),
    		.in_i(uart_reg.uart_data),.stop_bit_i(uart_reg.stop_bit),
    		.tx_baud_divisor_i(uart_reg.uart_baud_rate),.clk_rate_i(clk_rate_i),
    		.out_o(uart_out_o),.data_transmitted_o(data_transmitted),.data_out_o(uart_reg.rx_data_out),.stop_o(uart_reg.uart_stop)
);


////////////////////////////////////////////////////CSR////////////////////////////////////////////////////////////////////////////////////////////////

	mkr_csr_regfile CSR_REG_FILE(
	                     .clk_i(clk_i),.rst_ni(rst_ni),
    			         .pc_i(pip_dp_execute.pc_out_e),.wdata_i(pip_dp_execute.forward_a_mux_e),
    			         .address_i(pip_dp_execute.imm_out_e[11:0]),
						 .func3_i(pip_dp_execute.instruction_e[14:12]),
    			         .reg_wr_i(csr_reg_wr_i),.reg_rd_i(csr_reg_rd_i),
						 .is_mret_i(is_mret_i),
    			         .excep_i(interrupt_i),
						 .excep_taken_o(excep_taken),
    			        .excep_pc_o(csr_excep_pc),.rd_data_o(csr_rd_data)
	);


	//Memory  Register   for Pipelining////////////////////////////////////////////////
	 always @(posedge clk_i or negedge rst_ni)begin
		if (!rst_ni)begin
			pip_dp_memory.instruction_m <= 'h0;
			pip_dp_memory.mem_out_m <= 'h0;
			pip_dp_memory.alu_out_m <= 'h0;
			pip_dp_memory.pc_plus_m <= 'h0;
			pip_dp_memory.csr_rd_data_m <= 'h0;

		end
		else begin
			
			pip_dp_memory.instruction_m <= pip_dp_execute.instruction_e;
			pip_dp_memory.mem_out_m <= mem_phase_out;
			pip_dp_memory.alu_out_m <= pip_dp_execute.alu_out_e;
			pip_dp_memory.pc_plus_m <= pip_dp_execute.pc_out_e + 4;
			pip_dp_memory.csr_rd_data_m <= csr_rd_data;

			end

	 end
	 ////////////////////////////////////////////////////////////////////////////////


	
	 mkr_wb_stage WriteBack(.a_i(pip_dp_memory.mem_out_m),.b_i(pip_dp_memory.alu_out_m),.c_i(pip_dp_memory.pc_plus_m),.d_i(pip_dp_memory.csr_rd_data_m),.sel_i(wb_sel_i),.out_o(wb_out));
	



		
	endmodule
