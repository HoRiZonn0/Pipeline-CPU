`timescale 1ns / 1ps

module cmp_32 (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [ 2:0] ctrl,
    output reg         c
);
    `include "params.vh"

    wire eq = (a == b);
    wire lt_signed = ($signed(a) < $signed(b));
    wire lt_unsigned = (a < b);

    always @(*) begin
        case (ctrl)
            CMP_EQ:  c = eq;
            CMP_NE:  c = ~eq;
            CMP_LT:  c = lt_signed;
            CMP_LTU: c = lt_unsigned;
            CMP_GE:  c = ~lt_signed;
            CMP_GEU: c = ~lt_unsigned;
            default: c = 1'b0;
        endcase
    end
endmodule
