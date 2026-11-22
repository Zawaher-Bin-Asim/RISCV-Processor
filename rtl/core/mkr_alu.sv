module mkr_alu
    import mkr_pkg::*;
(
input logic [width-1:0]operand_a_i,operand_b_i,
input logic [width_alu-1:0]alu_op_i,
output logic [width-1:0]result_o 
 );
 
 alu_op_e operation; 

always_comb begin
    case (alu_op_i)
        ADD: result_o = operand_a_i + operand_b_i;
        SUB: result_o = operand_a_i - operand_b_i;
        SRA: result_o = operand_a_i >> operand_b_i;
        SRL: result_o = operand_a_i >>> operand_b_i;
        SLL: result_o = operand_a_i << operand_b_i;
        AND: result_o = operand_a_i & operand_b_i;
        OR: result_o = operand_a_i | operand_b_i;
        XOR: result_o = operand_a_i ^ operand_b_i;
        SLT: result_o = (operand_a_i < operand_b_i) ? 1 : 0;
        SLTU: result_o = (operand_a_i < operand_b_i) ? 1 : 0; // Assuming unsigned comparison
        UPPER : result_o = operand_b_i;
        default: result_o = 0; // Default operation
    endcase
end

endmodule
