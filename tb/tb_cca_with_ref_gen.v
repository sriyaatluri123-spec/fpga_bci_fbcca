`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.08.2026 11:45:49
// Design Name: 
// Module Name: tb_cca_with_ref_gen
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

module tb_cca_with_ref_gen;

    reg clk, reset, start, sample_valid;
    reg signed [23:0] eeg0, eeg1, eeg2, eeg3, eeg4, eeg5, eeg6, eeg7;
    reg [10:0] num_samples;
    reg [5:0]  target_idx;

    wire signed [31:0] rho_final;
    wire done;
    wire need_pass1, need_pass2;

    // DUT
    cca_with_ref_gen dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .eeg0(eeg0), .eeg1(eeg1), .eeg2(eeg2), .eeg3(eeg3),
        .eeg4(eeg4), .eeg5(eeg5), .eeg6(eeg6), .eeg7(eeg7),
        .sample_valid(sample_valid),
        .num_samples(num_samples),
        .target_idx(target_idx),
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
    // Task: send one pass of EEG data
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
    // Main test
    //--------------------------------------------------
    initial begin
        clk = 0;
        reset = 1;
        start = 0;
        sample_valid = 0;
        num_samples = 11'd4;      // small for fast test
        target_idx  = 6'd0;       // Target 0

        eeg0=0; eeg1=0; eeg2=0; eeg3=0;
        eeg4=0; eeg5=0; eeg6=0; eeg7=0;

        repeat(50) @(posedge clk);
        reset = 0;
        repeat(30) @(posedge clk);

        $display("=============================================");
        $display("   cca_with_ref_gen Test");
        $display("=============================================");

        // Start the whole process
        @(negedge clk);
        start = 1;
        @(posedge clk);
        @(negedge clk);
        start = 0;

        // The module will first generate references (this takes time)
        // Then it will request PASS1 / PASS2 data 5 times (for 5 harmonics)

        repeat (5) begin
            $display("[%0t] TB: Waiting for need_pass1 ...", $time);
            wait (need_pass1 === 1'b1);
            repeat(3) @(posedge clk);
            send_pass(1);

            $display("[%0t] TB: Waiting for need_pass2 ...", $time);
            wait (need_pass2 === 1'b1);
            repeat(2) @(posedge clk);
            send_pass(2);
        end

        // Wait for final result
        $display("[%0t] TB: Waiting for final done ...", $time);
        wait (done === 1'b1);
        @(posedge clk);

        $display("\n=============================================");
        $display("  Final rho = %0d", rho_final);
        $display("  TEST FINISHED");
        $display("=============================================");
        $finish;
    end

endmodule