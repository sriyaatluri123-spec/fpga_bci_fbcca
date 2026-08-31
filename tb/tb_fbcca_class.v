`timescale 1ns / 1ps
module tb_fbcca_class;
    reg clk, reset, start, wr_en;
    reg [10:0] wr_addr, num_samples;
    reg signed [23:0] wr0,wr1,wr2,wr3,wr4,wr5,wr6,wr7;
    reg [5:0] n_targets;
    wire [5:0] pred_idx;
    wire signed [31:0] rho_max;
    wire done;
    fbcca_class_top dut (
        .clk(clk), .reset(reset),
        .wr_en(wr_en), .wr_addr(wr_addr),
        .wr0(wr0), .wr1(wr1), .wr2(wr2), .wr3(wr3),
        .wr4(wr4), .wr5(wr5), .wr6(wr6), .wr7(wr7),
        .num_samples(num_samples), .start(start), .n_targets(n_targets),
        .pred_idx(pred_idx), .rho_max(rho_max), .done(done)
    );
    always #5 clk = ~clk;
    integer n;
    real th;
    initial begin
        clk=0; reset=1; start=0; wr_en=0; wr_addr=0;
        num_samples = 11'd1000;   // 4.0 s at 250 Hz
        n_targets   = 6'd3;
        wr0=0; wr1=0; wr2=0; wr3=0; wr4=0; wr5=0; wr6=0; wr7=0;
        repeat(10) @(posedge clk);
        reset=0;
        $display("=============================================");
        $display(" FBCCA CLASS  4.0 s  8 Hz EEG vs tgt 0/1/2");
        $display(" N=1000  fs=250  expect pred=0");
        $display("=============================================");
        for (n=0; n<1000; n=n+1) begin
            th = 6.28318530718 * 8.0 * n / 250.0;
            @(negedge clk);
            wr_addr = n[10:0];
            wr0 = $rtoi(10000.0 * $sin(th));
            wr1=wr0; wr2=wr0; wr3=wr0;
            wr4=wr0; wr5=wr0; wr6=wr0; wr7=wr0;
            wr_en=1;
            @(negedge clk);
            wr_en=0;
        end
        $display("[%0t] 1000 samples loaded", $time);
        @(negedge clk); start=1;
        @(negedge clk); start=0;
        wait(done);
        @(posedge clk);
        $display("=============================================");
        $display(" tgt0/1/2 rhos printed above as CLASS target k rho");
        $display(" pred_idx=%0d  rho_max=%0d", pred_idx, rho_max);
        if (pred_idx==0 && rho_max!=0)
            $display(">>> CLASS PASS  8 Hz <<<");
        else
            $display(">>> CLASS FAIL <<<");
        $display("=============================================");
        #20 $finish;
    end
endmodule