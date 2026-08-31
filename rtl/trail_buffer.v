`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.08.2026 16:22:45
// Design Name: 
// Module Name: trail_buffer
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

module trial_buffer (
    input  wire         clk,
    input  wire         reset,

    // From switches (window selection)
    input  wire [2:0]   window_sel,       // 0=1s, 1=2s, 2=3s, 3=4s, 4=5s, 5=6s

    // Control
    input  wire         trial_start,      // Pulse when a new trial begins

    // From Sample Assembler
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
    output reg          trial_full,
    output reg  [10:0]  max_samples       // for debugging / monitoring
);

    // 8 memories
    (* ram_style = "block" *) reg [23:0] mem_ch0 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch1 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch2 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch3 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch4 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch5 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch6 [0:2047];
    (* ram_style = "block" *) reg [23:0] mem_ch7 [0:2047];

    //--------------------------------------------------
    // Calculate max_samples from window_sel
    //--------------------------------------------------
    always @(*) begin
        case (window_sel)
            3'd0: max_samples = 11'd250;   // 1 second
            3'd1: max_samples = 11'd500;   // 2 seconds
            3'd2: max_samples = 11'd750;   // 3 seconds
            3'd3: max_samples = 11'd1000;  // 4 seconds
            3'd4: max_samples = 11'd1250;  // 5 seconds
            3'd5: max_samples = 11'd1500;  // 6 seconds
            default: max_samples = 11'd1500;
        endcase
    end

    //--------------------------------------------------
    // Write Logic
    //--------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            write_ptr  <= 11'd0;
            trial_full <= 1'b0;
        end
        else begin
            if (trial_start) begin
                write_ptr  <= 11'd0;
                trial_full <= 1'b0;
            end
            else if (sample_valid && !trial_full) begin
                mem_ch0[write_ptr] <= sample_ch0;
                mem_ch1[write_ptr] <= sample_ch1;
                mem_ch2[write_ptr] <= sample_ch2;
                mem_ch3[write_ptr] <= sample_ch3;
                mem_ch4[write_ptr] <= sample_ch4;
                mem_ch5[write_ptr] <= sample_ch5;
                mem_ch6[write_ptr] <= sample_ch6;
                mem_ch7[write_ptr] <= sample_ch7;

                if (write_ptr == max_samples - 1) begin
                    trial_full <= 1'b1;
                end
                else begin
                    write_ptr <= write_ptr + 1'b1;
                end
            end
        end
    end

    //--------------------------------------------------
    // Read Logic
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
