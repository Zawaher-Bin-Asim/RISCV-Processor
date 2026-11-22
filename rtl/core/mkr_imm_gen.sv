//Immediate Generation

module mkr_imm_gen
    import mkr_pkg::*;
(
input logic [width-1:0]instruction_i,
output logic [width-1:0]imm_out_o
    );
 logic [6:0]opcode;
 logic [2:0]func3;
 
 assign opcode = instruction_i[6:0];
 assign func3 = instruction_i[14:12];
 
 always_comb begin
    case(opcode)
        R_TYPE : begin imm_out_o = 'h0; end
    
        I_TYPE : begin
            case(func3)
                3'b001: imm_out_o = {23'b0,instruction_i[24:20]};
				3'b101: imm_out_o = {23'b0,instruction_i[24:20]};
				default: imm_out_o = {{20{instruction_i[31]}},instruction_i[31:20]};
				endcase
				end  
	
		LOAD  :   begin imm_out_o = {{20{instruction_i[31]}},instruction_i[31:20]}; end	
		
		S_TYPE: begin imm_out_o = {{20{instruction_i[31]}},instruction_i[31:25],instruction_i[11:7]}; end	
		
		B_TYPE: begin imm_out_o = {{20{instruction_i[31]}},instruction_i[7],instruction_i[30:25],instruction_i[11:8],1'b0}; end
        
        LUI   :    begin imm_out_o = {instruction_i[31:12],12'b0}; end
		
		AUIPC :  begin imm_out_o = {instruction_i[31:12],12'b0}; end
		
		JAL:    begin imm_out_o = {{12{instruction_i[31]}}, instruction_i[19:12], instruction_i[20], instruction_i[30:21], 1'b0}; end
		
		JALR:   begin imm_out_o = {{20{instruction_i[31]}},instruction_i[31:20]}; end	

        CSR:    begin imm_out_o = {{20{instruction_i[31]}},instruction_i[31:20]}; end
                        
        default : imm_out_o = 'h0;
   
   
   endcase
   end   
        
endmodule
