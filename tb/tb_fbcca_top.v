`timescale 1ns / 1ps
module tb_fbcca_top;
    reg clk, reset, start, sample_valid;
    reg signed [23:0] eeg0,eeg1,eeg2,eeg3,eeg4,eeg5,eeg6,eeg7;
    reg [10:0] num_samples;
    reg signed [15:0] sin_h1,cos_h1,sin_h2,cos_h2,sin_h3,cos_h3;
    reg signed [15:0] sin_h4,cos_h4,sin_h5,cos_h5;
    wire signed [31:0] rho_fb;
    wire done, need_pass1, need_pass2;

    fbcca_top dut (
        .clk(clk),.reset(reset),.start(start),
        .eeg0(eeg0),.eeg1(eeg1),.eeg2(eeg2),.eeg3(eeg3),
        .eeg4(eeg4),.eeg5(eeg5),.eeg6(eeg6),.eeg7(eeg7),
        .sample_valid(sample_valid),.num_samples(num_samples),
        .sin_h1(sin_h1),.cos_h1(cos_h1),.sin_h2(sin_h2),.cos_h2(cos_h2),
        .sin_h3(sin_h3),.cos_h3(cos_h3),.sin_h4(sin_h4),.cos_h4(cos_h4),
        .sin_h5(sin_h5),.cos_h5(cos_h5),
        .rho_fb(rho_fb),.done(done),
        .need_pass1(need_pass1),.need_pass2(need_pass2)
    );

    always #5 clk = ~clk;

    integer i, idx, nsend, band, h;
    reg signed [23:0] eeg_lut [0:24];
    reg signed [15:0] sin_lut [0:24];
    reg signed [15:0] cos_lut [0:24];

    task send_pass;
        begin
            for (i = 0; i < 50; i = i + 1) begin
                idx = i % 25;
                @(posedge clk);
                eeg0<=eeg_lut[idx]; eeg1<=eeg_lut[idx]; eeg2<=eeg_lut[idx]; eeg3<=eeg_lut[idx];
                eeg4<=eeg_lut[idx]; eeg5<=eeg_lut[idx]; eeg6<=eeg_lut[idx]; eeg7<=eeg_lut[idx];
                sin_h1<=sin_lut[idx]; cos_h1<=cos_lut[idx];
                sin_h2<=0; cos_h2<=16'sd1024;
                sin_h3<=0; cos_h3<=16'sd1024;
                sin_h4<=0; cos_h4<=16'sd1024;
                sin_h5<=0; cos_h5<=16'sd1024;
                sample_valid <= 1;
            end
            @(posedge clk);
            sample_valid <= 0;
            nsend = nsend + 1;
            $display("[%0t] sent pass nsend=%0d", $time, nsend);
        end
    endtask

    initial begin
        eeg_lut[0]=0;      eeg_lut[1]=2487;   eeg_lut[2]=4818;   eeg_lut[3]=6845;
        eeg_lut[4]=8443;   eeg_lut[5]=9511;   eeg_lut[6]=9980;   eeg_lut[7]=9823;
        eeg_lut[8]=9048;   eeg_lut[9]=7705;   eeg_lut[10]=5878;  eeg_lut[11]=3681;
        eeg_lut[12]=1253;  eeg_lut[13]=-1253; eeg_lut[14]=-3681; eeg_lut[15]=-5878;
        eeg_lut[16]=-7705; eeg_lut[17]=-9048; eeg_lut[18]=-9823; eeg_lut[19]=-9980;
        eeg_lut[20]=-9511; eeg_lut[21]=-8443; eeg_lut[22]=-6845; eeg_lut[23]=-4818;
        eeg_lut[24]=-2487;
        sin_lut[0]=0;      cos_lut[0]=1024;
        sin_lut[1]=8149;   cos_lut[1]=31738;
        sin_lut[2]=15786;  cos_lut[2]=28714;
        sin_lut[3]=22431;  cos_lut[3]=23886;
        sin_lut[4]=27666;  cos_lut[4]=17557;
        sin_lut[5]=31163;  cos_lut[5]=10126;
        sin_lut[6]=32702;  cos_lut[6]=2057;
        sin_lut[7]=32187;  cos_lut[7]=-6140;
        sin_lut[8]=29648;  cos_lut[8]=-13952;
        sin_lut[9]=25247;  cos_lut[9]=-20886;
        sin_lut[10]=19260; cos_lut[10]=-26509;
        sin_lut[11]=12062; cos_lut[11]=-30466;
        sin_lut[12]=4107;  cos_lut[12]=-32509;
        sin_lut[13]=-4107; cos_lut[13]=-32509;
        sin_lut[14]=-12062;cos_lut[14]=-30466;
        sin_lut[15]=-19260;cos_lut[15]=-26509;
        sin_lut[16]=-25247;cos_lut[16]=-20886;
        sin_lut[17]=-29648;cos_lut[17]=-13952;
        sin_lut[18]=-32187;cos_lut[18]=-6140;
        sin_lut[19]=-32702;cos_lut[19]=2057;
        sin_lut[20]=-31163;cos_lut[20]=10126;
        sin_lut[21]=-27666;cos_lut[21]=17557;
        sin_lut[22]=-22431;cos_lut[22]=23886;
        sin_lut[23]=-15786;cos_lut[23]=28714;
        sin_lut[24]=-8149; cos_lut[24]=31738;

        clk=0; reset=1; start=0; sample_valid=0; num_samples=11'd50; nsend=0;
        eeg0=0;eeg1=0;eeg2=0;eeg3=0;eeg4=0;eeg5=0;eeg6=0;eeg7=0;
        sin_h1=0;cos_h1=0;sin_h2=0;cos_h2=0;sin_h3=0;cos_h3=0;
        sin_h4=0;cos_h4=0;sin_h5=0;cos_h5=0;
        repeat(20) @(posedge clk);
        reset=0;
        repeat(5) @(posedge clk);

        $display("=============================================");
        $display(" FBCCA TOP  5 bands x 5 harm x 2 passes");
        $display("=============================================");
        @(posedge clk); start=1;
        @(posedge clk); start=0;

        for (band = 0; band < 5; band = band + 1) begin
            $display("[%0t] TB waiting band %0d", $time, band);
            for (h = 0; h < 5; h = h + 1) begin
                wait (need_pass1 == 1);
                @(posedge clk);
                $display("[%0t] band=%0d harm=%0d PASS1", $time, band, h);
                send_pass();
                wait (need_pass2 == 1);
                @(posedge clk);
                $display("[%0t] band=%0d harm=%0d PASS2", $time, band, h);
                send_pass();
            end
        end
        wait (done == 1);
        @(posedge clk);
        $display("=============================================");
        $display(" nsend=%0d (expect 50)", nsend);
        $display(" rho_fb=%0d", rho_fb);
        if (rho_fb != 0) $display(">>> PASS  nonzero FBCCA rho <<<");
        else             $display(">>> FAIL  rho still 0 <<<");
        $display("=============================================");
        #20 $finish;
    end
endmodule