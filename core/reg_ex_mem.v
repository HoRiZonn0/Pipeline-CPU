`timescale 1ns / 1ps

module reg_ex_mem (
    input wire clk,  //EX/MEM Latch
    input wire rst,
    input wire enable,  //流水寄存器使能?
    input wire flush,  //异常时清除异常指令并等待中断处理(保留)?
    input wire [31:0] instruction_ex,  //当前执行指令(测试)
    input wire [31:0] pc_ex,  //当前执行指令存储器指针
    input wire [31:0] alu_out_ex,  //当前ALU执行输出：有效地址或ALU操作
    input wire [31:0] store_data_ex,  //ID级读出寄存器B数据：CPU输出数据
    input wire [4:0] rd_addr_ex,  //传递当前指令写目的寄存器地址
    input wire data_to_reg_ex,  //传递当前指令REG写数据通道选择
    input wire reg_write_ex,  //传递当前指令寄存器写信号?
    input wire mem_write_ex,  //传递当前指令存储器读写信号
    input wire [2:0] mem_u_b_h_w_ex,
    input wire mio_ex,
    output reg [31:0] pc_mem,  //锁存传递当前指令地址?
    output reg [31:0] instruction_mem,  //锁存传递当前指令(测试)
    output reg [31:0] alu_out_mem,  //锁存ALU操作结果：有效地址或ALU操作
    output reg [31:0] store_data_mem,  //锁存传递当前指令输出MIO数据
    output reg [4:0] rd_addr_mem,  //锁存传递当前指令写目的寄存器地址
    output reg data_to_reg_mem,  //锁存传递当前指令REG写数据通道选择
    output reg reg_write_mem,  //锁存传递当前指令寄存器写信号?
    output reg mem_write_mem,  //锁存传递当前指令存储器读写信号
    output reg [2:0] mem_u_b_h_w_mem,
    output reg mio_mem
);
    `include "params.vh"

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            instruction_mem <= NOP_INSTRUCTION;
            pc_mem <= 32'd0;
            alu_out_mem <= 32'd0;
            store_data_mem <= 32'd0;
            rd_addr_mem <= 5'b0;
            data_to_reg_mem <= 1'b0;
            reg_write_mem <= 1'b0;
            mem_write_mem <= 1'b0;
            mem_u_b_h_w_mem <= 3'b0;
            mio_mem <= 1'b0;
        end else if (enable) begin  //EX级正常传输到MEM级
            if (flush) begin
                instruction_mem <= NOP_INSTRUCTION;
                pc_mem <= pc_ex;  //传递锁存当前指令地址
                alu_out_mem <= 32'd0;
                store_data_mem <= 32'd0;
                rd_addr_mem <= 5'b0;
                data_to_reg_mem <= 1'b0;
                reg_write_mem <= 1'b0;
                mem_write_mem <= 1'b0;
                mem_u_b_h_w_mem <= 3'b0;
                mio_mem <= 1'b0;
            end else begin
                instruction_mem <= instruction_ex;
                pc_mem <= pc_ex;  //传递锁存当前指令地址
                alu_out_mem <= alu_out_ex;  //锁存有效地址或ALU操作
                store_data_mem <= store_data_ex;  //传递锁存CPU输出数据
                data_to_reg_mem <= data_to_reg_ex;  //传递锁存REG写数据通道选择
                reg_write_mem <= reg_write_ex;  //传递锁存目的寄存器写信号
                mem_write_mem <= mem_write_ex;  //传递锁存存储器读写信号
                rd_addr_mem <= rd_addr_ex;  //传递锁存写目的寄存器地址
                mem_u_b_h_w_mem <= mem_u_b_h_w_ex;
                mio_mem <= mio_ex;
            end
        end
    end

endmodule
