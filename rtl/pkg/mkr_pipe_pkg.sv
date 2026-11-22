// Pipeline-register structs (was src/pip.svh)
package mkr_pipe_pkg;
    import mkr_pkg::*;

typedef struct {
     logic [width-1:0]pc_out_f;
     logic [width-1:0]instruction_f;
    
    
} mkr_pipe_fetch_t;


typedef struct {
     logic [width-1:0]instruction_d;
     logic [width-1:0]rdata1_d;
     logic [width-1:0]rdata2_d;
     logic [width-1:0]imm_out_d;
     logic [width-1:0]pc_out_d;

    
    
} mkr_pipe_decode_t;

typedef struct {
     logic [width-1:0]instruction_e;
     logic [width-1:0]alu_out_e;
     logic [width-1:0]rdata2_e;
     logic [width-1:0]pc_out_e;
     logic [width-1:0]imm_out_e;
     logic [width-1:0]forward_a_mux_e;
     
	 
    
} mkr_pipe_execute_t;

typedef struct {
    logic [width-1:0]mem_out_m;
    logic [width-1:0]pc_plus_m;
	logic [width-1:0]instruction_m;
	logic [width-1:0]alu_out_m;
     logic [width-1:0]csr_rd_data_m;
    
    
} mkr_pipe_memory_t;

typedef struct  {
     logic         we,re,uart_sel,dmem_sel;
     logic        [width-1:0]input_data,reg_address;

} mkr_lsu_out_t;

endpackage : mkr_pipe_pkg
