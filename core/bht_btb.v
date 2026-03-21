`timescale 1ns / 1ps

// Branch History Table + Branch Target Buffer
// Prediction is done in ID stage.
// BHT: 2-bit saturating counter, indexed by PC[INDEX+1:2]
// BTB: stores target PC, indexed by PC[INDEX+1:2]
// Update: when branch resolves in ID stage (actual outcome known)

module bht_btb #(
    parameter INDEX = 4  // 2^4 = 16 entries
) (
    input  wire        clk,
    input  wire        rst,
    // IF stage PC (used to generate prediction for next cycle)
    input  wire [31:0] pc_if,
    // ID stage PC (branch instruction being decoded)
    input  wire [31:0] pc_id,
    // Update signals (from ID stage when branch resolves)
    input  wire        branch_valid,   // 1 if instruction in ID is a branch
    input  wire        branch_taken,   // actual outcome
    input  wire [31:0] branch_target,  // actual target PC
    // Prediction output
    output wire        pred_taken,     // predicted taken for instruction at pc_if
    output wire [31:0] pred_target     // predicted target PC
);

    localparam ENTRIES = 1 << INDEX;

    // BHT: 2-bit saturating counters
    // 2'b00, 2'b01 = predict not taken
    // 2'b10, 2'b11 = predict taken
    reg [1:0] bht [0:ENTRIES-1];

    // BTB: target address table
    reg [31:0] btb       [0:ENTRIES-1];
    reg [31:0] btb_tag   [0:ENTRIES-1];  // tag = PC[31:INDEX+2]
    reg        btb_valid [0:ENTRIES-1];

    wire [INDEX-1:0] if_idx  = pc_if[INDEX+1:2];
    wire [INDEX-1:0] id_idx  = pc_id[INDEX+1:2];
    wire [31:INDEX+2] if_tag = pc_if[31:INDEX+2];
    wire [31:INDEX+2] id_tag = pc_id[31:INDEX+2];

    // Prediction: hit in BTB and BHT says taken
    wire btb_hit = btb_valid[if_idx] && (btb_tag[if_idx] == if_tag);
    assign pred_taken  = btb_hit && bht[if_idx][1];
    assign pred_target = btb[if_idx];

    integer i;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < ENTRIES; i = i + 1) begin
                bht[i]       <= 2'b01;  // weakly not taken
                btb[i]       <= 32'd0;
                btb_tag[i]   <= 0;
                btb_valid[i] <= 1'b0;
            end
        end else if (branch_valid) begin
            // Update BHT
            if (branch_taken) begin
                if (bht[id_idx] != 2'b11)
                    bht[id_idx] <= bht[id_idx] + 1;
            end else begin
                if (bht[id_idx] != 2'b00)
                    bht[id_idx] <= bht[id_idx] - 1;
            end
            // Update BTB
            btb[id_idx]       <= branch_target;
            btb_tag[id_idx]   <= id_tag;
            btb_valid[id_idx] <= 1'b1;
        end
    end

endmodule
