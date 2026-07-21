`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05.06.2026 10:30:57
// Design Name: 
// Module Name: uart_full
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


module baurdrate_generator(input clk,rst,output rx_en,tx_en);
  
  reg [12:0] tx_count;
  reg [9:0] rx_count;
  
  always@(posedge clk) begin
    if (rst) tx_count <= 0;
    else if (tx_count== 10'd520) 
    tx_count <= 0;
    else 
    tx_count <= tx_count + 1;
  end
  
  always@(posedge clk) begin
    if(rst) rx_count <= 0;
    else if (rx_count== 6'd32) rx_count <= 0;
    else rx_count <= rx_count + 1;
  end
  
  assign tx_en = (tx_count == 0) ? 1'b1 : 1'b0;
  assign rx_en = (rx_count == 0) ? 1'b1 : 1'b0;
  
endmodule


//--------%Transmitter module%---------
module uart_transmitter(
    input clk, rst, tx_start, en_brg,
    input [7:0] data_in,
    output reg tx_active,
    output reg tx_serial, 
    output reg tx_done
);

    parameter IDLE=3'b000, START=3'b001, DATA=3'b010, PARITY=3'b011, STOP=3'b100;
    
    reg [2:0] state, next_state; 
    reg [7:0] data_reg;
    reg [2:0] bit_index;
    reg       parity_bit; 

  
    always @(posedge clk) begin
        if (rst) state <= IDLE;
        else     state <= next_state;
    end

    always @(*) begin
        next_state = state;
        case(state)
            IDLE:   if (tx_start) next_state = START;
            START:  if (en_brg)   next_state = DATA;
            DATA:   if (en_brg && bit_index == 3'b111) next_state = PARITY; 
            PARITY: if (en_brg)   next_state = STOP;   
            STOP:   if (en_brg)   next_state = IDLE;
            default:              next_state = IDLE;
        endcase
    end

    always @(posedge clk) begin 
        if (rst) begin
            tx_serial  <= 1'b1;
            tx_active  <= 1'b0;
            tx_done    <= 1'b0;
            bit_index  <= 0;
            parity_bit <= 0;
        end else begin
            case(state)
                IDLE: begin
                    tx_done   <= 1'b0;
                    tx_active <= 1'b0;
                    tx_serial <= 1'b1;
                    if (tx_start) begin
                        data_reg   <= data_in;
                        parity_bit <= ^data_in; 
                    end
                end

                START: begin
                    if (en_brg) begin
                        tx_active <= 1'b1;
                        tx_serial <= 1'b0;
                    end
                end

                DATA: begin
                    if (en_brg) begin
                        tx_serial <= data_reg[bit_index];
                        if (bit_index == 3'b111) 
                        bit_index <= 0;
                        else                     
                        bit_index <= bit_index + 1;
                    end
                end

                PARITY: begin
                    if (en_brg) begin
                        tx_serial <= parity_bit; 
                    end
                end

                STOP: begin
                    if (en_brg) begin
                        tx_serial <= 1'b1; 
                        tx_done   <= 1'b1;
                    end
                end
            endcase
        end
    end
endmodule


//---------%Reciever module%-------------
module uart_receiver(
    input        clk, rst, en_brg, rx_serial,
    output reg   ready,
    output reg   rx_done,
    output reg   parity_error,  
    output reg [7:0] rx_data
);

    parameter IDLE = 3'b000, START = 3'b001, DATA = 3'b010, 
              PARITY = 3'b011, STOP = 3'b100;

    reg [2:0] state, next_state;
    reg [3:0] sample_count;
    reg [2:0] bit_index;
    reg [7:0] rx_data_reg;
    reg       received_parity_bit;

    always @(posedge clk) begin
        if (rst) 
            state <= IDLE;
        else if (en_brg) 
            state <= next_state;
    end

    always @(*) begin
        next_state = state;
        case(state)
            IDLE:   if (rx_serial == 1'b0) next_state = START;
            START:  if (sample_count == 7)  next_state = DATA;
            DATA:   if (sample_count == 15 && bit_index == 7) next_state = PARITY;
            PARITY: if (sample_count == 15) next_state = STOP;
            STOP:   if (sample_count == 15) next_state = IDLE;
            default: next_state = IDLE;
        endcase
    end

    always @(posedge clk) begin
        if (rst) 
        begin
            sample_count <= 0;
            bit_index    <= 0;
            rx_data      <= 8'b0;
            rx_done      <= 0;
            ready        <= 1;
            parity_error <= 0;
        end 
        else if (en_brg) 
        begin
            case(state)
                IDLE: begin
                    sample_count <= 0;
                    bit_index    <= 0;
                    rx_done      <= 0;
                    ready        <= 1;
                end

                START: begin
                    ready <= 0;
                    parity_error <= 0; 
                    if (sample_count == 7) sample_count <= 0;
                    else                   sample_count <= sample_count + 1;
                end

                DATA: begin
                    if (sample_count == 15) 
                    begin
                        sample_count <= 0;
                        rx_data_reg[bit_index] <= rx_serial;
                        if (bit_index == 7) 
                        bit_index <= 0;
                        else                
                        bit_index <= bit_index + 1;
                    end 
                    else 
                    begin
                        sample_count <= sample_count + 1;
                    end
                end

                PARITY: begin
                    if (sample_count == 15) begin
                        sample_count <= 0;
                        received_parity_bit <= rx_serial;
                    end else begin
                        sample_count <= sample_count + 1;
                    end
                end

                STOP: begin
                    if (sample_count == 15) begin
                        sample_count <= 0;
                        if (received_parity_bit != (^rx_data_reg)) begin
                            parity_error <= 1'b1;
                        end else begin
                            parity_error <= 1'b0;
                        end

                        rx_data <= rx_data_reg;
                        rx_done <= 1;
                        ready   <= 1;
                    end else begin
                        sample_count <= sample_count + 1;
                    end
                end
            endcase
        end
    end
endmodule

module uart_top(
    input        clk,      
    input        rst,      
    input        tx_start,
    input        uart_rx, 
    input  [7:0] data_in,  
    output [7:0] data_out, 
    output       uart_tx,
    output       tx_active,
    output       tx_done,
    output       rx_ready,
    output       parity_error
);

   
    wire tx_en;
    wire rx_en;

    baurdrate_generator brg_inst (
        .clk(clk),
        .rst(rst),
        .tx_en(tx_en),
        .rx_en(rx_en)
    );

    uart_transmitter tx_inst (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .en_brg(tx_en),
        .data_in(data_in),
        .tx_active(tx_active),
        .tx_serial(uart_tx), 
        .tx_done(tx_done)
    );

    uart_receiver rx_inst (
        .clk(clk),
        .rst(rst),
        .en_brg(rx_en),
        .rx_serial(uart_rx), 
        .ready(),                 
        .rx_done(rx_ready),
        .parity_error(parity_error),
        .rx_data(data_out)
    );
endmodule
