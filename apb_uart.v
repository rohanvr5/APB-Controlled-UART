`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.06.2026 10:05:01
// Design Name: 
// Module Name: apb_uart_controller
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


module apb_uart_controller(

    input         PCLK,
    input         PRESETn,

    input         PSEL,
    input         PENABLE,
    input         PWRITE,

    input  [7:0]  PADDR,
    input  [31:0] PWDATA,

    output reg [31:0] PRDATA,
    output            PREADY,
    output            PSLVERR,

    output            uart_tx,
    input             uart_rx
);

reg [7:0] tx_data_reg;
reg       tx_start_reg;

wire [7:0] rx_data;
wire       tx_done;
wire       rx_ready;
wire       parity_error;

uart_top uart_inst(

    .clk(PCLK),
    .rst(~PRESETn),

    .tx_start(tx_start_reg),

    .uart_rx(uart_rx),

    .data_in(tx_data_reg),

    .data_out(rx_data),

    .uart_tx(uart_tx),

    .tx_done(tx_done),

    .rx_ready(rx_ready),
    .parity_error(parity_error)

);

always @(posedge PCLK)
begin

    if(!PRESETn)
    begin
        tx_data_reg  <= 8'd0;
        tx_start_reg <= 1'b0;
    end
    else
    begin

        tx_start_reg <= 1'b0;

        if(PSEL && PENABLE && PWRITE)
        begin

            case(PADDR)

                8'h00:
                begin
                    tx_data_reg  <= PWDATA[7:0];
                    tx_start_reg <= 1'b1;
                end

                default:
                begin
                    tx_data_reg  <= tx_data_reg;
                end

            endcase

        end
    end
end

always @(*)
begin

    case(PADDR)

        // RX DATA Register
        8'h04:
            PRDATA = {24'd0, rx_data};

        // STATUS Register
        8'h08:
            PRDATA =
            {
                29'd0,
                parity_error,
                rx_ready,
                tx_done
            };

        default:
            PRDATA = 32'd0;

    endcase

end

assign PREADY  = 1'b1;
assign PSLVERR = 1'b0;

endmodule