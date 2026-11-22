    

//Instruction_Memory

module mkr_instr_mem
    import mkr_pkg::*;
(
input logic [width-1:0]addr,
output logic [width-1 : 0]instruction
);

logic [width-1:0]inst_mem[depth-1:0];

initial begin
    $readmemh("/home/zawaher-bin-asim/RISCV_UART/riscv_uart.srcs/sources_1/new/main.txt",inst_mem);
   
 end
 
 assign instruction = inst_mem[addr[address-1:2]];
 
    

endmodule
