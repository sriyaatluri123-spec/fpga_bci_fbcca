`timescale 1ns / 1ps
module tb_cca_sine;
    reg clk, reset, start, sample_valid;
    reg [10:0] num_samples;
    reg signed [23:0] eeg0,eeg1,eeg2,eeg3,eeg4,eeg5,eeg6,eeg7;
    reg signed [15:0] ref_sin, ref_cos;
    wire signed [31:0] rho;
    wire done, pass2_ready;
wire [31:0] sxy_score;
    cca_core dut (
        .clk(clk), .reset(reset), .start(start),
        .eeg0(eeg0), .eeg1(eeg1), .eeg2(eeg2), .eeg3(eeg3),
        .eeg4(eeg4), .eeg5(eeg5), .eeg6(eeg6), .eeg7(eeg7),
        .ref_sin(ref_sin), .ref_cos(ref_cos),
        .sample_valid(sample_valid),
        .num_samples(num_samples),.sxy_score(sxy_score),
        .rho(rho), .done(done), .pass2_ready(pass2_ready)
    );

    always #5 clk = ~clk;

    reg signed [15:0] s112 [0:15];
    reg signed [15:0] c112 [0:15];
    reg signed [15:0] s104 [0:15];
    integer k;
    integer rho_match, rho_miss;

    initial begin
        s112[ 0]=    0; c112[ 0]=32767;
        s112[ 1]= 9106; c112[ 1]=31476;
        s112[ 2]=17684; c112[ 2]=27600;
        s112[ 3]=24966; c112[ 3]=21235;
        s112[ 4]=30316; c112[ 4]=12400;
        s112[ 5]=32727; c112[ 5]= 1610;
        s112[ 6]=31880; c112[ 6]=-9240;
        s112[ 7]=27880; c112[ 7]=-19400;
        s112[ 8]=21200; c112[ 8]=-25000;
        s112[ 9]=12400; c112[ 9]=-30316;
        s112[10]= 1610; c112[10]=-32727;
        s112[11]=-9240; c112[11]=-31880;
        s112[12]=-19400; c112[12]=-27880;
        s112[13]=-25000; c112[13]=-21200;
        s112[14]=-30316; c112[14]=-12400;
        s112[15]=-32727; c112[15]= -1610;
        s104[ 0]=    0;
        s104[ 1]= 8472;
        s104[ 2]=16500;
        s104[ 3]=23500;
        s104[ 4]=29000;
        s104[ 5]=32500;
        s104[ 6]=32600;
        s104[ 7]=29200;
        s104[ 8]=23800;
        s104[ 9]=16800;
        s104[10]= 8800;
        s104[11]=    0;
        s104[12]=-8800;
        s104[13]=-16800;
        s104[14]=-23800;
        s104[15]=-29200;
    end

    task send_pass;
        input integer miss;
        begin
            for (k=0; k<16; k=k+1) begin
                 if (miss==0)
                    eeg0 = {{8{s112[k][15]}}, s112[k]};
                else
                    eeg0 = {{8{s104[k][15]}}, s104[k]};
                eeg1 = eeg0 + 24'sd800;
                eeg2 = eeg0 - 24'sd600;
                eeg3 = eeg0 + 24'sd1500;
                eeg4 = eeg0 - 24'sd1100;
                eeg5 = eeg0 + 24'sd400;
                eeg6 = eeg0 - 24'sd1700;
                eeg7 = eeg0 + 24'sd2000;
                ref_sin = s112[k];
                ref_cos = c112[k];
                sample_valid = 1;
                @(posedge clk);
                sample_valid = 0;
                @(posedge clk);
            end
        end
    endtask

    task run_one;
        input integer miss;
        begin
            start = 1; @(posedge clk); start = 0;
            repeat(3) @(posedge clk);
            send_pass(miss);
            if (pass2_ready !== 1'b1) wait (pass2_ready == 1'b1);
            @(posedge clk);
            send_pass(miss);
            if (done !== 1'b1) wait (done == 1'b1);
            @(posedge clk);
            $display("rho=%0d sxy_score=%0d", rho, sxy_score);
        end
        
    endtask

    initial begin
        clk=0; reset=1; start=0; sample_valid=0;
        num_samples = 11'd16;
        eeg0=0;eeg1=0;eeg2=0;eeg3=0;eeg4=0;eeg5=0;eeg6=0;eeg7=0;
        ref_sin=0; ref_cos=0;
        repeat(10) @(posedge clk);
        reset=0;
        repeat(5) @(posedge clk);

        $display("=== CCA MATCH 11.2 vs 11.2 ===");
        run_one(0);
        rho_match = rho;
        $display("rho_match = %0d", rho_match);

        reset=1; @(posedge clk); reset=0; repeat(5) @(posedge clk);

        $display("=== CCA MISS 10.4 vs 11.2 ===");
        run_one(1);
        rho_miss = rho;
        $display("rho_miss  = %0d", rho_miss);

        if (rho_match > rho_miss) $display(">>> CCA SINE TEST PASS");
        else                      $display(">>> CCA SINE TEST FAIL");
        #50 $finish;
    end
endmodule