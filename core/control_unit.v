`timescale 1ns / 1ps


module control_unit (
    input wire [31:0] inst,
    input wire cmp_res,
    output wire branch,
    output wire branch_op,
    output wire alu_src_a,
    output wire alu_src_b,
    output wire data_to_reg,
    output wire reg_write,
    output wire mem_w,
    output wire mio,
    output wire rs1_use,
    output wire rs2_use,
    output wire [1:0] hazard_optype,
    output wire [2:0] imm_sel,
    output wire [2:0] cmp_ctrl,
    output wire [3:0] alu_control,
    output wire jalr
);
    `include "params.vh"

    wire [6:0] funct7 = inst[31:25];
    wire [2:0] funct3 = inst[14:12];
    wire [6:0] opcode = inst[6:0];

    wire rop = (opcode == OPCODE_OP);
    wire iop = (opcode == OPCODE_OP_IMM);
    wire bop = (opcode == OPCODE_BRANCH);
    wire lop = (opcode == OPCODE_LOAD);
    wire sop = (opcode == OPCODE_STORE);

    wire funct7_base = (funct7 == FUNCT7_BASE);
    wire funct7_sub_sra = (funct7 == FUNCT7_SUB_SRA);

    wire funct3_eq = (funct3 == FUNCT3_EQ);
    wire funct3_sll = (funct3 == FUNCT3_SLL);
    wire funct3_lt = (funct3 == FUNCT3_LT);
    wire funct3_ltu = (funct3 == FUNCT3_LTU);
    wire funct3_xor = (funct3 == FUNCT3_XOR);
    wire funct3_ge = (funct3 == FUNCT3_GE);
    wire funct3_or = (funct3 == FUNCT3_OR);
    wire funct3_and = (funct3 == FUNCT3_AND);

    wire add = rop & funct3_eq & funct7_base;
    wire sub = rop & funct3_eq & funct7_sub_sra;
    wire sll = rop & funct3_sll & funct7_base;
    wire slt = rop & funct3_lt & funct7_base;
    wire sltu = rop & funct3_ltu & funct7_base;
    wire xor_op = rop & funct3_xor & funct7_base;
    wire srl = rop & funct3_ge & funct7_base;
    wire sra = rop & funct3_ge & funct7_sub_sra;
    wire or_op = rop & funct3_or & funct7_base;
    wire and_op = rop & funct3_and & funct7_base;

    wire addi = iop & funct3_eq;
    wire slti = iop & funct3_lt;
    wire sltiu = iop & funct3_ltu;
    wire xori = iop & funct3_xor;
    wire ori = iop & funct3_or;
    wire andi = iop & funct3_and;
    wire slli = iop & funct3_sll & funct7_base;
    wire srli = iop & funct3_ge & funct7_base;
    wire srai = iop & funct3_ge & funct7_sub_sra;

    wire beq  = bop & (funct3 == 3'b000);
    wire bne  = bop & (funct3 == 3'b001);
    wire blt  = bop & (funct3 == 3'b100);
    wire bge  = bop & (funct3 == 3'b101);
    wire bltu = bop & (funct3 == 3'b110);
    wire bgeu = bop & (funct3 == 3'b111);

    wire lb  = lop & (funct3 == FUNCT3_LB);
    wire lh  = lop & (funct3 == FUNCT3_LH);
    wire lw  = lop & (funct3 == FUNCT3_LW);
    wire lbu = lop & (funct3 == FUNCT3_LBU);
    wire lhu = lop & (funct3 == FUNCT3_LHU);

    wire sb = sop & (funct3 == FUNCT3_SB);
    wire sh = sop & (funct3 == FUNCT3_SH);
    wire sw = sop & (funct3 == FUNCT3_SW);

    wire lui   = (opcode == OPCODE_LUI);
    wire auipc = (opcode == OPCODE_AUIPC);

    wire jal  = (opcode == OPCODE_JAL);
    assign jalr = (opcode == OPCODE_JALR);

    wire r_valid = and_op | or_op | add | xor_op | sll | srl | sra | sub | slt | sltu;
    wire i_valid = andi | ori | addi | xori | slli | srli | srai | slti | sltiu;
    wire b_valid = beq | bne | blt | bge | bltu | bgeu;
    wire l_valid = lw | lh | lb | lhu | lbu;
    wire s_valid = sw | sh | sb;

    assign branch_op = b_valid;
    assign branch = b_valid & cmp_res;

    assign imm_sel = {3{i_valid | jalr | l_valid}} & IMM_TYPE_I |
        {3{b_valid}} & IMM_TYPE_B |
        {3{jal}} & IMM_TYPE_J |
        {3{s_valid}} & IMM_TYPE_S |
        {3{lui | auipc}} & IMM_TYPE_U;


    assign cmp_ctrl = {3{beq}}  & CMP_EQ  |
        {3{bne}}  & CMP_NE  |
        {3{blt}}  & CMP_LT  |
        {3{bge}}  & CMP_GE  |
        {3{bltu}} & CMP_LTU |
        {3{bgeu}} & CMP_GEU;

    assign alu_src_a = auipc | jal | jalr;

    assign alu_src_b = i_valid | l_valid | s_valid | lui | auipc | jal | jalr;

    assign alu_control = {4{add | addi | l_valid | s_valid | auipc}} & ALU_ADD |
        {4{sub}} & ALU_SUB |
        {4{and_op | andi}} & ALU_AND |
        {4{or_op | ori}} & ALU_OR |
        {4{xor_op | xori}} & ALU_XOR |
        {4{sll | slli}} & ALU_SLL |
        {4{srl | srli}} & ALU_SRL |
        {4{slt | slti}} & ALU_SLT |
        {4{sltu | sltiu}} & ALU_SLTU |
        {4{sra | srai}} & ALU_SRA |
        {4{jal | jalr}} & ALU_PC_PLUS_4 |
        {4{lui}} & ALU_B_OUT;

    assign data_to_reg = l_valid;
    assign reg_write = r_valid | i_valid | jal | jalr | l_valid | lui | auipc;
    assign mem_w = s_valid;
    assign mio = l_valid | s_valid;
    assign rs1_use = r_valid | i_valid | b_valid | l_valid | s_valid | jalr;
    assign rs2_use = r_valid | b_valid | s_valid;
    assign hazard_optype = {2{l_valid}} & HAZARD_LOAD |
        {2{s_valid}} & HAZARD_STORE |
        {2{r_valid | i_valid | jal | jalr | lui | auipc}} & HAZARD_ALU;
endmodule
