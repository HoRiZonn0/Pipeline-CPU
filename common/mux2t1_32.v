`timescale 1ns / 1ps

module mux2t1_32 (
    input  wire [31:0] i0,
    input  wire [31:0] i1,
    input  wire        s,
    output wire [31:0] o
);
    assign o = s ? i1 : i0;
endmodule
