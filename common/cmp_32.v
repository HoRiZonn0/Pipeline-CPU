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
            CMP_EQ:  c = ; // to fill sth. in
            CMP_NE:  c = ; // to fill sth. in
            CMP_LT:  c = ; // to fill sth. in
            CMP_LTU: c = ; // to fill sth. in
            CMP_GE:  c = ; // to fill sth. in
            CMP_GEU: c = ; // to fill sth. in
            default: c = 1'b0;
        endcase
    end
endmodule
