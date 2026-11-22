    

//Instruction_Memory

module mkr_instr_mem
    import mkr_pkg::*;
#(
    parameter string INIT_FILE = ""
) (
input logic [width-1:0]addr,
output logic [width-1 : 0]instruction
);

logic [width-1:0]inst_mem[depth-1:0];

initial begin
    if (INIT_FILE != "") $readmemh(INIT_FILE, inst_mem);
`ifndef SYNTHESIS
        // simulation override: +MKR_IMEM_INIT=<file>
        begin
            string f;
            if ($value$plusargs("MKR_IMEM_INIT=%s", f)) $readmemh(f, inst_mem);
        end
`endif
   
 end
 
 assign instruction = inst_mem[addr[address-1:2]];
 
    

endmodule
