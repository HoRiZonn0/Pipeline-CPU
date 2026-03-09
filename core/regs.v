`timescale 1ns / 1ps

module regs (
    input wire clk,
    input wire rst,
    input wire [4:0] read_addr_a,
    input wire [4:0] read_addr_b,
    input wire [4:0] write_addr,
    input wire [31:0] write_data,
    input wire write_enable,
    output wire [31:0] read_data_a,
    output wire [31:0] read_data_b,
    input wire [4:0] debug_addr,  // debug address
    output wire [31:0] debug_data  // debug data
);
    `include "params.vh"

    reg  [31:0] register_file[1:31];  // x1 - x31
    wire [31:0] register_next[1:31];  // The value of x1 - x31 in the next cycle

    genvar j;
    generate
        for (j = 1; j <= 31; j = j + 1) begin : gen_RegisterNext
            assign register_next[j] = ((~|(write_addr ^ j[4:0])) & write_enable) ?
                write_data : register_file[j];
        end
    endgenerate

    assign read_data_a = (read_addr_a == 0) ? 32'd0 : register_next[read_addr_a];  // read
    assign read_data_b = (read_addr_b == 0) ? 32'd0 : register_next[read_addr_b];  // read

    integer i;
    always @(negedge clk or posedge rst) begin
        if (rst) begin  // reset
            for (i = 1; i < 32; i = i + 1) begin
                register_file[i] <= 32'd0;  //i;
            end
        end else begin
            for (i = 1; i <= 31; i = i + 1) begin
                register_file[i] <= register_next[i];
            end
        end
    end

    assign debug_data = (debug_addr == 0) ? 32'd0 : register_file[debug_addr];
endmodule
