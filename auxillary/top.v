`timescale 1ns / 1ps

module top (
    input wire clk_100mhz,
    input wire [15:0] sw,
    input wire rst_n,
    input wire btn_c,
    input wire btn_r,
    input wire uart_rxd,
    output wire ca,
    output wire cb,
    output wire cc,
    output wire cd,
    output wire ce,
    output wire cf,
    output wire cg,
    output wire dp,
    output wire [7:0] an,
    output wire [15:0] led,
    output wire [3:0] vga_b,
    output wire [3:0] vga_g,
    output wire [3:0] vga_r,
    output wire hs,
    output wire vs,
    output wire uart_txd
);

    // clock generator
    wire clk_cpu;
    wire clk_disp;
    wire locked;
    wire clk_100mhz_buf;
    wire led_clk;

    wire [7:0] seg_ca;
    assign {dp, cg, cf, ce, cd, cc, cb, ca} = seg_ca;

    my_clk_gen ClkGen (
        .clkin1(clk_100mhz),
        .clk_out1(clk_100mhz_buf),  //100MHz
        .clk_out2(),  //50MHz
        .clk_out3(clk_disp),  //25MHz
        .clk_out4(clk_cpu),  //10MHz
        .clk_out5(led_clk)
    );

    wire [1:0] btn;  //{btn_c, btn_r}
    wire btn_step_manual;
    wire btn_interrupt;

    btn_scan #(
        .CLK_FREQ(25)
    ) BtnScan (
        .clk(clk_disp),
        .rst(1'b0),
        .btn_c(btn_c),
        .btn_r(btn_r),
        .result(btn)
    );

    assign btn_step_manual = btn[0];
    assign btn_interrupt   = btn[1];

    // reset
    reg rst_all;
    reg [15:0] rst_count = 16'hFFFF;

    wire uart_ctrl_accept = sw[15];
    wire uart_debug_en;
    wire uart_debug_by_uart;
    wire [4:0] uart_debug_addr_sw;
    wire uart_interrupter;
    wire uart_step_pulse;
    wire uart_reset_pulse;

    always @(posedge clk_cpu) begin
        rst_all   <= (rst_count != 0);
        rst_count <= {rst_count[14:0], (!rst_n) | uart_reset_pulse};
    end

    wire [31:0] disp_data;
    wire [15:0] led_array;
    wire debug_en_ctrl = uart_ctrl_accept ? uart_debug_en : sw[0];
    wire debug_by_uart_ctrl = uart_ctrl_accept ? uart_debug_by_uart : sw[8];
    wire [4:0] debug_addr_sw_ctrl = uart_ctrl_accept ? uart_debug_addr_sw : sw[5:1];
    wire interrupter_ctrl = uart_ctrl_accept ? uart_interrupter : sw[12];
    wire btn_step = uart_ctrl_accept ? uart_step_pulse : btn_step_manual;

    assign led_array = {btn_interrupt, btn_step, sw[13:0]};
    assign led = led_array;

    wire [6:0] debug_addr;
    wire [31:0] debug_data;
    wire [31:0] wb_pc;
    wire [31:0] wb_inst;
    wire [31:0] mem_addr;
    wire [31:0] mem_data;

    // DEBUG & UART
    // 0 - debug_en
    // 1~5 - debug_addr
    // 8 - debug_uart
    // 12 - interrupter
    // 15 - accept UART control commands
    wire debug_uart_en = debug_en_ctrl & debug_by_uart_ctrl;

    wire uart_valid_debug;
    wire [7:0] uart_char_debug;
    wire uart_valid_core;
    wire [7:0] uart_char_core;

    wire uart_send;
    wire uart_ready;
    wire [7:0] uart_data;

    wire [7:0] sim_uart_char = debug_uart_en ? uart_char_debug : uart_char_core;
    wire sim_uart_char_valid = debug_uart_en ? uart_valid_debug : uart_valid_core;

    wire [4:0] uart_debug_reg;

    wire uart_busy;

    assign debug_addr = debug_by_uart_ctrl ? {2'b00, uart_debug_reg} : {2'b00, debug_addr_sw_ctrl};

    uart_host_ctrl UartHostCtrl (
        .clk(clk_cpu),
        .rst(rst_all),
        .accept_uart(uart_ctrl_accept),
        .uart_rxd(uart_rxd),
        .debug_en(uart_debug_en),
        .debug_by_uart(uart_debug_by_uart),
        .debug_addr(uart_debug_addr_sw),
        .interrupter(uart_interrupter),
        .step_pulse(uart_step_pulse),
        .reset_pulse(uart_reset_pulse)
    );

    rv32_core Core (
        .debug_en(debug_en_ctrl),
        .debug_step(btn_step),
        .debug_addr(debug_addr),
        .debug_data(debug_data),
        .clk(clk_cpu),
        .rst(rst_all),
        .interrupter(interrupter_ctrl),
        .pc(wb_pc),
        .inst(wb_inst),
        .mem_addr(mem_addr),
        .mem_data(mem_data),
        .sim_uart_char_out(uart_char_core),
        .sim_uart_char_valid(uart_valid_core)
    );

    assign seg_ca[7] = 1'b1;
    assign an = 8'hff;
    assign {vga_b, vga_g, vga_r} = 12'b0;
    assign {hs, vs} = 2'b0;
    assign locked = 1'b0;
    assign disp_data = 32'b0;

    UART_TX_CTRL UartTxCtrl (
        .SEND(uart_send),
        .DATA(uart_data),
        .CLK(clk_100mhz),
        .READY(uart_ready),
        .UART_TX(uart_txd)
    );

    uart_buffer UartBuff (
        .clk(clk_cpu),
        .rst(rst_all),
        .ready(uart_ready),
        .sim_uart_char_valid(sim_uart_char_valid),
        .sim_uart_char(sim_uart_char),
        .send(uart_send),
        .busy(uart_busy),
        .datao(uart_data)
    );

    debug_ctrl DebugCtrl (
        .clk(clk_cpu),
        .rst(rst_all),
        .debug_clk(btn_step),
        .en(debug_uart_en),
        .debug_data(debug_data),
        .wb_pc(wb_pc),
        .wb_inst(wb_inst),
        .mem_addr(mem_addr),
        .mem_data(mem_data),
        .uart_busy(uart_busy),
        .debug_addr(uart_debug_reg),
        .sim_uart_char(uart_char_debug),
        .sim_uart_char_valid(uart_valid_debug)
    );
endmodule
