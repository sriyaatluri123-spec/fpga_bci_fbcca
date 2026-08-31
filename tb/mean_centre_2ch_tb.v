`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10.08.2026 21:54:26
// Design Name: 
// Module Name: mean_centre_2ch_tb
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

module tb_mean_center_2ch;

    reg                clk;
    reg                reset;
    reg                start;
    reg  signed [15:0] in_sin;
    reg  signed [15:0] in_cos;
    reg                sample_valid;
    reg  [10:0]        num_samples;

    wire signed [15:0] out_sin;
    wire signed [15:0] out_cos;
    wire               out_valid;
    wire               done;

    // DUT
    mean_center_2ch dut (
        .clk          (clk),
        .reset        (reset),
        .start        (start),
        .in_sin       (in_sin),
        .in_cos       (in_cos),
        .sample_valid (sample_valid),
        .num_samples  (num_samples),
        .out_sin      (out_sin),
        .out_cos      (out_cos),
        .out_valid    (out_valid),
        .done         (done)
    );

    always #5 clk = ~clk;

    // Test data: 8 samples
    // sin: 10,20,30,40,50,60,70,80  → mean = 45
    // cos:  5,15,25,35,45,55,65,75  → mean = 40
    reg signed [15:0] sin_data [0:7];
    reg signed [15:0] cos_data [0:7];

    integer i;

    initial begin
        sin_data[0] = 16'sd10; sin_data[1] = 16'sd20;
        sin_data[2] = 16'sd30; sin_data[3] = 16'sd40;
        sin_data[4] = 16'sd50; sin_data[5] = 16'sd60;
        sin_data[6] = 16'sd70; sin_data[7] = 16'sd80;

        cos_data[0] = 16'sd5;  cos_data[1] = 16'sd15;
        cos_data[2] = 16'sd25; cos_data[3] = 16'sd35;
        cos_data[4] = 16'sd45; cos_data[5] = 16'sd55;
        cos_data[6] = 16'sd65; cos_data[7] = 16'sd75;
    end

    initial begin
        clk = 0;
        reset = 1;
        start = 0;
        sample_valid = 0;
        num_samples = 11'd8;
        in_sin = 0;
        in_cos = 0;

        repeat(20) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("=============================================");
        $display("       Mean Center 2ch Test");
        $display("=============================================");

        // Start
        start = 1;
        @(posedge clk);
        start = 0;

        // -------- Accumulation Pass --------
        $display("\n--- Accumulation Pass ---");
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge clk);
            in_sin = sin_data[i];
            in_cos = cos_data[i];
            sample_valid = 1;
            @(posedge clk);
            sample_valid = 0;
        end

        repeat(5) @(posedge clk);

        // -------- Subtract Pass --------
        $display("\n--- Subtract Pass ---");
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge clk);
            in_sin = sin_data[i];
            in_cos = cos_data[i];
            sample_valid = 1;

            @(posedge clk);
            sample_valid = 0;

            if (out_valid) begin
                $display("Sample %0d: sin=%d (exp %0d) | cos=%d (exp %0d)",
                         i,
                         out_sin, sin_data[i] - 45,
                         out_cos, cos_data[i] - 40);
            end
        end

        wait(done == 1);
        $display("\n=== Mean Centering 2ch Done ===");
        $finish;
    end

endmodule
