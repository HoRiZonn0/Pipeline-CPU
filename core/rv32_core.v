`timescale 1ns / 1ps

module rv32_core (
    input wire clk,  // main clock
    input wire rst,  // synchronous reset
    input wire interrupter,  // interrupt source, for future use
    // debug control
    input wire debug_en,  // debug enable
    input wire debug_step,  // debug step clock
    input wire [6:0] debug_addr,  // debug address
    output wire [31:0] debug_data,  // debug data
    // debug info
    output wire [31:0] pc,
    output wire [31:0] inst,
    output wire [31:0] mem_addr,
    output wire [31:0] mem_data,
    output wire [7:0] sim_uart_char_out,
    output wire sim_uart_char_valid
);
    `include "params.vh"

    wire debug_clk;
    debug_clk Clock (
        .clk(clk),
        .debug_en(debug_en),
        .debug_step(debug_step),
        .debug_clk_out(debug_clk)
    );

    wire branch_ctrl;
    wire branch_op_ctrl;
    wire jalr_ctrl;
    wire reg_write_ctrl;
    wire mem_w_ctrl;
    wire mio_ctrl;
    wire alu_src_a_ctrl;
    wire alu_src_b_ctrl;
    wire data_to_reg_ctrl;
    wire rs1_use_ctrl;
    wire rs2_use_ctrl;
    wire [1:0] hazard_optype_ctrl;
    wire [2:0] imm_sel_ctrl;
    wire [2:0] cmp_ctrl;
    wire [3:0] alu_control_ctrl;

    wire forward_ctrl_ls;
    wire [1:0] forward_ctrl_a;
    wire [1:0] forward_ctrl_b;

    // Branch prediction signals
    wire        pred_taken;     // prediction for inst at pc_if (IF stage)
    wire [31:0] pred_target;    // predicted target for inst at pc_if
    wire        pred_taken_id;   // prediction that was made for inst now in ID
    wire [31:0] pred_target_id;  // predicted target that was made for inst now in ID
    wire        update_valid_id;
    wire        update_is_branch_id;
    wire        update_is_jump_id;
    wire        update_taken_id;
    wire [31:0] update_target_id;
    wire        mispredict;
    wire [31:0] next_pc_pred;   // mux output: pred_target or pc_4_if
    wire [31:0] redirect_pc_id;

    wire pc_en_if;
    wire [31:0] pc_if;
    wire [31:0] next_pc_if;
    wire [31:0] pc_4_if;
    wire [31:0] inst_if;

    wire reg_fd_en;
    wire reg_fd_stall;
    wire reg_fd_flush;
    wire cmp_res_id;
    wire [31:0] jump_pc_id;
    wire [31:0] pc_id;
    wire [31:0] inst_id;
    wire [31:0] debug_regs;
    wire [31:0] rs1_data_reg;
    wire [31:0] rs2_data_reg;
    wire [31:0] imm_out_id;
    wire [31:0] rs1_data_id;
    wire [31:0] rs2_data_id;
    wire [31:0] add_a_id;
    wire [31:0] pc_4_id;

    wire reg_de_en;
    wire reg_de_flush;
    wire reg_write_ex;
    wire mem_w_ex;
    wire mio_ex;
    wire alu_zero_ex;
    wire alu_overflow_ex;
    wire data_to_reg_ex;
    wire alu_src_a_ex;
    wire alu_src_b_ex;
    wire [2:0] mem_u_b_h_w_ex;
    wire [3:0] alu_control_ex;
    wire [4:0] rs1_addr_ex;
    wire [4:0] rs2_addr_ex;
    wire [4:0] rd_addr_ex;
    wire [31:0] alu_out_ex;
    wire [31:0] pc_ex;
    wire [31:0] inst_ex;
    wire [31:0] rs1_data_ex;
    wire [31:0] rs2_data_ex;
    wire [31:0] imm_ex;
    wire [31:0] alu_a_ex;
    wire [31:0] alu_b_ex;
    wire [31:0] store_data_ex;

    wire reg_em_en;
    wire reg_em_flush;
    wire reg_write_mem;
    wire data_to_reg_mem;
    wire mem_w_mem;
    wire mio_mem;
    wire [2:0] mem_u_b_h_w_mem;
    wire [4:0] rd_addr_mem;
    wire [31:0] alu_out_mem;
    wire [31:0] pc_mem;
    wire [31:0] inst_mem;
    wire [31:0] store_data_mem;
    wire [31:0] data_in_mem;

    wire reg_mw_en;
    wire reg_write_wb;
    wire data_to_reg_wb;
    wire [4:0] rd_addr_wb;
    wire [31:0] write_data_wb;
    wire [31:0] pc_wb;
    wire [31:0] inst_wb;
    wire [31:0] alu_out_wb;
    wire [31:0] data_in_wb;

    // IF
    reg_32 #(
        .RESET_VALUE(PC_RESET_VALUE)
    ) PcReg (
        .clk(debug_clk),
        .rst(rst),
        .en (pc_en_if),
        .d  (next_pc_if),
        .q  (pc_if)
    );

    add_32 AddPcIf (
        .a(pc_if),
        .b(32'd4),
        .c(pc_4_if)
    );

    // Branch prediction: use predicted PC if taken, else pc+4
    // On misprediction (ID resolves actual outcome), redirect to actual target
    wire is_branch_id = (inst_id[6:0] == 7'b1100011);
    wire is_jal_id    = (inst_id[6:0] == 7'b1101111);
    wire branch_mispredict_id = is_branch_id & ((branch_ctrl & (~pred_taken_id | (pred_target_id != jump_pc_id))) |
                               (~branch_ctrl & pred_taken_id));
    wire jal_mispredict_id = is_jal_id & (~pred_taken_id | (pred_target_id != jump_pc_id));
    wire jalr_mispredict_id = jalr_ctrl & (~pred_taken_id | (pred_target_id != jump_pc_id));

    assign update_valid_id = (is_branch_id | is_jal_id | jalr_ctrl) & ~reg_fd_stall;
    assign update_is_branch_id = is_branch_id;
    assign update_is_jump_id = is_jal_id | jalr_ctrl;
    assign update_taken_id = is_branch_id ? branch_ctrl : (is_jal_id | jalr_ctrl);
    assign update_target_id = jump_pc_id;
    assign mispredict = ~reg_fd_stall & (branch_mispredict_id | jal_mispredict_id | jalr_mispredict_id);

    assign next_pc_pred = pred_taken ? pred_target : pc_4_if;
    assign redirect_pc_id = (is_branch_id & ~branch_ctrl & pred_taken_id) ? pc_4_id : jump_pc_id;

    mux2t1_32 MuxIf (
        .i0(next_pc_pred),
        .i1(redirect_pc_id),
        .s (mispredict),
        .o (next_pc_if)
    );

    bht_btb #(
        .INDEX(6)
    ) BhtBtb (
        .clk(debug_clk),
        .rst(rst),
        .pc_if(pc_if),
        .pc_id(pc_id),
        .update_valid(update_valid_id),
        .update_is_branch(update_is_branch_id),
        .update_is_jump(update_is_jump_id),
        .update_taken(update_taken_id),
        .update_target(update_target_id),
        .pred_taken(pred_taken),
        .pred_target(pred_target)
    );

    // Register the prediction made for the instruction now in ID
    // (prediction was made when that instruction was in IF)
    reg        pred_taken_id_reg;
    reg [31:0] pred_target_id_reg;
    always @(posedge debug_clk or posedge rst) begin
        if (rst) begin
            pred_taken_id_reg  <= 1'b0;
            pred_target_id_reg <= 32'd0;
        end else if (reg_fd_en) begin
            if (reg_fd_stall) begin
                pred_taken_id_reg  <= pred_taken_id_reg;
                pred_target_id_reg <= pred_target_id_reg;
            end else if (reg_fd_flush) begin
                pred_taken_id_reg  <= 1'b0;
                pred_target_id_reg <= 32'd0;
            end else begin
                pred_taken_id_reg  <= pred_taken;
                pred_target_id_reg <= pred_target;
            end
        end
    end
    assign pred_taken_id  = pred_taken_id_reg;
    assign pred_target_id = pred_target_id_reg;

    ram_inst InstructionRam (
        .addr(pc_if),
        .instruction(inst_if)
    );

    // ID
    reg_if_id IfIdReg (
        .clk(debug_clk),
        .rst(rst),
        .enable(reg_fd_en),
        .data_stall(reg_fd_stall),
        .flush(reg_fd_flush),
        .pc_if(pc_if),
        .instruction_if(inst_if),
        .instruction_id(inst_id),
        .pc_id(pc_id)
    );

    control_unit ControlUnit (
        .inst(inst_id),
        .cmp_res(cmp_res_id),
        .branch(branch_ctrl),
        .branch_op(branch_op_ctrl),
        .alu_src_a(alu_src_a_ctrl),
        .alu_src_b(alu_src_b_ctrl),
        .data_to_reg(data_to_reg_ctrl),
        .reg_write(reg_write_ctrl),
        .mem_w(mem_w_ctrl),
        .mio(mio_ctrl),
        .rs1_use(rs1_use_ctrl),
        .rs2_use(rs2_use_ctrl),
        .hazard_optype(hazard_optype_ctrl),
        .imm_sel(imm_sel_ctrl),
        .cmp_ctrl(cmp_ctrl),
        .alu_control(alu_control_ctrl),
        .jalr(jalr_ctrl)
    );

    regs RegisterFile (
        .clk(debug_clk),
        .rst(rst),
        .read_addr_a(inst_id[19:15]),
        .read_addr_b(inst_id[24:20]),
        .write_addr(rd_addr_wb),
        .write_data(write_data_wb),
        .write_enable(reg_write_wb),
        .read_data_a(rs1_data_reg),
        .read_data_b(rs2_data_reg),
        .debug_addr(debug_addr[4:0]),
        .debug_data(debug_regs)
    );

    imm_gen ImmGen (
        .imm_sel(imm_sel_ctrl),
        .inst_field(inst_id),
        .imm_out(imm_out_id)
    );

    wire [31:0] write_data_mem = data_to_reg_mem ? data_in_mem : alu_out_mem;

    mux4t1_32 MuxForwardA (
        .i0(rs1_data_reg),
        .i1(write_data_mem),
        .i2(write_data_wb),
        .i3(alu_out_ex),
        .s (forward_ctrl_a),
        .o (rs1_data_id)
    );

    mux4t1_32 MuxForwardB (
        .i0(rs2_data_reg),
        .i1(write_data_mem),
        .i2(write_data_wb),
        .i3(alu_out_ex),
        .s (forward_ctrl_b),
        .o (rs2_data_id)
    );

    mux2t1_32 MuxBranchId (
        .i0(pc_id),
        .i1(rs1_data_id),
        .s (jalr_ctrl),
        .o (add_a_id)
    );

    wire [31:0] jump_pc_id_raw;
    add_32 AddPcId (
        .a(pc_id),
        .b(32'd4),
        .c(pc_4_id)
    );

    add_32 AddJumpId (
        .a(add_a_id),
        .b(imm_out_id),
        .c(jump_pc_id_raw)
    );

    // JALR: clear LSB per RISC-V spec
    assign jump_pc_id = jalr_ctrl ? {jump_pc_id_raw[31:1], 1'b0} : jump_pc_id_raw;

    cmp_32 CmpId (
        .a(rs1_data_id),
        .b(rs2_data_id),
        .ctrl(cmp_ctrl),
        .c(cmp_res_id)
    );

    hazard_detection_unit HazardUnit (
        .clk(debug_clk),
        .rst(rst),
        .branch_id(branch_ctrl),
        .mispredict_id(mispredict),
        .rs1_use_id(rs1_use_ctrl),
        .rs2_use_id(rs2_use_ctrl),
        .hazard_optype_id(hazard_optype_ctrl),
        .rd_exe(rd_addr_ex),
        .rd_mem(rd_addr_mem),
        .rd_wb(rd_addr_wb),
        .rs1_id(inst_id[19:15]),
        .rs2_id(inst_id[24:20]),
        .rs2_exe(rs2_addr_ex),
        .reg_write_ex(reg_write_ex),
        .reg_write_mem(reg_write_mem),
        .reg_write_wb(reg_write_wb),
        .pc_en_if(pc_en_if),
        .reg_fd_en(reg_fd_en),
        .reg_fd_stall(reg_fd_stall),
        .reg_fd_flush(reg_fd_flush),
        .reg_de_en(reg_de_en),
        .reg_de_flush(reg_de_flush),
        .reg_em_en(reg_em_en),
        .reg_em_flush(reg_em_flush),
        .reg_mw_en(reg_mw_en),
        .forward_ctrl_ls(forward_ctrl_ls),
        .forward_ctrl_a(forward_ctrl_a),
        .forward_ctrl_b(forward_ctrl_b)
    );

    // EX
    reg_id_ex IdExReg (
        .clk(debug_clk),
        .rst(rst),
        .enable(reg_de_en),
        .flush(reg_de_flush),
        .instruction_id(inst_id),
        .pc_id(pc_id),
        .rs1_addr_id(inst_id[19:15]),
        .rs2_addr_id(inst_id[24:20]),
        .rs1_data_id(rs1_data_id),
        .rs2_data_id(rs2_data_id),
        .imm_id(imm_out_id),
        .rd_addr_id(inst_id[11:7]),
        .alu_src_a_id(alu_src_a_ctrl),
        .alu_src_b_id(alu_src_b_ctrl),
        .alu_control_id(alu_control_ctrl),
        .data_to_reg_id(data_to_reg_ctrl),
        .reg_write_id(reg_write_ctrl),
        .mem_write_id(mem_w_ctrl),
        .mem_u_b_h_w_id(inst_id[14:12]),
        .mio_id(mio_ctrl),
        .pc_ex(pc_ex),
        .instruction_ex(inst_ex),
        .rs1_addr_ex(rs1_addr_ex),
        .rs2_addr_ex(rs2_addr_ex),
        .rs1_data_ex(rs1_data_ex),
        .rs2_data_ex(rs2_data_ex),
        .imm_ex(imm_ex),
        .rd_addr_ex(rd_addr_ex),
        .alu_src_a_ex(alu_src_a_ex),
        .alu_src_b_ex(alu_src_b_ex),
        .alu_control_ex(alu_control_ex),
        .data_to_reg_ex(data_to_reg_ex),
        .reg_write_ex(reg_write_ex),
        .mem_write_ex(mem_w_ex),
        .mem_u_b_h_w_ex(mem_u_b_h_w_ex),
        .mio_ex(mio_ex)
    );

    mux2t1_32 MuxAEx (
        .i0(rs1_data_ex),
        .i1(pc_ex),
        .s (alu_src_a_ex),
        .o (alu_a_ex)
    );  // alu_src_a: 0=rs1, 1=pc

    mux2t1_32 MuxBEx (
        .i0(rs2_data_ex),
        .i1(imm_ex),
        .s (alu_src_b_ex),
        .o (alu_b_ex)
    );  // alu_src_b: 0=rs2, 1=imm

    alu Alu (
        .A(alu_a_ex),
        .B(alu_b_ex),
        .alu_control(alu_control_ex),
        .result(alu_out_ex),
        .zero(alu_zero_ex),
        .overflow(alu_overflow_ex)
    );

    mux2t1_32 MuxForwardEx (
        .i0(rs2_data_ex),
        .i1(write_data_wb),
        .s (forward_ctrl_ls),
        .o (store_data_ex)
    );  // forward store data from WB to EX

    // MEM
    reg_ex_mem ExMemReg (
        .clk(debug_clk),
        .rst(rst),
        .enable(reg_em_en),
        .flush(reg_em_flush),
        .instruction_ex(inst_ex),
        .pc_ex(pc_ex),
        .alu_out_ex(alu_out_ex),
        .store_data_ex(store_data_ex),
        .rd_addr_ex(rd_addr_ex),
        .data_to_reg_ex(data_to_reg_ex),
        .reg_write_ex(reg_write_ex),
        .mem_write_ex(mem_w_ex),
        .mem_u_b_h_w_ex(mem_u_b_h_w_ex),
        .mio_ex(mio_ex),
        .pc_mem(pc_mem),
        .instruction_mem(inst_mem),
        .alu_out_mem(alu_out_mem),
        .store_data_mem(store_data_mem),
        .rd_addr_mem(rd_addr_mem),
        .data_to_reg_mem(data_to_reg_mem),
        .reg_write_mem(reg_write_mem),
        .mem_write_mem(mem_w_mem),
        .mem_u_b_h_w_mem(mem_u_b_h_w_mem),
        .mio_mem(mio_mem)
    );

    ram_data DataRam (
        .addr_a(alu_out_mem),
        .clk_a(debug_clk),
        .data_in_a(store_data_mem),
        .write_enable_a(mem_w_mem),
        .data_out_a(data_in_mem),
        .mem_u_b_h_w(mem_u_b_h_w_mem),
        .sim_uart_char_out(sim_uart_char_out),
        .sim_uart_char_valid(sim_uart_char_valid)
    );

    // WB
    reg_mem_wb MemWbReg (
        .clk(debug_clk),
        .rst(rst),
        .enable(reg_mw_en),
        .instruction_mem(inst_mem),
        .pc_mem(pc_mem),
        .alu_out_mem(alu_out_mem),
        .data_in_mem(data_in_mem),
        .rd_addr_mem(rd_addr_mem),
        .data_to_reg_mem(data_to_reg_mem),
        .reg_write_mem(reg_write_mem),
        .pc_wb(pc_wb),
        .instruction_wb(inst_wb),
        .alu_out_wb(alu_out_wb),
        .data_in_wb(data_in_wb),
        .rd_addr_wb(rd_addr_wb),
        .data_to_reg_wb(data_to_reg_wb),
        .reg_write_wb(reg_write_wb)
    );

    mux2t1_32 MuxWb (
        .i0(alu_out_wb),
        .i1(data_in_wb),
        .s (data_to_reg_wb),
        .o (write_data_wb)
    );

    wire [31:0] test_signal = 32'd0;
    assign debug_data = debug_addr[5] ? test_signal : debug_regs;
    assign pc = pc_wb;
    assign inst = inst_wb;
    assign mem_addr = alu_out_mem;
    assign mem_data = data_in_mem;
endmodule
