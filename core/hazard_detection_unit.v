`timescale 1ps / 1ps

module hazard_detection_unit (
    input wire clk,
    input wire rst,
    input wire branch_id,
    input wire mispredict_id,
    input wire rs1_use_id,
    input wire rs2_use_id,
    input wire [1:0] hazard_optype_id,
    input wire [4:0] rd_exe,
    input wire [4:0] rd_mem,
    input wire [4:0] rd_wb,
    input wire [4:0] rs1_id,
    input wire [4:0] rs2_id,
    input wire [4:0] rs2_exe,
    input wire reg_write_ex,
    input wire reg_write_mem,
    input wire reg_write_wb,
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

    // Track optype of instruction in EX stage (registered from ID)
    reg [1:0] hazard_optype_exe;
    wire reg_de_flush_internal = stall;
    always @(posedge clk or posedge rst) begin
        if (rst)
            hazard_optype_exe <= HAZARD_NONE;
        else if (reg_de_flush_internal)
            hazard_optype_exe <= HAZARD_NONE;
        else
            hazard_optype_exe <= hazard_optype_id;
    end

    // Load-use hazard: EX has a load, ID needs that register
    wire load_in_exe = (hazard_optype_exe == HAZARD_LOAD);
    wire rs1_load_use = load_in_exe & rs1_use_id & (rs1_id == rd_exe) & (rd_exe != 5'b0);
    wire rs2_load_use = load_in_exe & rs2_use_id & (rs2_id == rd_exe) & (rd_exe != 5'b0);
    wire stall = rs1_load_use | rs2_load_use;

    // Flush only on misprediction (BTB+BHT handles correct predictions)
    wire branch_flush = mispredict_id;

    assign pc_en_if     = ~stall;
    assign reg_fd_en    = 1'b1;
    assign reg_fd_stall = stall;
    assign reg_fd_flush = branch_flush & ~stall;
    assign reg_de_en    = 1'b1;
    assign reg_de_flush = stall;
    assign reg_em_en    = 1'b1;
    assign reg_em_flush = 1'b0;
    assign reg_mw_en    = 1'b1;

    // Forwarding to ID stage muxes (MuxForwardA/B):
    //   2'b00 = register file
    //   2'b01 = from MEM stage (write_data_mem, rd = rd_mem)
    //   2'b10 = from WB stage  (write_data_wb, rd = rd_wb)
    //   2'b11 = from EX stage  (alu_out_ex, rd = rd_exe)
    // Priority: EX > MEM > WB
    assign forward_ctrl_a =
        (rs1_use_id & reg_write_ex  & ~load_in_exe & (rd_exe != 5'b0) & (rd_exe == rs1_id)) ? 2'b11 :
        (rs1_use_id & reg_write_mem                & (rd_mem != 5'b0) & (rd_mem == rs1_id)) ? 2'b01 :
        (rs1_use_id & reg_write_wb                 & (rd_wb  != 5'b0) & (rd_wb  == rs1_id)) ? 2'b10 :
        2'b00;

    assign forward_ctrl_b =
        (rs2_use_id & reg_write_ex  & ~load_in_exe & (rd_exe != 5'b0) & (rd_exe == rs2_id)) ? 2'b11 :
        (rs2_use_id & reg_write_mem                & (rd_mem != 5'b0) & (rd_mem == rs2_id)) ? 2'b01 :
        (rs2_use_id & reg_write_wb                 & (rd_wb  != 5'b0) & (rd_wb  == rs2_id)) ? 2'b10 :
        2'b00;

    // forward_ctrl_ls: forward WB write data to store data in EX stage
    // when WB rd matches rs2 of store instruction in EX
    assign forward_ctrl_ls = reg_write_wb & (rd_wb != 5'b0) & (rd_wb == rs2_exe);

endmodule
