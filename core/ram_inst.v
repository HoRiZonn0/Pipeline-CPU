`timescale 1ns / 1ps

module ram_inst (
    input  wire [31:0] addr,
    output wire [31:0] instruction
);
    `include "params.vh"

    reg [31:0] inst_data[0:RAM_SIZE_BYTES-1];

    // Read instructions from file
    integer i;
    initial begin
        for (i = 0; i < RAM_SIZE_BYTES; i = i + 1) begin
            inst_data[i] = 32'd0;
        end
        $readmemh("ram_inst.mem", inst_data);
    end

    // Check instruction boundary
    wire [15:0] addr_prefix = addr[31:16];
    wire bram_addr_valid = (addr_prefix == 16'h8000);

    // Read instruction
    wire [RAM_ADDR_BITS-1:0] ram_word_addr = addr[RAM_ADDR_BITS+1:2];
    assign instruction = bram_addr_valid ? inst_data[ram_word_addr] : 32'd0;
endmodule
