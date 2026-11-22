//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/28/2024 01:40:03 AM
// Design Name: 
// Module Name: csr_reg_file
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

module mkr_csr_regfile
    import mkr_pkg::*;
    import mkr_csr_pkg::*;
(
    input logic         clk_i,rst_ni,
    input logic         [width-1:0]pc_i,wdata_i,
    input logic         [2:0]func3_i,
    input logic         [addr_width-1:0]address_i,
    input logic         reg_wr_i,reg_rd_i,is_mret_i,
    input logic         [width-1:0]excep_i,
    output logic        excep_taken_o,
    output logic        [width-1:0]excep_pc_o,rd_data_o

    );
mkr_csr_addr_e      csr_registers;
csr_op_e            csr_op;

logic   interrupt_occured;
logic   [width-1:0]csr_mip_reg, csr_mie_reg, csr_mcause_reg, csr_mepc_reg, csr_mstatus_reg, csr_mtvec_reg;
logic   csr_mcause_wr_flag,csr_mstatus_wr_flag,csr_mip_wr_flag,csr_mie_wr_flag,csr_mepc_wr_flag,csr_mtvec_wr_flag;
logic   [width-1:0] vector_in, non_vector_in, vector_out;

assign interrupt_occured = (((csr_mip_reg[7] && csr_mie_reg[7]) || (csr_mip_reg[11] && csr_mie_reg[11]) || (csr_mip_reg[11] && csr_mip_reg[16] && csr_mie_reg[11] && csr_mie_reg[16]) ) && csr_mstatus_reg[3]);  //checking the interuppt
assign excep_taken_o = (is_mret_i | interrupt_occured);  //setting the exception taken flag
assign vector_in = (csr_mcause_reg<<2)+{csr_mtvec_reg[31:2],2'b00};
assign non_vector_in = {csr_mtvec_reg[31:2],2'b00};

mkr_mux2 MUX_VECTOR (.a_i(non_vector_in),.b_i(vector_in),.sel_i(csr_mtvec_reg[0]),.out_o(vector_out));

mkr_mux2 MUX_IS_MRET (.a_i(vector_out),.b_i(csr_mepc_reg),.sel_i(is_mret_i),.out_o(excep_pc_o));


//////////////////////////////////////////////////REG_READ/////////////////////////////////////////////
//the bits that are zero are not to be written and guves zero on read 

always_comb begin 
    rd_data_o = 'h0;
    if (reg_rd_i) begin

        case (address_i)

            mstatus : begin
                            rd_data_o[2:0] = 'h0;
                            rd_data_o[3] = csr_mstatus_reg[3];
                            rd_data_o[6:4] = 'h0;
                            rd_data_o[7] = csr_mstatus_reg[7];
                            rd_data_o[10:8] = 'h0;
                            rd_data_o[12:11] = csr_mstatus_reg[12:11];
                            rd_data_o[31:13] = 'h0;
            end    
            mie     : begin     
                            rd_data_o[6:0] = 6'h0;
                            rd_data_o[7] = csr_mie_reg[7];
                            rd_data_o[10:8] = 3'h0;
                            rd_data_o[11] = csr_mie_reg[11];
                            rd_data_o[15:12] = 4'h0;
                            rd_data_o[31:16] = csr_mie_reg[31:16];
                            
            end

            mtvec   : rd_data_o = csr_mtvec_reg;
            mepc    : rd_data_o = csr_mepc_reg;
            mcause  : rd_data_o = csr_mcause_reg;
            mip     : begin     
                            rd_data_o[6:0] = 6'h0;
                            rd_data_o[7] = csr_mip_reg[7];
                            rd_data_o[10:8] = 3'h0;
                            rd_data_o[11] = csr_mip_reg[11];
                            rd_data_o[15:12] = 4'h0;
                            rd_data_o[31:16] = csr_mip_reg[31:16];
            end
           
            default  : rd_data_o = 'h0;
        endcase
    end
    
end

/////////////////////////////////////////////////////////////////////////////////////////////////////////////////

////////////////////////////////////////////REG_WRITE////////////////////////////////////////////////////////////
always_comb begin
    csr_mcause_wr_flag = 1'b0;
    csr_mstatus_wr_flag = 1'b0;
    csr_mie_wr_flag = 1'b0;
    csr_mip_wr_flag = 1'b0;
    csr_mtvec_wr_flag = 1'b0;
    csr_mepc_wr_flag = 1'b0;
    
    if (reg_wr_i) begin

        case (address_i)
          mstatus  : csr_mstatus_wr_flag = 1'b1;
          mcause   : csr_mcause_wr_flag = 1'b1;
          mie      : csr_mie_wr_flag = 1'b1;
          mip      : csr_mip_wr_flag = 1'b1;
          mtvec    : csr_mtvec_wr_flag = 1'b1;
          mepc     : csr_mepc_wr_flag = 1'b1;        

        endcase
        
    end

    end
//////////////Updating the Registers//////////////////////////////////////////////////////////////////////////////////////

//the bits written here are write only else other bits are read only .

//MCAUSES
always_ff @( posedge clk_i or negedge rst_ni) begin 
    if (!rst_ni) begin
        csr_mcause_reg  <= 'h0;
        end
    else begin 
           // Timer Interrupt Pending
			if (excep_i[7] == 1'b1) begin
				csr_mcause_reg <= {1'b1,27'h0,4'b0111};
			end
		// External Interrupt Pending
			if (excep_i[11] == 1'b1) begin
				csr_mcause_reg <= {1'b1,27'h0,4'b1011};
			end
        // Uart Interrupt Pending
			if (excep_i[16] == 1'b1) begin
				csr_mcause_reg <= {1'b1,23'h0,8'b10000};
			end
		end
	end


//MSTATUS
always_ff @(posedge clk_i or negedge rst_ni ) begin 
    if (!rst_ni) begin
        csr_mstatus_reg  <= 'h0;
        end
    else if (csr_mstatus_wr_flag) begin
        if(func3_i == CSRRC || func3_i == CSRRCI)begin
            csr_mstatus_reg[3] <=  ~wdata_i[3];        
            csr_mstatus_reg[7] <=  ~wdata_i[7];
            csr_mstatus_reg[12:11] <=  ~wdata_i[12:11];
        end
        else begin
            csr_mstatus_reg[3] <=  wdata_i[3];        
            csr_mstatus_reg[7] <=  wdata_i[7];
            csr_mstatus_reg[12:11] <=  wdata_i[12:11];
        end
    end
end

//MIE
always_ff @(posedge clk_i or negedge rst_ni ) begin 
    if (!rst_ni) begin
        csr_mie_reg  <= 'h0;
        end
    else if (csr_mie_wr_flag) begin
        if(func3_i == CSRRC || func3_i == CSRRCI)begin
                csr_mie_reg[7] <= ~wdata_i[7]; //Timer Interrupt
                csr_mie_reg[11] <= ~wdata_i[11]; // External Interrupt
                csr_mie_reg[16] <= ~wdata_i[16]; //Uart Interrupt
        end
        else begin
            csr_mie_reg[7] <= wdata_i[7];
            csr_mie_reg[11] <= wdata_i[11];
            csr_mie_reg[16] <= wdata_i[16];
        end
    end
end

//MTVEC
always_ff @(posedge clk_i or negedge rst_ni ) begin 
    if (!rst_ni) begin
        csr_mtvec_reg  <= 'h0;
        end
    else if (csr_mtvec_wr_flag) begin
        if(func3_i == CSRRC || func3_i == CSRRCI)begin
            csr_mtvec_reg  <= ~wdata_i;
        end
        else begin
            csr_mtvec_reg  <= wdata_i;
        end   
    end
end



// Update the mip (Machine Interrupt Pending) CSR
always_ff @(posedge clk_i or negedge rst_ni ) begin 
    if (!rst_ni) begin
        csr_mip_reg  <= 'h0;
        end
    else begin
    
    // Timer Interrupt Pending
			if (excep_i[7] == 1'b1) begin
				csr_mip_reg[7] <= 1'b1;
			end
			else begin
				csr_mip_reg[7] <= 1'b0;
			end
		// External Interrupt Pending
			if (excep_i[11] == 1'b1) begin
				csr_mip_reg[11] <= 1'b1;
			end
			else begin
				csr_mip_reg[11] <= 1'b0;
			end
        // Uart Interrupt (we will  high  both(11 & 16) bits of mip register
           // External Interrupt Pending
			if (excep_i[16] == 1'b1) begin
				csr_mip_reg[11] <= 1'b1;
                csr_mip_reg[16] <= 1'b1;
			end
			else begin
                csr_mip_reg[11] <= 1'b0;
                csr_mip_reg[16] <= 1'b0;
			end 
end

end

//MEPC
always_ff @(posedge clk_i or negedge rst_ni ) begin 
    if (!rst_ni) begin
        csr_mepc_reg  <= 'h0;
        end
    else begin 
        
        if (interrupt_occured) begin
            csr_mepc_reg <=  pc_i;
        end 
        end   

end



endmodule
