`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.08.2026 15:48:30
// Design Name: 
// Module Name: circular_buffer
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


`timescale 1ns / 1ps

module circular_buffer (
    input  wire         clk,
    input  wire         reset,

    // From Sample Assembler (8 channels)
    input  wire [23:0]  sample_ch0,
    input  wire [23:0]  sample_ch1,
    input  wire [23:0]  sample_ch2,
    input  wire [23:0]  sample_ch3,
    input  wire [23:0]  sample_ch4,
    input  wire [23:0]  sample_ch5,
    input  wire [23:0]  sample_ch6,
    input  wire [23:0]  sample_ch7,
    input  wire         sample_valid,

    // Read interface
    input  wire [10:0]  read_addr,
    output reg  [23:0]  read_ch0,
    output reg  [23:0]  read_ch1,
    output reg  [23:0]  read_ch2,
    output reg  [23:0]  read_ch3,
    output reg  [23:0]  read_ch4,
    output reg  [23:0]  read_ch5,
    output reg  [23:0]  read_ch6,
    output reg  [23:0]  read_ch7,

    // Status
    output reg  [10:0]  write_ptr,
    output reg          buffer_full
);

    // 8 separate memories
    (* ram_style = "block" *) reg [23:0] mem_ch0 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch1 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch2 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch3 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch4 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch5 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch6 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch7 [0:2047];

    //--------------------------------------------------
    // WRITE LOGIC
    //--------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            write_ptr   <= 11'd0;
            buffer_full <= 1'b0;
        end
        else begin
            if (sample_valid) begin
                mem_ch0[write_ptr] <= sample_ch0;
                mem_ch1[write_ptr] <= sample_ch1;
                mem_ch2[write_ptr] <= sample_ch2;
                mem_ch3[write_ptr] <= sample_ch3;
                mem_ch4[write_ptr] <= sample_ch4;
                mem_ch5[write_ptr] <= sample_ch5;
                mem_ch6[write_ptr] <= sample_ch6;
                mem_ch7[write_ptr] <= sample_ch7;

                if (write_ptr == 11'd2047) begin
                    write_ptr   <= 11'd0;
                    buffer_full <= 1'b1;
                end
                else begin
                    write_ptr <= write_ptr + 1'b1;
                end
            end
        end
    end

    //--------------------------------------------------
    // READ LOGIC (bottom part)
    //--------------------------------------------------
    always @(*) begin
        read_ch0 = mem_ch0[read_addr];
        read_ch1 = mem_ch1[read_addr];
        read_ch2 = mem_ch2[read_addr];
        read_ch3 = mem_ch3[read_addr];
        read_ch4 = mem_ch4[read_addr];
        read_ch5 = mem_ch5[read_addr];
        read_ch6 = mem_ch6[read_addr];
        read_ch7 = mem_ch7[read_addr];
    end

endmodule
