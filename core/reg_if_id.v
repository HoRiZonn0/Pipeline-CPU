`timescale 1ns / 1ps

module reg_if_id (
    input wire clk,  //IF/ID Latch
    input wire rst,
    input wire enable,  //流水寄存器使能
    input wire data_stall,  //数据竞争等待
    input wire flush,  //控制竞争清除并等待
    input wire [31:0] pc_if,  //指令存储器指针
    input wire [31:0] instruction_if,  //指令存储器输出
    output reg [31:0] instruction_id,  //取指锁存
    output reg [31:0] pc_id  //当前存在指令地址
);
    `include "params.vh"

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            instruction_id <= NOP_INSTRUCTION;  //复位清零
            pc_id <= 32'd0;  //复位清零
        end else if (enable) begin
            if (data_stall) begin
                instruction_id <= instruction_id;  //IR waiting for Data Hazards 并暂停取指
                pc_id <= pc_id;
            end else if (flush) begin
                instruction_id <= NOP_INSTRUCTION;  //IR waiting for Control Hazards i清s除指令并暂停
                pc_id <= pc_id;
            end else begin
                instruction_id <= instruction_if;  //正常取指,传送下一流水级译码
                pc_id <= pc_if;
            end  //当前取指PC地址，Branch/Junp指令计算目标地址用(非PC+4)
        end else begin
            instruction_id <= instruction_id;
            pc_id <= pc_id;
        end
    end

endmodule
