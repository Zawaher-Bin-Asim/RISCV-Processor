//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/14/2024 07:25:57 PM
// Design Name: 
// Module Name: baud_rate_tb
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

module mkr_uart_rx_ctrl
(
    input logic         clk_i,rst_ni,
    input logic         get_value_i,data_received_i,start_bit_i,stop_i,
    output logic        bit_clr_o,get_output_o,take_value_o,incre_counter_o
);
logic   [1:0]c_state,n_state;
parameter  S0 = 2'b00, S1 = 2'b01, S2 = 2'b10, S3 = 2'b11;

always_ff @( posedge clk_i or negedge rst_ni ) begin 
    if (!rst_ni)begin
        c_state <= S0;
    end
    else begin
        c_state <= n_state;
    end

end
always_comb begin
    case (c_state)  
        S0  : begin if (start_bit_i) n_state =  S1;
                    else  n_state = S0; end
        S1  : begin if (get_value_i) n_state = S2;
                    else if (data_received_i)   n_state = S3; 
                    else n_state = S1 ;end
        S2  : begin if (data_received_i) n_state = S3;
                    else     n_state =  S1;end
        S3  : begin if (stop_i) n_state = S0;
                    else     n_state =  S3;end
                             
        default :     n_state = S0;
    endcase           
end
    
always_comb begin 
    case (c_state)
       S0 : begin
            bit_clr_o       = 1'b1;
            get_output_o    = 1'b0;
            take_value_o    = 1'b0;
            incre_counter_o = 1'b0;
       end 
       S1  : begin

            bit_clr_o       = 1'b0;
            get_output_o    = 1'b0;
            take_value_o    = 1'b0;
            incre_counter_o = 1'b0;                 
       
       end
       S2  : begin

            bit_clr_o       = 1'b0;
            get_output_o    = 1'b0;
            take_value_o    = 1'b1;
            incre_counter_o = 1'b1;

       end
       S3  : begin

            bit_clr_o       = 1'b1;
            get_output_o    = 1'b1;
            take_value_o    = 1'b0;
            incre_counter_o = 1'b0;

       end


        default: begin
            bit_clr_o       = 1'b1;
            get_output_o    = 1'b0;
            take_value_o    = 1'b0;
            incre_counter_o = 1'b0;

        end
    endcase
    
end


endmodule
