`timescale 1ns / 1ps

module uart_host_ctrl (
    input wire clk,
    input wire rst,
    input wire accept_uart,
    input wire uart_rxd,
    output reg debug_en,
    output reg debug_by_uart,
    output reg [4:0] debug_addr,
    output reg interrupter,
    output reg step_pulse,
    output reg reset_pulse
);
    // ASCII command protocol, whitespace ignored:
    //   D0 / D1 : debug enable
    //   U0 / U1 : route debug dump to UART
    //   Axx     : set debug_addr with two hex digits (00-1F)
    //   I0 / I1 : set interrupter
    //   S       : single-step pulse
    //   R       : soft reset pulse
    localparam integer CLK_FREQ_HZ = 10000000;
    localparam integer BAUD_RATE = 9600;
    localparam integer BIT_CLKS = (CLK_FREQ_HZ + BAUD_RATE / 2) / BAUD_RATE;
    localparam integer HALF_BIT_CLKS = BIT_CLKS / 2;
    localparam [31:0] BIT_CLKS_M1 = BIT_CLKS - 1;
    localparam [31:0] HALF_BIT_CLKS_M1 = HALF_BIT_CLKS - 1;

    localparam [1:0] RX_IDLE = 2'b00;
    localparam [1:0] RX_START = 2'b01;
    localparam [1:0] RX_DATA = 2'b10;
    localparam [1:0] RX_STOP = 2'b11;

    localparam [1:0] CMD_IDLE = 2'b00;
    localparam [1:0] CMD_BOOL = 2'b01;
    localparam [1:0] CMD_ADDR_HI = 2'b10;
    localparam [1:0] CMD_ADDR_LO = 2'b11;

    reg uart_rxd_ff0;
    reg uart_rxd_ff1;

    reg [1:0] rx_state;
    reg [13:0] rx_timer;
    reg [2:0] rx_bit_idx;
    reg [7:0] rx_shift;
    reg [7:0] rx_byte;
    reg rx_byte_valid;

    reg [1:0] cmd_state;
    reg [7:0] cmd_opcode;
    reg [3:0] addr_hi_nibble;

    wire [7:0] rx_byte_upper = to_upper(rx_byte);

    always @(posedge clk) begin
        if (rst || !accept_uart) begin
            uart_rxd_ff0 <= 1'b1;
            uart_rxd_ff1 <= 1'b1;
            rx_state <= RX_IDLE;
            rx_timer <= 14'd0;
            rx_bit_idx <= 3'd0;
            rx_shift <= 8'd0;
            rx_byte <= 8'd0;
            rx_byte_valid <= 1'b0;
        end else begin
            uart_rxd_ff0  <= uart_rxd;
            uart_rxd_ff1  <= uart_rxd_ff0;
            rx_byte_valid <= 1'b0;

            case (rx_state)
                RX_IDLE: begin
                    if (!uart_rxd_ff1) begin
                        rx_state <= RX_START;
                        rx_timer <= HALF_BIT_CLKS_M1[13:0];
                    end
                end
                RX_START: begin
                    if (rx_timer == 0) begin
                        if (!uart_rxd_ff1) begin
                            rx_state   <= RX_DATA;
                            rx_timer   <= BIT_CLKS_M1[13:0];
                            rx_bit_idx <= 3'd0;
                        end else begin
                            rx_state <= RX_IDLE;
                        end
                    end else begin
                        rx_timer <= rx_timer - 1'b1;
                    end
                end
                RX_DATA: begin
                    if (rx_timer == 0) begin
                        rx_shift[rx_bit_idx] <= uart_rxd_ff1;
                        rx_timer <= BIT_CLKS_M1[13:0];
                        if (rx_bit_idx == 3'd7) begin
                            rx_state <= RX_STOP;
                        end else begin
                            rx_bit_idx <= rx_bit_idx + 1'b1;
                        end
                    end else begin
                        rx_timer <= rx_timer - 1'b1;
                    end
                end
                default: begin
                    if (rx_timer == 0) begin
                        rx_state <= RX_IDLE;
                        if (uart_rxd_ff1) begin
                            rx_byte <= rx_shift;
                            rx_byte_valid <= 1'b1;
                        end
                    end else begin
                        rx_timer <= rx_timer - 1'b1;
                    end
                end
            endcase
        end
    end

    always @(posedge clk) begin
        step_pulse  <= 1'b0;
        reset_pulse <= 1'b0;

        if (rst || !accept_uart) begin
            debug_en <= 1'b1;
            debug_by_uart <= 1'b1;
            debug_addr <= 5'd0;
            interrupter <= 1'b0;
            cmd_state <= CMD_IDLE;
            cmd_opcode <= 8'd0;
            addr_hi_nibble <= 4'd0;
        end else if (rx_byte_valid) begin
            if (!is_space(rx_byte_upper)) begin
                case (cmd_state)
                    CMD_IDLE: begin
                        case (rx_byte_upper)
                            "D", "U", "I": begin
                                cmd_opcode <= rx_byte_upper;
                                cmd_state  <= CMD_BOOL;
                            end
                            "A": begin
                                cmd_state <= CMD_ADDR_HI;
                            end
                            "S": begin
                                step_pulse <= 1'b1;
                            end
                            "R": begin
                                reset_pulse <= 1'b1;
                                debug_en <= 1'b1;
                                debug_by_uart <= 1'b1;
                                debug_addr <= 5'd0;
                                interrupter <= 1'b0;
                            end
                            default: begin
                                cmd_state <= CMD_IDLE;
                            end
                        endcase
                    end
                    CMD_BOOL: begin
                        if (rx_byte_upper == "0" || rx_byte_upper == "1") begin
                            case (cmd_opcode)
                                "D": debug_en <= rx_byte_upper == "1";
                                "U": debug_by_uart <= rx_byte_upper == "1";
                                default: interrupter <= rx_byte_upper == "1";
                            endcase
                        end
                        cmd_state <= CMD_IDLE;
                    end
                    CMD_ADDR_HI: begin
                        if (is_hex(rx_byte_upper)) begin
                            addr_hi_nibble <= hex_value(rx_byte_upper);
                            cmd_state <= CMD_ADDR_LO;
                        end else begin
                            cmd_state <= CMD_IDLE;
                        end
                    end
                    default: begin
                        if (is_hex(rx_byte_upper) && (addr_hi_nibble[3:1] == 3'b000)) begin
                            debug_addr <= {addr_hi_nibble[0], hex_value(rx_byte_upper)};
                        end
                        cmd_state <= CMD_IDLE;
                    end
                endcase
            end
        end
    end

    function [7:0] to_upper;
        input [7:0] ch;
        begin
            if (ch >= "a" && ch <= "z") begin
                to_upper = ch - 8'd32;
            end else begin
                to_upper = ch;
            end
        end
    endfunction

    function is_space;
        input [7:0] ch;
        begin
            is_space = (ch == 8'h20) || (ch == 8'h09) || (ch == 8'h0a) || (ch == 8'h0d);
        end
    endfunction

    function is_hex;
        input [7:0] ch;
        begin
            is_hex = ((ch >= "0") && (ch <= "9")) || ((ch >= "A") && (ch <= "F"));
        end
    endfunction

    function [3:0] hex_value;
        input [7:0] ch;
        begin
            if (ch >= "0" && ch <= "9") begin
                hex_value = ch[3:0];
            end else begin
                hex_value = ch[3:0] + 4'd9;
            end
        end
    endfunction
endmodule
