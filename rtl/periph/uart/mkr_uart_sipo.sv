module mkr_uart_sipo
(
    input logic      clk,reset,
    input logic      take_value,get_output,
    input logic      data_in,
    input logic      [1:0] stop_bit,
    output logic     start_bit,stop,
    output logic     [7:0]data_out
);
logic [10:0] temp;

assign start_bit = (data_in == 1'b0);

always_ff @(posedge clk or negedge reset) begin
    if (!reset) begin
        temp <= 'h0;
        data_out <= 'h0;
        stop <= 1'b0;
    end
    else begin
        if (take_value) begin
            temp <= {data_in, temp[10:1]};
    
        end
        else if (get_output) begin
            if (stop_bit == 2'b10)begin
             data_out <= temp[8:1];
            end else  begin
                data_out <= temp[9:2];
            end
            stop <= 1'b1; // Check stop bits
        end
        else begin
            stop <= 1'b0;
        end
    end
end

endmodule
