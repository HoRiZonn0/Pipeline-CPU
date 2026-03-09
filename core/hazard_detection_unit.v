`timescale 1ps / 1ps

module hazard_detection_unit (
    input wire clk,
    input wire branch_id,
    input wire rs1_use_id,
    input wire rs2_use_id,
    input wire [1:0] hazard_optype_id,
    input wire [4:0] rd_exe,
    input wire [4:0] rd_mem,
    input wire [4:0] rs1_id,
    input wire [4:0] rs2_id,
    input wire [4:0] rs2_exe,
    output wire pc_en_if,
    output wire reg_fd_en,
    output wire reg_fd_stall,
    output wire reg_fd_flush,
    output wire reg_de_en,
    output wire reg_de_flush,
    output wire reg_em_en,
    output wire reg_em_flush,
    output wire reg_mw_en,
    output wire forward_ctrl_ls,
    output wire [1:0] forward_ctrl_a,
    output wire [1:0] forward_ctrl_b
);
    `include "params.vh"
    // Please complete the module here.
endmodule
