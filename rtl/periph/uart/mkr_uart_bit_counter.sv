module mkr_uart_bit_counter
(
    input logic     clk_i,rst_ni,bit_clr_i,  
    input logic     incre_counter_i,
    input logic     [1:0] stop_bit_i,
    output logic    data_received_o
    );
localparam  max_bits = 10;

logic [3:0] counter;

always_ff @(posedge clk_i or negedge rst_ni) begin
    if(!rst_ni | bit_clr_i) begin
        counter <= 'h0;
    end
    else begin
        if (counter == (max_bits + stop_bit_i - 1 )) begin // Adjust max count based on stop bits
            data_received_o <= 1'b1;
        end
        else begin
            data_received_o <= 1'b0;
            if (incre_counter_i) begin
                counter <= counter + 1;
            end
        end
    end
end

endmodule
