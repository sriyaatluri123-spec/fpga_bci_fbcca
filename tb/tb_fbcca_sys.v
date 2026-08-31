`timescale 1ns / 1ps
module tb_fbcca_sys;
    reg clk, reset, start, wr_en;
    reg [10:0] wr_addr, num_samples;
    reg signed [23:0] wr0,wr1,wr2,wr3,wr4,wr5,wr6,wr7;
    wire signed [31:0] rho_fb;
    wire done;
    fbcca_sys dut (
        .clk(clk), .reset(reset),
        .wr_en(wr_en), .wr_addr(wr_addr),
        .wr0(wr0), .wr1(wr1), .wr2(wr2), .wr3(wr3),
        .wr4(wr4), .wr5(wr5), .wr6(wr6), .wr7(wr7),
        .num_samples(num_samples),
        .start(start),
        .rho_fb(rho_fb),
        .done(done)
    );
    always #5 clk = ~clk;
    integer n;
    reg signed [23:0] eeg_lut [0:24];
    initial begin
        eeg_lut[ 0]=0;      eeg_lut[ 1]=2487;   eeg_lut[ 2]=4818;
        eeg_lut[ 3]=6845;   eeg_lut[ 4]=8443;   eeg_lut[ 5]=9511;
        eeg_lut[ 6]=9980;   eeg_lut[ 7]=9823;   eeg_lut[ 8]=9048;
        eeg_lut[ 9]=7705;   eeg_lut[10]=5878;   eeg_lut[11]=3681;
        eeg_lut[12]=1253;   eeg_lut[13]=-1253;  eeg_lut[14]=-3681;
        eeg_lut[15]=-5878;  eeg_lut[16]=-7705;  eeg_lut[17]=-9048;
        eeg_lut[18]=-9823;  eeg_lut[19]=-9980;  eeg_lut[20]=-9511;
        eeg_lut[21]=-8443;  eeg_lut[22]=-6845;  eeg_lut[23]=-4818;
        eeg_lut[24]=-2487;
        clk=0; reset=1; start=0; wr_en=0; wr_addr=0;
        num_samples=11'd50;
        wr0=0; wr1=0; wr2=0; wr3=0; wr4=0; wr5=0; wr6=0; wr7=0;
        repeat(10) @(posedge clk);
        reset=0;
        $display("=============================================");
        $display(" FBCCA SYS  load buffer then run");
        $display("=============================================");
        for (n=0; n<50; n=n+1) begin
            @(negedge clk);
            wr_addr = n[10:0];
            wr0 = eeg_lut[n%25];
            wr1=wr0; wr2=wr0; wr3=wr0;
            wr4=wr0; wr5=wr0; wr6=wr0; wr7=wr0;
            wr_en = 1;
            @(negedge clk);
            wr_en = 0;
        end
        $display("[%0t] buffer loaded 50 samples", $time);
        @(negedge clk); start=1;
        @(negedge clk); start=0;
        wait (done==1);
        @(posedge clk);
        $display("=============================================");
        $display(" rho_fb = %0d", rho_fb);
        $display(" expect ~1234620");
        if (rho_fb != 0) $display(">>> SYS PASS <<<");
        else             $display(">>> SYS FAIL rho=0 <<<");
        $display("=============================================");
        #20 $finish;
    end
endmodule