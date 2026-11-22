//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/19/2024 10:55:29 AM
// Design Name: 
// Module Name: singlecycle
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module mkr_core
    import mkr_pkg::*;
(
input  logic clk_i,rst_ni,enable_f_i,enable_pc_i,
input  logic [width-1:0]clk_rate_i,
output logic [width-1:0]alu_out_o,fetch_instruction_o,
output logic uart_out_o,
output logic transmission_interrupt_o,receiving_interrupt_o
  );
  logic [width_alu-1:0]alu_op;
  logic reg_wr,reg_wr_e,reg_wr_m,rs1_sel,rs2_sel,rd_en,wr_en,csr_reg_wr,csr_reg_rd,is_mret;
  logic [1:0]wb_sel;
  logic [7:0]timer;
  logic [width-1:0]timer_interrupt_occured,uart_interrupt_dummy,uart_interrupt ;
  logic [width-1:0]interuppt;
  logic interrupt_start ;

  assign interuppt = timer_interrupt_occured | uart_interrupt;

mkr_datapath DP(.alu_op_i(alu_op),.clk_i(clk_i),.clk_rate_i(clk_rate_i), .rst_ni(rst_ni),.enable_f_i(enable_f_i),.enable_pc_i(enable_pc_i),.interrupt_i(interuppt),
            .reg_wr_i(reg_wr),.reg_wr_e_i(reg_wr_e),.reg_wr_m_i(reg_wr_m),.rs1_sel_i(rs1_sel),.rs2_sel_i(rs2_sel),.wb_sel_i(wb_sel),.wr_en_i(wr_en),.rd_en_i(rd_en),
            .csr_reg_wr_i(csr_reg_wr),.csr_reg_rd_i(csr_reg_rd),.is_mret_i(is_mret),
             .alu_out_o(alu_out_o),.fetch_instruction_o(fetch_instruction_o),.uart_out_o(uart_out_o),.transmission_interrupt_o(transmission_interrupt_o),.receiving_interrupt_o(receiving_interrupt_o)
             );
	
	
mkr_control_unit CT(.clk_i(clk_i),.rst_ni(rst_ni), .instruction_i(fetch_instruction_o), .alu_op_o(alu_op),.reg_wr_o(reg_wr),.reg_wr_e_o(reg_wr_e),.reg_wr_m_o(reg_wr_m),.rs1_sel_o(rs1_sel),.rs2_sel_o(rs2_sel),.wb_sel_o(wb_sel),.wr_en_o(wr_en),.rd_en_o(rd_en),
              .csr_reg_wr_o(csr_reg_wr),.csr_reg_rd_o(csr_reg_rd),.is_mret_o(is_mret) );

/////////////////////////////////////////////////EXTERNAL INTERRUPT (UART)///////////////////////////////////////////////////////////////
always_comb begin 
  if (transmission_interrupt_o || receiving_interrupt_o) begin
    uart_interrupt_dummy = 32'h0001_0800;
  
  end
  else begin

    uart_interrupt_dummy = 32'h0000_0000;


  end
end
//because the uart interrupt depends on the the transmission and received signal that are running on the baud_rate clk 
//so the  interrrupt  signal remains high for very long time so in order to turn on the interrupt signal for only one cycle and remain off afterwards 
// so that the csr registers's value don't change that depends on the interrupt signal because if the interrupt signal remains high for long time  the value of registers change  in each ccycle especially mepc register trhat we don't want  
always_ff @(posedge clk_i or negedge rst_ni )begin
  if (!rst_ni)begin
    uart_interrupt <= 32'h0000_0000;
    interrupt_start <= 1'b0;    
  end
  else if (!interrupt_start && uart_interrupt_dummy == 32'h0001_0800)begin
    uart_interrupt <= 32'h0001_0800;
    interrupt_start <= 1'b1;  // this signal makes sure that interrupt signal turns on for only one cycle
  end
  else begin
    uart_interrupt <= 32'h0000_0000;
  end
end 




///////////////////////////////////////////////////////////////Timer Interuppt/////////////////////////////////////////////////////////	
always_ff @(posedge clk_i or negedge rst_ni)  begin
		if (!rst_ni) begin
			timer <= 8'b0000_0000;
		end
		else begin
		if (timer == 8'b0011_1111) begin
			timer_interrupt_occured <= 32'h0000_0080;
      timer <= 8'b0000_0000;
		end
		else begin
			timer <= timer + 1;
      timer_interrupt_occured <= 32'h0000_0000;

		end
    end 
	end
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

endmodule
