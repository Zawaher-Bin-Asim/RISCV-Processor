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
    input logic     clk,reset,
    input logic     in,
    input logic     bit_clr,get_output,take_value,incre_counter,
    input logic     [1:0]stop_bit,
    output logic    [7:0]data_out,
    output logic    stop,start_bit,data_received,get_value
);

mkr_uart_sipo SIPO(
    .clk(clk), .reset(reset),
    .take_value(take_value), .get_output(get_output),
    .data_in(in),
    .stop_bit(stop_bit),
    .start_bit(start_bit), .stop(stop),
    .data_out(data_out)
);

mkr_uart_bit_counter Bit_Counter(
    .clk(clk), .reset(reset), .bit_clr(bit_clr),
    .incre_counter(incre_counter),
    .stop_bit(stop_bit),
    .data_received(data_received)
);

mkr_uart_sample_counter SAMLE_COUNTER(
    .clk(clk), .reset(reset),
    .start(start_bit),
    .get_value(get_value)
);

endmodule
