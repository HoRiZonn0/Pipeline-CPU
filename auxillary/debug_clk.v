`timescale 1ns / 1ps

module debug_clk (
    input  wire clk,
    input  wire debug_en,
    input  wire debug_step,
    output wire debug_clk_out
);
    assign debug_clk_out = debug_en ? debug_step : clk;
endmodule
