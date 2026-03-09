`timescale 1ns / 1ps

module reg_32 #(
    parameter [31:0] RESET_VALUE = 32'b0
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        en,
    input  wire [31:0] d,
    output reg  [31:0] q
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= RESET_VALUE;
        end else if (en) begin
            q <= d;
        end
    end
endmodule
