`timescale 1ns / 1ps

module reg_mem_wb (
    input wire clk,  //MEM/WB Latch
    input wire rst,
    input wire enable,  //流水寄存器使能
    input wire [31:0] instruction_mem,  //当前执行指令(测试)
    input wire [31:0] pc_mem,  //当前执行指令存储器指针
    input wire [31:0] alu_out_mem,  //当前ALU执行输出：有效地址或ALU操作
    input wire [31:0] data_in_mem,  //MIOl输入CPU数据
    input wire [4:0] rd_addr_mem,  //传递当前指令写目的寄存器地址
    input wire data_to_reg_mem,  //传递当前指令REG写数据通道选择
    input wire reg_write_mem,  //传递当前指令寄存器写信号
    output reg [31:0] pc_wb,  //锁存传递当前指令地址
    output reg [31:0] instruction_wb,  //锁存传递当前指令(测试)
    output reg [31:0] alu_out_wb,  //锁存ALU操作结果：有效地址或ALU操作
    output reg [31:0] data_in_wb,  //锁存MIO送CPU输入数据
    output reg [4:0] rd_addr_wb,  //锁存传递当前指令写目的寄存器地址
    output reg data_to_reg_wb,  //锁存传递当前指令REG写数据通道选择
    output reg reg_write_wb  //锁存传递当前指令寄存器写信号
);
    `include "params.vh"

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rd_addr_wb <= 5'b0;
            reg_write_wb <= 1'b0;
            instruction_wb <= NOP_INSTRUCTION;
            pc_wb <= 32'd0;
            alu_out_wb <= 32'd0;
            data_in_wb <= 32'd0;
            data_to_reg_wb <= 1'b0;
        end else if (enable) begin  //EX级正常传输到MEM级
            instruction_wb <= instruction_mem;
            pc_wb <= pc_mem;  ////MEM/WB.PC
            alu_out_wb <= alu_out_mem;  //ALU操作结果写目的寄存器数据
            data_in_wb <= data_in_mem;  //存储器读出数据：写目的寄存器
            rd_addr_wb <= rd_addr_mem;  //写目的寄存器地址
            reg_write_wb <= reg_write_mem;  //寄存器写信号
            data_to_reg_wb <= data_to_reg_mem;  //REG写数据通道选择
        end
    end

endmodule
