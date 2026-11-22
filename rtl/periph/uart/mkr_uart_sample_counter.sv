module mkr_uart_sample_counter
(
    input logic clk, reset,
    input logic start,
    output logic get_value
);

    logic [2:0] counter;
    logic started;

    always_ff @(posedge clk or negedge reset) begin
        if (!reset) begin
            counter <= 3'b000;
            started <= 1'b0;
            get_value <= 1'b0;
        end
        else begin
            if (!started && start) begin // First positive edge of start
                counter <= 3'b000;
                started <= 1'b1;
            end
            else if (counter == 3'b100) begin
                counter <= counter + 1;
                get_value <= 1'b1;
            end
            else if (counter == 3'b111) begin
                counter <= 3'b000;
                get_value <= 1'b0;
            end
            else begin
                counter <= counter + 1;
                get_value <= 1'b0;
            end
        end
    end
endmodule
