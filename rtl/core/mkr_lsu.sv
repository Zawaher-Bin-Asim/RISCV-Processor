module mkr_lsu
    import mkr_pkg::*;
(
input logic         [width-1:0]instruction_i,data_i,dbus_address_i,
output logic        we_o,re_o,uart_sel_o,dmem_sel_o,
output logic        [width-1:0]input_data_o,reg_address_o
);
    
logic   [6:0]opcode;

assign opcode  = instruction_i[6:0];

assign dmem_sel_o = (LOAD  | S_TYPE) && (dbus_address_i[31:28] == 4'h0);
assign uart_sel_o = (LOAD  | S_TYPE) && (dbus_address_i[31:28] == 4'h8);

always_comb begin
    case (opcode)
       LOAD : begin
        we_o = 0;
        re_o = 1;
        reg_address_o = dbus_address_i;
        input_data_o = data_i;
       end 
       S_TYPE : begin
        we_o = 1;
        re_o = 0;
        reg_address_o = dbus_address_i;
        input_data_o = data_i;
       end 
        default:    begin
            we_o = 0;
            re_o = 1;
            reg_address_o = dbus_address_i;
            input_data_o = data_i;
        end
    endcase    
end



endmodule
