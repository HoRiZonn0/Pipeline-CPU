`timescale 1ns / 1ps

module mux4t1_32 (
    input  wire [ 1:0] s,
    input  wire [31:0] i0,
    input  wire [31:0] i1,
    input  wire [31:0] i2,
    input  wire [31:0] i3,
    output reg  [31:0] o
);
    always @(*) begin
        case (s)
            2'b00:   o = i0;
            2'b01:   o = i1;
            2'b10:   o = i2;
            2'b11:   o = i3;
            default: o = 32'b0;
        endcase
    end
endmodule
