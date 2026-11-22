// UART register map and register-file struct (split out of src/sc.svh and src/pip.svh)
package mkr_uart_pkg;
    import mkr_pkg::*;

typedef enum logic [31:0] {
    UART_TX_DATA_REG        = 32'h8000_0000,
    UART_BAUD_REG           = 32'h8000_0004,
    UART_CTRL_REG           = 32'h8000_0008,
    UART_RX_DATA_REG        = 32'h8000_000C,
    UART_INTERRUPT_EN_REG   = 32'h8000_0010,
    UART_INTERRUPT_PEN_REG  = 32'h8000_0014

} mkr_uart_reg_addr_e;

typedef struct packed {
   logic        [width-1:0]read_out,uart_baud_rate;
   logic        [7:0]uart_data,rx_data_out;
   logic        load_signal,tx_signal,uart_stop;
   logic        [1:0]stop_bit;

} mkr_uart_regfile_t;

endpackage : mkr_uart_pkg
