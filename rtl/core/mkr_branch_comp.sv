module mkr_branch_comp
    import mkr_pkg::*;
(
input logic [width-1:0]rdata1_i,rdata2_i,instruction_i,
output logic branch_taken_o 
    );
   
 logic [6:0]opcode;
 logic [2:0]func3;  
 logic cmp_not_zero, cmp_overflow;
 logic [31:0] cmp_neg;
 logic [32:0] cmp_output; 
 
 assign opcode = instruction_i[6:0];
 assign func3 = instruction_i[14:12];
    
 
 assign cmp_output = {rdata1_i}-{rdata2_i};
 assign cmp_not_zero = |cmp_output[31:0];
 assign cmp_neg = cmp_output[31];
 assign cmp_overflow = (cmp_neg & ~rdata1_i[31] & rdata2_i[31])|(~cmp_neg & rdata1_i[31] & ~rdata2_i[31]);   
    
 always_comb begin
        case(opcode)
            B_TYPE:begin
                case(func3)
                    BEQ : branch_taken_o = ~(cmp_not_zero);
                    BNE : branch_taken_o = cmp_not_zero;
                    BLT : branch_taken_o = (cmp_neg ^ cmp_overflow);
                    BLTU: branch_taken_o = cmp_output[32];
                    BGE : branch_taken_o = ~(cmp_neg ^ cmp_overflow);
                    BGEU: branch_taken_o = ~cmp_output[32];
                default : branch_taken_o = 1'h0;
                endcase 
            end
            
            JAL:begin branch_taken_o = 1'h1; end
           
            JALR:begin branch_taken_o = 1'h1; end
            
        default: branch_taken_o = 1'h0;            
        endcase
        end            
endmodule
