`timescale 1ns / 1ps

module imm_gen (
    input  wire [ 2:0] imm_sel,
    input  wire [31:0] inst_field,
    output reg  [31:0] imm_out
);
    `include "params.vh"

    always @(*) begin
        case (imm_sel)
            IMM_TYPE_I: imm_out = {{20{inst_field[31]}}, inst_field[31:20]};
            IMM_TYPE_B:
            imm_out = {
                {20{inst_field[31]}}, inst_field[7], inst_field[30:25], inst_field[11:8], 1'b0
            };
            IMM_TYPE_J:
            imm_out = {
                {12{inst_field[31]}}, inst_field[19:12], inst_field[20], inst_field[30:21], 1'b0
            };
            IMM_TYPE_S: imm_out = {{20{inst_field[31]}}, inst_field[31:25], inst_field[11:7]};
            IMM_TYPE_U: imm_out = {inst_field[31:12], 12'b0};
            default: imm_out = 32'd0;
        endcase
    end
endmodule
