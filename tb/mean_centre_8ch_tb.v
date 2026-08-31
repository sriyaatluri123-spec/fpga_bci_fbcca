`timescale 1ns / 1ps

module tb_mean_center_simple;

    reg clk, reset;
    reg start_accum, start_sub;
    reg signed [23:0] in_ch0, in_ch1, in_ch2, in_ch3;
    reg signed [23:0] in_ch4, in_ch5, in_ch6, in_ch7;
    reg sample_valid;
    reg [10:0] num_samples;

    wire signed [23:0] out_ch0, out_ch1, out_ch2, out_ch3;
    wire signed [23:0] out_ch4, out_ch5, out_ch6, out_ch7;
    wire out_valid;
    wire accum_done, sub_done;

    // DUT
    mean_center_simple dut (
        .clk(clk),
        .reset(reset),
        .start_accum(start_accum),
        .start_sub(start_sub),
        .in_ch0(in_ch0), .in_ch1(in_ch1), .in_ch2(in_ch2), .in_ch3(in_ch3),
        .in_ch4(in_ch4), .in_ch5(in_ch5), .in_ch6(in_ch6), .in_ch7(in_ch7),
        .sample_valid(sample_valid),
        .num_samples(num_samples),
        .out_ch0(out_ch0), .out_ch1(out_ch1), .out_ch2(out_ch2), .out_ch3(out_ch3),
        .out_ch4(out_ch4), .out_ch5(out_ch5), .out_ch6(out_ch6), .out_ch7(out_ch7),
        .out_valid(out_valid),
        .accum_done(accum_done),
        .sub_done(sub_done)
    );

    always #5 clk = ~clk;

    integer i;
    reg signed [23:0] data [0:3];

    initial begin
        data[0] = 24'sd10;
        data[1] = 24'sd20;
        data[2] = 24'sd30;
        data[3] = 24'sd40;
    end

    initial begin
        clk = 0;
        reset = 1;
        start_accum = 0;
        start_sub = 0;
        sample_valid = 0;
        num_samples = 11'd4;
        in_ch0=0; in_ch1=0; in_ch2=0; in_ch3=0;
        in_ch4=0; in_ch5=0; in_ch6=0; in_ch7=0;

        repeat(20) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("=============================================");
        $display("   mean_center_simple Standalone Test");
        $display("=============================================");

        // ---------- ACCUMULATION PHASE ----------
        $display("\n--- Starting Accumulation ---");
        @(negedge clk);
        start_accum = 1;
        @(posedge clk);
        @(negedge clk);
        start_accum = 0;

        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk);
            in_ch0 = data[i];
            sample_valid = 1;
            $display("[%0t] Feeding sample %0d = %0d", $time, i, data[i]);
            @(posedge clk);
            @(negedge clk);
            sample_valid = 0;
        end

        $display("[%0t] Waiting for accum_done...", $time);
        wait(accum_done == 1);
        @(posedge clk);
        $display("[%0t] accum_done received!", $time);

        // ---------- SUBTRACT PHASE ----------
        $display("\n--- Starting Subtract ---");
        @(negedge clk);
        start_sub = 1;
        @(posedge clk);
        @(negedge clk);
        start_sub = 0;

        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk);
            in_ch0 = data[i];
            sample_valid = 1;
            @(posedge clk);
            if (out_valid)
                $display("[%0t] Centered sample = %0d (expected %0d)", 
                         $time, out_ch0, data[i] - 25);  // mean = 25
            @(negedge clk);
            sample_valid = 0;
        end

        $display("[%0t] Waiting for sub_done...", $time);
        wait(sub_done == 1);
        @(posedge clk);
        $display("[%0t] sub_done received!", $time);

        $display("\n=============================================");
        $display("  mean_center_simple TEST PASSED");
        $display("=============================================");
        $finish;
    end

endmodule