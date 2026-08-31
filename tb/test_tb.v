`timescale 1ns / 1ps
module tb_cca_core_minimal;
    reg clk, reset, start, sample_valid;
    reg signed [23:0] eeg0, eeg1, eeg2, eeg3, eeg4, eeg5, eeg6, eeg7;
    reg signed [15:0] ref_sin, ref_cos;
    reg [10:0] num_samples;
    wire signed [31:0] rho;
    wire done;
    wire pass2_ready;

    cca_core dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .eeg0(eeg0), .eeg1(eeg1), .eeg2(eeg2), .eeg3(eeg3),
        .eeg4(eeg4), .eeg5(eeg5), .eeg6(eeg6), .eeg7(eeg7),
        .ref_sin(ref_sin), .ref_cos(ref_cos),
        .sample_valid(sample_valid),
        .num_samples(num_samples),
        .rho(rho),
        .done(done),
        .pass2_ready(pass2_ready)
    );

    always #5 clk = ~clk;

    reg signed [23:0] eeg_mem [0:3];
    reg signed [15:0] sin_mem [0:3];
    reg signed [15:0] cos_mem [0:3];
    integer i;
    reg pass2_seen;

    initial begin
        eeg_mem[0]=24'sd10; eeg_mem[1]=24'sd20; eeg_mem[2]=24'sd30; eeg_mem[3]=24'sd40;
        sin_mem[0]=16'sd5;  sin_mem[1]=16'sd10; sin_mem[2]=16'sd15; sin_mem[3]=16'sd20;
        cos_mem[0]=16'sd1;  cos_mem[1]=16'sd1;  cos_mem[2]=16'sd1;  cos_mem[3]=16'sd1;
    end

    // Catch 1-cycle pass2_ready pulse
    always @(posedge clk) begin
        if (reset)
            pass2_seen <= 0;
        else if (pass2_ready)
            pass2_seen <= 1;
    end

    task send_pass;
        input integer pass_id;
        begin
            $display("[%0t] TB: >>> Sending PASS %0d <<<", $time, pass_id);
            for (i = 0; i < 4; i = i + 1) begin
                @(negedge clk);
                eeg0 = eeg_mem[i];
                eeg1 = 0; eeg2 = 0; eeg3 = 0;
                eeg4 = 0; eeg5 = 0; eeg6 = 0; eeg7 = 0;
                ref_sin = sin_mem[i];
                ref_cos = cos_mem[i];
                sample_valid = 1;
                @(negedge clk);
                sample_valid = 0;
                repeat(2) @(posedge clk);
            end
            $display("[%0t] TB: <<< PASS %0d finished >>>", $time, pass_id);
        end
    endtask

    initial begin
        clk = 0;
        reset = 1;
        start = 0;
        sample_valid = 0;
        num_samples = 11'd4;
        eeg0=0; eeg1=0; eeg2=0; eeg3=0;
        eeg4=0; eeg5=0; eeg6=0; eeg7=0;
        ref_sin=0; ref_cos=0;
        pass2_seen = 0;

        repeat(20) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("=============================================");
        $display("  CCA Core MINIMAL (1 harmonic, 4 samples)");
        $display("=============================================");

        // Start core → it enters PASS1 after 1 cycle delay
        @(negedge clk);
        start = 1;
        @(negedge clk);
        start = 0;

        // Give START_DELAY + PASS1 a few clocks, then feed PASS1
        repeat(4) @(posedge clk);
        send_pass(1);

        // Wait for pass2_ready pulse (sticky flag)
        $display("[%0t] TB: Waiting for pass2_ready ...", $time);
        wait (pass2_seen == 1);
        $display("[%0t] TB: pass2_ready seen", $time);
        pass2_seen = 0;
        repeat(3) @(posedge clk);

        send_pass(2);

        $display("[%0t] TB: Waiting for done ...", $time);
        wait (done == 1);
        @(posedge clk);

        $display("=============================================");
        $display("  Final rho = %0d", rho);
        $display("  (expect NON-ZERO: eeg0 correlated with sin)");
        $display("=============================================");
        if (rho != 0)
            $display(">>> MINIMAL TEST PASSED <<<");
        else
            $display(">>> MINIMAL TEST FAILED (rho==0) <<<");
        $finish;
    end

    initial begin
        #2000000; // 2 ms safety
        $display("TIMEOUT - stuck. Check FSM log above.");
        $finish;
    end
endmodule