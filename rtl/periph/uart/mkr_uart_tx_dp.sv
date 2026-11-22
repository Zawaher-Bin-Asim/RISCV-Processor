module mkr_uart_tx_dp
(
input logic         clk,reset,load_en,tx_enable,tx_sel,
input logic         [7:0]in,
input logic         [1:0]stop_bit,
output logic        out,data_transmitted
);
logic piso_out;
logic idol = 1'b1;

mkr_uart_piso PISO(
    .clk(clk), .reset(reset),
    .tx_enable(tx_enable), .load_en(load_en),
    .in(in), .stop_bit(stop_bit), .out(piso_out)
);    

mkr_uart_tx_counter TX_COUNTER(
    .clk(clk), .reset(reset),
    .tx_enable(tx_enable), .stop_bit(stop_bit),
    .data_transmitted(data_transmitted)
);

mkr_uart_tx_mux TX_MUX(
    .a(idol), .b(piso_out),
    .sel(tx_sel),
    .out(out)
);

endmodule
