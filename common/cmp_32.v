`timescale 1ns / 1ps

module cmp_32 (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [ 2:0] ctrl,
    output reg         c
);
    `include "params.vh"

    // Comparison funct3 codes
    wire signed_comp = (ctrl == CMP_LT) || (ctrl == CMP_GE);
    wire [32:0] a_ext = {signed_comp & a[31], a};
    wire [32:0] b_ext = {signed_comp & b[31], b};
    wire eq = (a == b);
    wire lt_ext = (a_ext < b_ext);

    always @(*) begin
        case (ctrl)
            CMP_EQ:  c = eq;
            CMP_NE:  c = ~eq;
            CMP_LT:  c = lt_ext;
            CMP_LTU: c = lt_ext;
            CMP_GE:  c = ~lt_ext;
            CMP_GEU: c = ~lt_ext;
            default: c = 1'b0;
        endcase
    end
endmodule
