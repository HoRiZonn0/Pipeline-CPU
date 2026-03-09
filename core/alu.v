`timescale 1ns / 1ps

module alu (
    input wire [31:0] A,
    input wire [31:0] B,
    input wire [3:0] alu_control,
    output wire [31:0] result,
    output wire zero,
    output wire overflow
);
    `include "params.vh"

    wire [4:0] shift_amount = B[4:0];
    wire [32:0] unsigned_sub_result = {1'b0, A} - {1'b0, B};

    wire [31:0] result_add = A + B;
    wire [31:0] result_sub = A - B;
    wire [31:0] result_and = A & B;
    wire [31:0] result_or = A | B;
    wire [31:0] result_xor = A ^ B;
    wire [31:0] result_sll = A << shift_amount;
    wire [31:0] result_srl = A >> shift_amount;

    wire add_overflow = A[31] & B[31] & ~result_add[31] |  // neg + neg = pos
    ~A[31] & ~B[31] & result_add[31];  // pos + pos = neg
    wire sub_overflow = ~A[31] & B[31] & result_sub[31] |  // pos - neg = neg
    A[31] & ~B[31] & ~result_sub[31];  // neg - pos = pos

    wire [31:0] result_slt = {31'b0, result_sub[31] ^ sub_overflow};
    wire [31:0] result_sltu = {31'b0, unsigned_sub_result[32]};
    wire [31:0] result_sra = $signed(A) >>> shift_amount;
    wire [31:0] result_pc_plus_4 = A + 32'd4;
    wire [31:0] result_pass_b = B;

    wire alu_add_sel = (alu_control == ALU_ADD);
    wire alu_sub_sel = (alu_control == ALU_SUB);
    wire alu_and_sel = (alu_control == ALU_AND);
    wire alu_or_sel = (alu_control == ALU_OR);
    wire alu_xor_sel = (alu_control == ALU_XOR);
    wire alu_sll_sel = (alu_control == ALU_SLL);
    wire alu_srl_sel = (alu_control == ALU_SRL);
    wire alu_slt_sel = (alu_control == ALU_SLT);
    wire alu_sltu_sel = (alu_control == ALU_SLTU);
    wire alu_sra_sel = (alu_control == ALU_SRA);
    wire alu_pc_plus_4_sel = (alu_control == ALU_PC_PLUS_4);
    wire alu_b_out_sel = (alu_control == ALU_B_OUT);

    assign result = {32{alu_add_sel}} & result_add |
        {32{alu_sub_sel}} & result_sub |
        {32{alu_and_sel}} & result_and |
        {32{alu_or_sel}} & result_or |
        {32{alu_xor_sel}} & result_xor |
        {32{alu_sll_sel}} & result_sll |
        {32{alu_srl_sel}} & result_srl |
        {32{alu_slt_sel}} & result_slt |
        {32{alu_sltu_sel}} & result_sltu |
        {32{alu_sra_sel}} & result_sra |
        {32{alu_pc_plus_4_sel}} & result_pc_plus_4 |
        {32{alu_b_out_sel}} & result_pass_b;

    assign zero = ~|result;

    assign overflow = (alu_control == ALU_ADD && add_overflow) |
        (alu_control == ALU_SUB && sub_overflow);

endmodule
