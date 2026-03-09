`timescale 1ns / 1ps

module ram_data (
    input wire [31:0] addr_a,
    input wire clk_a,  // normal clock
    input wire [31:0] data_in_a,
    input wire write_enable_a,
    output wire [31:0] data_out_a,
    input wire [2:0] mem_u_b_h_w,
    output wire [7:0] sim_uart_char_out,
    output wire sim_uart_char_valid
);
    `include "params.vh"

    reg [7:0] data[0:RAM_SIZE_BYTES-1];
    reg uart_addr_valid = 1'b0;
    reg [7:0] uart_char = 8'b0;

    integer i;
    initial begin
        for (i = 0; i < RAM_SIZE_BYTES; i = i + 1) begin
            data[i] = 8'b0;
        end
        $readmemh("ram_data.mem", data);
    end

    wire [15:0] addr_prefix = addr_a[31:16];
    wire bram_addr_valid = (addr_prefix == 16'h8000);
    wire uart_addr_hit = (addr_prefix == 16'h1000);

    // Memory Write
    wire [RAM_ADDR_BITS-1:0] ram_addr_index = addr_a[RAM_ADDR_BITS-1:0];
    always @(negedge clk_a) begin
        if (write_enable_a && bram_addr_valid) begin
            data[ram_addr_index] <= data_in_a[7:0];
            if (mem_u_b_h_w[0] | mem_u_b_h_w[1]) begin
                data[ram_addr_index+1] <= data_in_a[15:8];
            end
            if (mem_u_b_h_w[1]) begin
                data[ram_addr_index+2] <= data_in_a[23:16];
                data[ram_addr_index+3] <= data_in_a[31:24];
            end
        end
    end

    // Memory read
    assign data_out_a = !bram_addr_valid ? 32'd0 :
        mem_u_b_h_w[1] ? {data[ram_addr_index + 3], data[ram_addr_index + 2],
            data[ram_addr_index + 1], data[ram_addr_index]} :
        mem_u_b_h_w[0] ? {mem_u_b_h_w[2] ? 16'b0 : {16{data[ram_addr_index + 1][7]}},
            data[ram_addr_index + 1], data[ram_addr_index]} :
        {mem_u_b_h_w[2] ? 24'b0 : {24{data[ram_addr_index][7]}},
            data[ram_addr_index]};

    // Write to uart
    assign sim_uart_char_valid = uart_addr_valid;
    assign sim_uart_char_out = uart_char;

    always @(posedge clk_a) begin
        uart_addr_valid <= write_enable_a && uart_addr_hit;
        uart_char <= data_in_a[7:0];
        if (sim_uart_char_valid) begin
            $write("%c", sim_uart_char_out);
        end
    end
endmodule
