//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/14/2024 07:25:57 PM
// Design Name: 
// Module Name: baud_rate_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module mkr_uart_rx_dp
(
    input logic     clk_i,rst_ni,
    input logic     in_i,
    input logic     bit_clr_i,get_output_i,take_value_i,incre_counter_i,
    input logic     [1:0]stop_bit_i,
    output logic    [7:0]data_out_o,
    output logic    stop_o,start_bit_o,data_received_o,get_value_o
);

mkr_uart_sipo SIPO(
    .clk_i(clk_i), .rst_ni(rst_ni),
    .take_value_i(take_value_i), .get_output_i(get_output_i),
    .data_in_i(in_i),
    .stop_bit_i(stop_bit_i),
    .start_bit_o(start_bit_o), .stop_o(stop_o),
    .data_out_o(data_out_o)
);

mkr_uart_bit_counter Bit_Counter(
    .clk_i(clk_i), .rst_ni(rst_ni), .bit_clr_i(bit_clr_i),
    .incre_counter_i(incre_counter_i),
    .stop_bit_i(stop_bit_i),
    .data_received_o(data_received_o)
);

mkr_uart_sample_counter SAMLE_COUNTER(
    .clk_i(clk_i), .rst_ni(rst_ni),
    .start_i(start_bit_o),
    .get_value_o(get_value_o)
);

endmodule
