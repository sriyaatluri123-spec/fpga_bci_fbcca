`timescale 1ns / 1ps

module tb_cca_weighted_top;

    reg clk, reset, start, sample_valid;
    reg signed [23:0] eeg0, eeg1, eeg2, eeg3, eeg4, eeg5, eeg6, eeg7;
    reg [10:0] num_samples;

    reg signed [15:0] sin_h1, cos_h1, sin_h2, cos_h2, sin_h3, cos_h3;
    reg signed [15:0] sin_h4, cos_h4, sin_h5, cos_h5;

    wire signed [31:0] rho_final;
    wire done;
    wire need_pass1, need_pass2;

    // DUT
    cca_weighted_top dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .eeg0(eeg0), .eeg1(eeg1), .eeg2(eeg2), .eeg3(eeg3),
        .eeg4(eeg4), .eeg5(eeg5), .eeg6(eeg6), .eeg7(eeg7),
        .sample_valid(sample_valid),
        .num_samples(num_samples),
        .sin_h1(sin_h1), .cos_h1(cos_h1),
        .sin_h2(sin_h2), .cos_h2(cos_h2),
        .sin_h3(sin_h3), .cos_h3(cos_h3),
        .sin_h4(sin_h4), .cos_h4(cos_h4),
        .sin_h5(sin_h5), .cos_h5(cos_h5),
        .rho_final(rho_final),
        .done(done),
        .need_pass1(need_pass1),
        .need_pass2(need_pass2)
    );

    always #5 clk = ~clk;

    integer i;
    reg signed [23:0] eeg_data [0:3];

    initial begin
        eeg_data[0] = 24'sd10;
        eeg_data[1] = 24'sd20;
        eeg_data[2] = 24'sd30;
        eeg_data[3] = 24'sd40;
    end

    //--------------------------------------------------
    // Task to send one pass
    //--------------------------------------------------
    task automatic send_pass(input integer pass_num);
        begin
            $display("[%0t] TB: Sending PASS %0d data", $time, pass_num);
            for (i = 0; i < 4; i = i + 1) begin
                @(negedge clk);
                eeg0         = eeg_data[i];
                sample_valid = 1'b1;
                @(posedge clk);
                @(negedge clk);
                sample_valid = 1'b0;
            end
            $display("[%0t] TB: PASS %0d finished", $time, pass_num);
        end
    endtask

    //--------------------------------------------------
    // Main
    //--------------------------------------------------
    initial begin
        clk = 0;
        reset = 1;
        start = 0;
        sample_valid = 0;
        num_samples = 11'd4;

        eeg0 = 0; eeg1 = 0; eeg2 = 0; eeg3 = 0;
        eeg4 = 0; eeg5 = 0; eeg6 = 0; eeg7 = 0;

        sin_h1 = 16'sd5;  cos_h1 = 16'sd2;
        sin_h2 = 16'sd10; cos_h2 = 16'sd4;
        sin_h3 = 16'sd15; cos_h3 = 16'sd6;
        sin_h4 = 16'sd20; cos_h4 = 16'sd8;
        sin_h5 = 16'sd25; cos_h5 = 16'sd10;

        // Reset
        repeat(50) @(posedge clk);
        reset = 0;
        repeat(30) @(posedge clk);

        $display("=============================================");
        $display("   Weighted CCA Sequential Test");
        $display("=============================================");

        // Start
        @(negedge clk);
        start = 1;
        @(posedge clk);
        @(negedge clk);
        start = 0;

        // 5 harmonics
        repeat (5) begin
            // Wait for PASS 1 request + extra delay
            $display("[%0t] TB: Waiting for need_pass1", $time);
            wait(need_pass1 === 1'b1);
            repeat(3) @(posedge clk);          // important delay
            send_pass(1);

            // Wait for PASS 2 request + extra delay
            $display("[%0t] TB: Waiting for need_pass2", $time);
            wait(need_pass2 === 1'b1);
            repeat(2) @(posedge clk);
            send_pass(2);
        end

        // Final
        $display("[%0t] TB: Waiting for final done", $time);
        wait(done === 1'b1);
        @(posedge clk);

        $display("\n=============================================");
        $display("  Final weighted rho = %0d", rho_final);
        $display("  TEST FINISHED");
        $display("=============================================");
        $finish;
    end

endmodule