module mkr_alu
    import mkr_pkg::*;
(
input logic [width-1:0]operand_a,operand_b,
input logic [width_alu-1:0]alu_op,
output logic [width-1:0]result 
 );
 
 alu_op_e operation; 

always_comb begin
    case (alu_op)
        ADD: result = operand_a + operand_b;
        SUB: result = operand_a - operand_b;
        SRA: result = operand_a >> operand_b;
        SRL: result = operand_a >>> operand_b;
        SLL: result = operand_a << operand_b;
        AND: result = operand_a & operand_b;
        OR: result = operand_a | operand_b;
        XOR: result = operand_a ^ operand_b;
        SLT: result = (operand_a < operand_b) ? 1 : 0;
        SLTU: result = (operand_a < operand_b) ? 1 : 0; // Assuming unsigned comparison
        UPPER : result = operand_b;
        default: result = 0; // Default operation
    endcase
end

endmodule
