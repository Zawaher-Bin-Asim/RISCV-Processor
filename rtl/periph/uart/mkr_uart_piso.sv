/////////////////////////Parallel In Serial OUt Shift Register/////////////////////////////////////////////////////////////////

module mkr_uart_piso
(
input logic            clk,reset,
input logic            tx_enable,load_en,
input logic            [7:0]in,  
input logic            [1:0]stop_bit,
output logic           out
);
logic [10:0]q;

always_ff @( posedge clk or negedge reset ) begin 
    if (!reset)begin
        q <= 11'b11111111111;
    end    
    else begin  
        if (load_en)begin
            q[0]    <= 1'b0; // Start bit
            q[8:1]  <= in;   // Data bits
            q[9]    <= 1'b1; // First stop bit
            q[10]   <= 1'b1; // Second stop bit if needed
        end    
        else begin
            if (tx_enable) begin
                out <= q[0];
                q  <= q >> 1;  
            end
            else 
                out <= 1'b1;
        end
    end
end
    
endmodule
