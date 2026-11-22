module mkr_uart_bit_counter
(
    input logic     clk,reset,bit_clr,  
    input logic     incre_counter,
    input logic     [1:0] stop_bit,
    output logic    data_received
    );
localparam  max_bits = 10;

logic [3:0] counter;

always_ff @(posedge clk or negedge reset) begin
    if(!reset | bit_clr) begin
        counter <= 'h0;
    end
    else begin
        if (counter == (max_bits + stop_bit - 1 )) begin // Adjust max count based on stop bits
            data_received <= 1'b1;
        end
        else begin
            data_received <= 1'b0;
            if (incre_counter) begin
                counter <= counter + 1;
            end
        end
    end
end

endmodule
