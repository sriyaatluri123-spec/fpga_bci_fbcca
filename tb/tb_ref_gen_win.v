`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.08.2026 02:25:30
// Design Name: 
// Module Name: tb_ref_gen_win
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

module tb_ref_window_gen;

    reg clk, reset, start;
    reg [5:0]  target_idx;
    reg [10:0] num_samples;

    wire done;

    reg  [10:0] rd_addr;
    wire signed [15:0] rd_sin_h1, rd_cos_h1;
    wire signed [15:0] rd_sin_h2, rd_cos_h2;
    wire signed [15:0] rd_sin_h3, rd_cos_h3;
    wire signed [15:0] rd_sin_h4, rd_cos_h4;
    wire signed [15:0] rd_sin_h5, rd_cos_h5;

    // DUT
    ref_window_gen dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .target_idx(target_idx),
        .num_samples(num_samples),
        .done(done),
        .rd_addr(rd_addr),
        .rd_sin_h1(rd_sin_h1), .rd_cos_h1(rd_cos_h1),
        .rd_sin_h2(rd_sin_h2), .rd_cos_h2(rd_cos_h2),
        .rd_sin_h3(rd_sin_h3), .rd_cos_h3(rd_cos_h3),
        .rd_sin_h4(rd_sin_h4), .rd_cos_h4(rd_cos_h4),
        .rd_sin_h5(rd_sin_h5), .rd_cos_h5(rd_cos_h5)
    );

    always #5 clk = ~clk;

    integer i;

    initial begin
        clk = 0;
        reset = 1;
        start = 0;
        target_idx = 6'd0;        // Target 0 (8 Hz)
        num_samples = 11'd8;      // small number for quick test

        repeat(20) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("=============================================");
        $display("   ref_window_gen Test");
        $display("=============================================");

        // Start generation
        @(negedge clk);
        start = 1;
        @(posedge clk);
        @(negedge clk);
        start = 0;

        // Wait until done
        wait(done == 1);
        @(posedge clk);
        $display("[%0t] Generation finished!", $time);

        // Read back a few samples
        $display("\n--- Reading stored samples ---");
        for (i = 0; i < 8; i = i + 1) begin
            rd_addr = i;
            @(posedge clk);
            @(posedge clk);   // wait for memory read
            $display("t=%0d | H1: sin=%0d cos=%0d | H2: sin=%0d cos=%0d",
                     i, rd_sin_h1, rd_cos_h1, rd_sin_h2, rd_cos_h2);
        end

        $display("\n=============================================");
        $display("  ref_window_gen TEST FINISHED");
        $display("=============================================");
        $finish;
    end

endmodule
