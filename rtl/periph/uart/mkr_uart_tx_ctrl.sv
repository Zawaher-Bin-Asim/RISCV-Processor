module mkr_uart_tx_ctrl
(
input logic            clk_i ,rst_ni,tx_start_i,load_i,data_transmitted_i,
output logic           tx_enable_o,load_en_o,tx_sel_o
);

logic   [1:0]c_state,n_state;
parameter  S0 = 2'b00, S1 = 2'b01, S2 = 2'b10;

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
        S0  : begin if (load_i) n_state =  S1;
                    else  n_state = S0; end
        S1  : begin if (tx_start_i) n_state = S2;
                    else   n_state = S1;end
        S2  : begin if (data_transmitted_i) n_state = S0;
                    else     n_state =  S2;end           
        default :     n_state = S0;
    endcase           
end

always_comb begin 
    case (c_state)
       S0 : begin
            load_en_o = 1'b0;
            tx_enable_o = 1'b0;
            tx_sel_o = 1'b0;
       end 
       S1  : begin
                load_en_o = 1'b1;
                tx_enable_o = 1'b0;
                tx_sel_o = 1'b0;
                 
       end
       S2  : begin
                load_en_o = 1'b0;
                tx_enable_o = 1'b1;
                tx_sel_o = 1'b1;
                 
       end
        default: begin
                load_en_o = 1'b0;
                tx_enable_o = 1'b0;
                tx_sel_o = 1'b0;
        end
    endcase
    
end


    
endmodule
