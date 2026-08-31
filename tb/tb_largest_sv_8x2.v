`timescale 1ns / 1ps
module tb_largest_sv_8x2;
    reg clk, reset, start;
    reg signed [31:0] m0_0, m1_0, m2_0, m3_0, m4_0, m5_0, m6_0, m7_0;
    reg signed [31:0] m0_1, m1_1, m2_1, m3_1, m4_1, m5_1, m6_1, m7_1;
    wire signed [31:0] sigma;
    wire done;

    largest_sv_8x2 dut (
        .clk(clk), .reset(reset), .start(start),
        .m0_0(m0_0), .m1_0(m1_0), .m2_0(m2_0), .m3_0(m3_0),
        .m4_0(m4_0), .m5_0(m5_0), .m6_0(m6_0), .m7_0(m7_0),
        .m0_1(m0_1), .m1_1(m1_1), .m2_1(m2_1), .m3_1(m3_1),
        .m4_1(m4_1), .m5_1(m5_1), .m6_1(m6_1), .m7_1(m7_1),
        .sigma_max(sigma), .done(done)
    );

    always #5 clk = ~clk;

    task run_sv;
        begin
            start = 1; @(posedge clk); start = 0;
            wait(done); @(posedge clk);
        end
    endtask

    initial begin
        clk=0; reset=1; start=0;
        m0_0=0;m1_0=0;m2_0=0;m3_0=0;m4_0=0;m5_0=0;m6_0=0;m7_0=0;
        m0_1=0;m1_1=0;m2_1=0;m3_1=0;m4_1=0;m5_1=0;m6_1=0;m7_1=0;
        repeat(10) @(posedge clk);
        reset=0;
        repeat(5) @(posedge clk);

        // T1: one column, ||M|| = 100 after >>>12
        m0_0 = 32'sd100 <<< 12;
        run_sv();
        $display("T1 sigma=%0d (expect 100)", sigma);

        // T2: two equal columns
        m0_1 = 32'sd100 <<< 12;
        run_sv();
        $display("T2 sigma=%0d (expect 141)", sigma);

        // T3: zero
        m0_0=0; m0_1=0;
        run_sv();
        $display("T3 sigma=%0d (expect 0)", sigma);

        if (sigma==0)
            $display(">>> look at T1 T2 lines above");
        #50 $finish;
    end
endmodule