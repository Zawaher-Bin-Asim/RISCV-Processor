//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/14/2024 06:46:36 PM
// Design Name: 
// Module Name: baud_rate
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module mkr_uart_baud_gen
(
input logic clk_i,rst_ni,
input logic [31:0]clk_rate_i,    
input logic [31:0]tx_baud_divisor_i,
//input logic [31:0]rx_baud_divisor,    
output logic tx_baud_clk_o,
output logic rx_baud_clk_o
    );

 
// Counter register
 logic [31:0]tx_counter;
 logic  [31:0]rx_counter;
 logic  [31:0]rx_baud_divisor;      
 logic tx_eq , rx_eq ;
 logic tx_toggle , rx_toggle;

assign rx_baud_divisor = tx_baud_divisor_i/8;




////////////////////////////TRANSMITTER////////////////////////////////////////////////////
always_ff @( posedge clk_i or negedge rst_ni) begin 
    if (!rst_ni  || (tx_baud_divisor_i == 1'b0))begin
        tx_counter <= 'h0;
    end
    else 
        
        if (tx_counter == tx_baud_divisor_i-1)begin
            tx_counter <= 0;
        end
        else begin
            tx_counter <= tx_counter + 1;
        end
    
end
assign  tx_eq  = (tx_counter == tx_baud_divisor_i-1); //checking the condition and storing its value in the eq variable

always_ff @( posedge clk_i or negedge rst_ni ) begin 
    if (!rst_ni)begin
        tx_baud_clk_o <= 1'b0;
        tx_toggle  <= 1'b1;
    end
    else begin 
        if(tx_eq)begin    //if eq the first toggle then assign toggle to baud_clk
            tx_toggle <= ~tx_toggle;
            tx_baud_clk_o  <= tx_toggle;
        end

end

end


////////////////////////////RECEIVER////////////////////////////////////////////////////
always_ff @( posedge clk_i or negedge rst_ni) begin 
    if (!rst_ni || (rx_baud_divisor == 1'b0))begin
        rx_counter <= 'h0;
    end
    else 
        
        if (rx_counter == rx_baud_divisor-1)begin
            rx_counter <= 0;
        end
        else begin
            rx_counter <= rx_counter + 1;
        end
    
end
assign  rx_eq  = (rx_counter == rx_baud_divisor-1); //checking the condition and storing its value in the eq variable

always_ff @( posedge clk_i or negedge rst_ni ) begin 
    if (!rst_ni)begin
        rx_baud_clk_o <= 1'b0;
        rx_toggle  <= 1'b1;
    end
    else begin 
        if(rx_eq)begin    //if eq the first toggle then assign toggle to baud_clk
            rx_toggle <= ~rx_toggle;
            rx_baud_clk_o  <= rx_toggle;
        end

end

end


   
endmodule
