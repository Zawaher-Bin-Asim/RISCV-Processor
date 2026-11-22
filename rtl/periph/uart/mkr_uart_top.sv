module mkr_uart_top
(
    input logic     clk_i,rst_ni,tx_start_i,load_i,
    input logic     [7:0]in_i,
    input logic     [31:0]tx_baud_divisor_i,clk_rate_i,
    input logic     [1:0]stop_bit_i,
    output logic    out_o,data_transmitted_o,stop_o,
    output logic    [7:0]data_out_o

);

//Tx
logic  tx_enable,load_en,tx_sel;
logic tx_baud_clk,rx_baud_clk;
//Rx
logic get_value,data_received,start_bit;
logic bit_clr,get_output,take_value,incre_counter;



mkr_uart_baud_gen Baud_CLK(
.clk_i(clk_i),.rst_ni(rst_ni),
.tx_baud_divisor_i(tx_baud_divisor_i),.clk_rate_i(clk_rate_i),
.tx_baud_clk_o(tx_baud_clk),
.rx_baud_clk_o(rx_baud_clk)
    );

mkr_uart_tx_ctrl TX_CONTROLLER(
          .clk_i(tx_baud_clk) ,.rst_ni(rst_ni),.tx_start_i(tx_start_i),.load_i(load_i),.data_transmitted_i(data_transmitted_o),   //inputs
           .tx_enable_o(tx_enable),.load_en_o(load_en),.tx_sel_o(tx_sel)       //outputs
);


mkr_uart_tx_dp TX_DATAPATH(
        .clk_i(tx_baud_clk),.rst_ni(rst_ni),.load_en_i(load_en),.tx_enable_i(tx_enable),.tx_sel_i(tx_sel), //input
        .in_i(in_i),.stop_bit_i(stop_bit_i),   //input
        .out_o(out_o),.data_transmitted_o(data_transmitted_o)//output

);


mkr_uart_rx_ctrl RX_CONTROLLER(
                        .clk_i(rx_baud_clk),.rst_ni(rst_ni),
                        .get_value_i(get_value),.data_received_i(data_received),.start_bit_i(start_bit),.stop_i(stop_o),
                        .bit_clr_o(bit_clr),.get_output_o(get_output),.take_value_o(take_value),.incre_counter_o(incre_counter)
);

mkr_uart_rx_dp RX_DATAPATH(
                    .clk_i(rx_baud_clk),.rst_ni(rst_ni),
                    .in_i(out_o),.stop_bit_i(stop_bit_i),
                    .bit_clr_i(bit_clr),.get_output_i(get_output),.take_value_i(take_value),.incre_counter_i(incre_counter),
                    .data_out_o(data_out_o),
                    .stop_o(stop_o),.start_bit_o(start_bit),.data_received_o(data_received),.get_value_o(get_value)

);

    
endmodule
