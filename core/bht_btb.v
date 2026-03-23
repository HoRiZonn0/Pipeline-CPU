`timescale 1ns / 1ps

// Branch History Table + Branch Target Buffer
// Prediction is done in ID stage.
// BHT: 2-bit saturating counter, indexed by PC[INDEX+1:2]
// BTB: stores target PC and control-flow type, indexed by PC[INDEX+1:2]
// Update: when branch/jalr resolves in ID stage

module bht_btb #(
    parameter INDEX = 4  // 2^INDEX entries
) (
    input  wire        clk,
    input  wire        rst,
    // IF stage PC (used to generate prediction for next cycle)
    input  wire [31:0] pc_if,
    // ID stage PC (control-flow instruction being decoded)
    input  wire [31:0] pc_id,
    // Update signals (from ID stage when actual result is known)
    input  wire        update_valid,
    input  wire        update_is_branch,
    input  wire        update_is_jump,
    input  wire        update_taken,
    input  wire [31:0] update_target,
    // Prediction output
    output wire        pred_taken,
    output wire [31:0] pred_target
);

    localparam ENTRIES = 1 << INDEX;

    // BHT: 2-bit saturating counters
    // 2'b00, 2'b01 = predict not taken
    // 2'b10, 2'b11 = predict taken
    reg [1:0] bht [0:ENTRIES-1];

    // BTB: target address table + type metadata
    reg [31:0] btb        [0:ENTRIES-1];
    reg [31:0] btb_tag    [0:ENTRIES-1];  // tag = PC[31:INDEX+2]
    reg        btb_valid  [0:ENTRIES-1];
    reg        btb_is_jump[0:ENTRIES-1];

    wire [INDEX-1:0] if_idx  = pc_if[INDEX+1:2];
    wire [INDEX-1:0] id_idx  = pc_id[INDEX+1:2];
    wire [31:INDEX+2] if_tag = pc_if[31:INDEX+2];
    wire [31:INDEX+2] id_tag = pc_id[31:INDEX+2];

    wire btb_hit = btb_valid[if_idx] && (btb_tag[if_idx] == if_tag);
    assign pred_taken  = btb_hit && (btb_is_jump[if_idx] || bht[if_idx][1]);
    assign pred_target = btb[if_idx];

    integer i;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < ENTRIES; i = i + 1) begin
                bht[i]         <= 2'b01;  // weakly not taken
                btb[i]        <= 32'd0;
                btb_tag[i]    <= 0;
                btb_valid[i]  <= 1'b0;
                btb_is_jump[i] <= 1'b0;
            end
        end else if (update_valid) begin
            if (update_is_branch) begin
                if (update_taken) begin
                    if (bht[id_idx] != 2'b11)
                        bht[id_idx] <= bht[id_idx] + 1;
                end else begin
                    if (bht[id_idx] != 2'b00)
                        bht[id_idx] <= bht[id_idx] - 1;
                end
            end

            if (update_is_jump || (update_is_branch && update_taken)) begin
                btb[id_idx]        <= update_target;
                btb_tag[id_idx]    <= id_tag;
                btb_valid[id_idx]  <= 1'b1;
                btb_is_jump[id_idx] <= update_is_jump;
            end
        end
    end

endmodule
