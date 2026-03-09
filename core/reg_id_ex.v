`timescale 1ns / 1ps

module reg_id_ex (
    input wire clk,  //ID/EX Latch
    input wire rst,
    input wire enable,  //流水寄存器使能
    input wire flush,  //数据竞争清除并等待：DStall
    input wire [31:0] instruction_id,  //当前译码指令(测试)
    input wire [31:0] pc_id,  //当前译码指令存储器指令
    input wire [4:0] rs1_addr_id,  //当前指令读出寄存器A地址
    input wire [4:0] rs2_addr_id,  //当前指令读出寄存器B地址
    input wire [31:0] rs1_data_id,  //当前指令读出寄存器A数据
    input wire [31:0] rs2_data_id,  //当前指令读出寄存器A数据
    input wire [31:0] imm_id,  //当前指令读出并拓展32位立即数
    input wire [4:0] rd_addr_id,  //当前指令读出目的操作数地址
    input wire alu_src_a_id,  //当前指令译码：ALU A通道控制
    input wire alu_src_b_id,  //当前指令译码：ALU B通道控制
    input wire [3:0] alu_control_id,  //当前指令译码：ALU操作控制
    input wire data_to_reg_id,  //当前指令译码：REG写数据通道选择
    input wire reg_write_id,  //当前指令译码：寄存器写信号
    input wire mem_write_id,  //当前指令译码：存储器读写信号
    input wire [2:0] mem_u_b_h_w_id,
    input wire mio_id,
    output reg [31:0] pc_ex,  //锁存当前译码指令地址
    output reg [31:0] instruction_ex,  //锁存当前译码指令(测试)
    output reg [4:0] rs1_addr_ex,
    output reg [4:0] rs2_addr_ex,
    output reg [31:0] rs1_data_ex,  //锁存当前译码指令读出寄存器A数据
    output reg [31:0] rs2_data_ex,  //锁存当前译码指令读出寄存器B数据
    output reg [31:0] imm_ex,  //锁存当前译码指令32位立即数
    output reg [4:0] rd_addr_ex,  //锁存当前译码指令写目的寄存器地址
    output reg alu_src_a_ex,  //锁存当前译码指令ALU A通道控制
    output reg alu_src_b_ex,  //锁存当前译码指令ALU B通道控制(保留)
    output reg [3:0] alu_control_ex,  //锁存当前译码指令ALU操作功能控制
    output reg data_to_reg_ex,  //锁存当前译码指令REG写数据通道选择
    output reg reg_write_ex,  //锁存当前译码指令寄存器写信号
    output reg mem_write_ex,  //锁存当前译码指令存储器读写信号
    output reg [2:0] mem_u_b_h_w_ex,
    output reg mio_ex
);
    `include "params.vh"

    always @(posedge clk or posedge rst) begin  //ID/EX Latch
        if (rst) begin
            instruction_ex <= NOP_INSTRUCTION;
            pc_ex <= 32'd0;
            rs1_addr_ex <= 5'b0;
            rs2_addr_ex <= 5'b0;
            rs1_data_ex <= 32'd0;
            rs2_data_ex <= 32'd0;
            imm_ex <= 32'd0;
            rd_addr_ex <= 5'b0;
            alu_src_a_ex <= 1'b0;
            alu_src_b_ex <= 1'b0;
            alu_control_ex <= ALU_ADD;
            data_to_reg_ex <= 1'b0;
            reg_write_ex <= 1'b0;
            mem_write_ex <= 1'b0;
            mem_u_b_h_w_ex <= 3'b0;
            mio_ex <= 1'b0;
        end else if (enable) begin
            if (flush) begin  //数据冲突时冲刷流水线禁止改变CPU状态
                instruction_ex <= NOP_INSTRUCTION;  //nop,废弃当前取脂 : 插入32'h00000013
                pc_ex <= pc_id;  //传递PC(测试)
                rs1_addr_ex <= 5'b0;
                rs2_addr_ex <= 5'b0;
                rs1_data_ex <= 32'd0;
                rs2_data_ex <= 32'd0;
                imm_ex <= 32'd0;
                rd_addr_ex <= 5'b0;  //cancel Instruction write address
                alu_src_a_ex <= 1'b0;
                alu_src_b_ex <= 1'b0;
                alu_control_ex <= ALU_ADD;
                data_to_reg_ex <= 1'b0;
                reg_write_ex <= 1'b0;  //寄存器写信号：禁止寄存器写入?
                mem_write_ex <= 1'b0;  //cancel write memory
                mem_u_b_h_w_ex <= 3'b0;
                mio_ex <= 1'b0;
            end else begin  //无数据冲突正常传输到EX级?
                pc_ex <= pc_id;  //传递当前指令地址
                instruction_ex <= instruction_id;  //传递当前指令地址(测试)
                rs1_addr_ex <= rs1_addr_id;
                rs2_addr_ex <= rs2_addr_id;
                rs1_data_ex <= rs1_data_id;  //传递寄存器A读出数据
                rs2_data_ex <= rs2_data_id;  //传递寄存器B读出数据
                imm_ex <= imm_id;  //传递扩展后立即数
                rd_addr_ex <= rd_addr_id;  //传递写目的寄存器地址
                alu_src_a_ex <= alu_src_a_id;  //传递ALU A通道控制信号
                alu_src_b_ex <= alu_src_b_id;  //传递ALU B通道控制信号
                alu_control_ex <= alu_control_id;  //传递ALU操作功能控制信号
                data_to_reg_ex <= data_to_reg_id;  //传递REG写数据通道选择
                reg_write_ex <= reg_write_id;  //传递寄存器写信号
                mem_write_ex <= mem_write_id;  //传递存储器读写信号
                mem_u_b_h_w_ex <= mem_u_b_h_w_id;
                mio_ex <= mio_id;
            end
        end
    end

endmodule
