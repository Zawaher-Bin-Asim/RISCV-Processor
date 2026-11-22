module mkr_uart_sample_counter
(
    input logic clk_i, rst_ni,
    input logic start_i,
    output logic get_value_o
);

    logic [2:0] counter;
    logic started;

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            counter <= 3'b000;
            started <= 1'b0;
            get_value_o <= 1'b0;
        end
        else begin
            if (!started && start_i) begin // First positive edge of start
                counter <= 3'b000;
                started <= 1'b1;
            end
            else if (counter == 3'b100) begin
                counter <= counter + 1;
                get_value_o <= 1'b1;
            end
            else if (counter == 3'b111) begin
                counter <= 3'b000;
                get_value_o <= 1'b0;
            end
            else begin
                counter <= counter + 1;
                get_value_o <= 1'b0;
            end
        end
    end
endmodule
