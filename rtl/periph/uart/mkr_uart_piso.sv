/////////////////////////Parallel In Serial OUt Shift Register/////////////////////////////////////////////////////////////////

module mkr_uart_piso
(
input logic            clk_i,rst_ni,
input logic            tx_enable_i,load_en_i,
input logic            [7:0]in_i,  
input logic            [1:0]stop_bit_i,
output logic           out_o
);
logic [10:0]q;

always_ff @( posedge clk_i or negedge rst_ni ) begin 
    if (!rst_ni)begin
        q <= 11'b11111111111;
    end    
    else begin  
        if (load_en_i)begin
            q[0]    <= 1'b0; // Start bit
            q[8:1]  <= in_i;   // Data bits
            q[9]    <= 1'b1; // First stop bit
            q[10]   <= 1'b1; // Second stop bit if needed
        end    
        else begin
            if (tx_enable_i) begin
                out_o <= q[0];
                q  <= q >> 1;  
            end
            else 
                out_o <= 1'b1;
        end
    end
end
    
endmodule
