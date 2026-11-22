////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

///////////////////////////////////////For counting the tramnsmitted bits///////////////////////////////////////////////////

module mkr_uart_tx_counter
(
    input logic     clk_i,rst_ni,
    input logic     tx_enable_i,
    input logic     [1:0]stop_bit_i,
    output logic    data_transmitted_o
);
reg [3:0] counter; // Adjusted width to accommodate up to 11 bits

always_ff @(posedge clk_i or negedge rst_ni)begin
    if (!rst_ni) begin
       counter <= 'h0;
       data_transmitted_o <= 1'b0;
    end
    else begin
        if(tx_enable_i)begin
            if (counter == (9 + stop_bit_i)) begin // Adjust max count based on stop bits
                data_transmitted_o <= 1'b1;
                counter <= 'h0;
            end
            else begin
                data_transmitted_o <= 1'b0;
                counter <= counter + 1;
            end
        end   
    end
end
    
endmodule
