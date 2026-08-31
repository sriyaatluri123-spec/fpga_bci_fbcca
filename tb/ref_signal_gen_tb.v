`timescale 1ns / 1ps

module tb_ref_signal_gen;

    reg                clk;
    reg                reset;
    reg                start;
    reg  [5:0]         target_idx;
    reg  [10:0]        time_index;

    wire signed [15:0] sin_h1, cos_h1;
    wire signed [15:0] sin_h2, cos_h2;
    wire signed [15:0] sin_h3, cos_h3;
    wire signed [15:0] sin_h4, cos_h4;
    wire signed [15:0] sin_h5, cos_h5;
    wire               done;

    // DUT
    ref_signal_gen dut (
        .clk        (clk),
        .reset      (reset),
        .start      (start),
        .target_idx (target_idx),
        .time_index (time_index),
        .sin_h1     (sin_h1),
        .cos_h1     (cos_h1),
        .sin_h2     (sin_h2),
        .cos_h2     (cos_h2),
        .sin_h3     (sin_h3),
        .cos_h3     (cos_h3),
        .sin_h4     (sin_h4),
        .cos_h4     (cos_h4),
        .sin_h5     (sin_h5),
        .cos_h5     (cos_h5),
        .done       (done)
    );

    // Clock
    always #5 clk = ~clk;

    //--------------------------------------------------
    // Task to run one test
    //--------------------------------------------------
    task run_test;
        input [5:0]  t_idx;
        input [10:0] t_time;
        begin
            $display("\n----------------------------------------------");
            $display("Target = %0d , time_index = %0d", t_idx, t_time);

            target_idx = t_idx;
            time_index = t_time;
            start      = 1;
            @(posedge clk);
            start      = 0;

            wait(done == 1);
            @(posedge clk);

            $display("  H1: sin=%h  cos=%h", sin_h1, cos_h1);
            $display("  H2: sin=%h  cos=%h", sin_h2, cos_h2);
            $display("  H3: sin=%h  cos=%h", sin_h3, cos_h3);
            $display("  H4: sin=%h  cos=%h", sin_h4, cos_h4);
            $display("  H5: sin=%h  cos=%h", sin_h5, cos_h5);
        end
    endtask

    //--------------------------------------------------
    // Main Test Sequence
    //--------------------------------------------------
    initial begin
        clk        = 0;
        reset      = 1;
        start      = 0;
        target_idx = 0;
        time_index = 0;

        // Reset
        repeat(30) @(posedge clk);
        reset = 0;
        repeat(20) @(posedge clk);

        $display("====================================================");
        $display("       REFERENCE SIGNAL GENERATOR - FULL TEST");
        $display("====================================================");

        // Test 1: Target 0 (8.0 Hz), time = 0
        run_test(6'd0, 11'd0);

        // Test 2: Target 0 (8.0 Hz), time = 10
        run_test(6'd0, 11'd10);

        // Test 3: Target 8 (8.2 Hz), time = 5
        run_test(6'd8, 11'd5);

        // Test 4: Target 16 (8.4 Hz), time = 20
        run_test(6'd16, 11'd20);

        // Test 5: Target 39 (15.8 Hz), time = 0
        run_test(6'd39, 11'd0);

        $display("\n====================================================");
        $display("                  ALL TESTS COMPLETED");
        $display("====================================================");
        #100;
        $finish;
    end

endmodule