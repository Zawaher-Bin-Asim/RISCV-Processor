module mkr_uart_sipo
(
    input logic      clk_i,rst_ni,
    input logic      take_value_i,get_output_i,
    input logic      data_in_i,
    input logic      [1:0] stop_bit_i,
    output logic     start_bit_o,stop_o,
    output logic     [7:0]data_out_o
);
logic [10:0] temp;

assign start_bit_o = (data_in_i == 1'b0);

always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
        temp <= 'h0;
        data_out_o <= 'h0;
        stop_o <= 1'b0;
    end
    else begin
        if (take_value_i) begin
            temp <= {data_in_i, temp[10:1]};
    
        end
        else if (get_output_i) begin
            if (stop_bit_i == 2'b10)begin
             data_out_o <= temp[8:1];
            end else  begin
                data_out_o <= temp[9:2];
            end
            stop_o <= 1'b1; // Check stop bits
        end
        else begin
            stop_o <= 1'b0;
        end
    end
end

endmodule
