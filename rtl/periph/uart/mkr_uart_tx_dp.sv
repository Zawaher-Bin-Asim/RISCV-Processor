module mkr_uart_tx_dp
(
input logic         clk_i,rst_ni,load_en_i,tx_enable_i,tx_sel_i,
input logic         [7:0]in_i,
input logic         [1:0]stop_bit_i,
output logic        out_o,data_transmitted_o
);
logic piso_out;
logic idol = 1'b1;

mkr_uart_piso PISO(
    .clk_i(clk_i), .rst_ni(rst_ni),
    .tx_enable_i(tx_enable_i), .load_en_i(load_en_i),
    .in_i(in_i), .stop_bit_i(stop_bit_i), .out_o(piso_out)
);    

mkr_uart_tx_counter TX_COUNTER(
    .clk_i(clk_i), .rst_ni(rst_ni),
    .tx_enable_i(tx_enable_i), .stop_bit_i(stop_bit_i),
    .data_transmitted_o(data_transmitted_o)
);

mkr_uart_tx_mux TX_MUX(
    .a_i(idol), .b_i(piso_out),
    .sel_i(tx_sel_i),
    .out_o(out_o)
);

endmodule
