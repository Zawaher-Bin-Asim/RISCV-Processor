////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

///////////////////////////////////////For counting the tramnsmitted bits///////////////////////////////////////////////////

module mkr_uart_tx_counter
(
    input logic     clk,reset,
    input logic     tx_enable,
    input logic     [1:0]stop_bit,
    output logic    data_transmitted
);
reg [3:0] counter; // Adjusted width to accommodate up to 11 bits

always_ff @(posedge clk or negedge reset)begin
    if (!reset) begin
       counter <= 'h0;
       data_transmitted <= 1'b0;
    end
    else begin
        if(tx_enable)begin
            if (counter == (9 + stop_bit)) begin // Adjust max count based on stop bits
                data_transmitted <= 1'b1;
                counter <= 'h0;
            end
            else begin
                data_transmitted <= 1'b0;
                counter <= counter + 1;
            end
        end   
    end
end
    
endmodule
