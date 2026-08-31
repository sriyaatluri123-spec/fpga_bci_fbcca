`timescale 1ns / 1ps
module tb_fbcca_all_s_b_w4s;
    localparam FS      = 250;
    localparam NSAMP   = 1000;
    localparam NTGT    = 40;
    localparam S_FIRST = 1;
    localparam S_LAST  = 35;
    localparam B_FIRST = 1;
    localparam B_LAST  = 6;
    localparam T_FIRST = 1;
    localparam T_LAST  = 40;
    localparam real REF_AMP = 1024.0;
    localparam real PI = 3.141592653589793;

    reg clk, reset, start, sample_valid;
    reg signed [23:0] eeg0,eeg1,eeg2,eeg3,eeg4,eeg5,eeg6,eeg7;
    reg [10:0] num_samples;
    reg signed [15:0] sin_h1,cos_h1,sin_h2,cos_h2,sin_h3,cos_h3;
    reg signed [15:0] sin_h4,cos_h4,sin_h5,cos_h5;
    wire signed [31:0] rho_fb;
    wire done, need_pass1, need_pass2;

    fbcca_top dut (
        .clk(clk), .reset(reset), .start(start),
        .eeg0(eeg0),.eeg1(eeg1),.eeg2(eeg2),.eeg3(eeg3),
        .eeg4(eeg4),.eeg5(eeg5),.eeg6(eeg6),.eeg7(eeg7),
        .sample_valid(sample_valid), .num_samples(num_samples),
        .sin_h1(sin_h1),.cos_h1(cos_h1),
        .sin_h2(sin_h2),.cos_h2(cos_h2),
        .sin_h3(sin_h3),.cos_h3(cos_h3),
        .sin_h4(sin_h4),.cos_h4(cos_h4),
        .sin_h5(sin_h5),.cos_h5(cos_h5),
        .rho_fb(rho_fb), .done(done),
        .need_pass1(need_pass1), .need_pass2(need_pass2)
    );

    always #5 clk = ~clk;

    real freq_hz [0:39];
    real phase_rad [0:39];
    integer k;
    initial begin
        for (k = 0; k < 8; k = k + 1) begin
            freq_hz[k]    = 8.0 + k;
            freq_hz[k+8]  = 8.2 + k;
            freq_hz[k+16] = 8.4 + k;
            freq_hz[k+24] = 8.6 + k;
            freq_hz[k+32] = 8.8 + k;
        end
        for (k = 0; k < 40; k = k + 1)
            phase_rad[k] = (k % 4) * (PI / 2.0);
    end

    reg signed [23:0] eeg_mem [0:7][0:NSAMP-1];
    integer nread, i, tgt, best_tgt, trial, exp_tgt, band, h;
    integer subj, blk, npass, nfail, nskip;
    integer fd, csv, r, s0,s1,s2,s3,s4,s5,s6,s7;
    real ang, s, c;
    reg signed [31:0] rho_best, rho_now;
    reg [8*256-1:0] fname;
    integer load_ok;

    task load_trial;
        input integer sj, bl, tr;
        begin
            load_ok = 0;
            $sformat(fname,
                "C:/bci_project/golden_ref_data/S%02d_B%0d_W4s/T%02d.txt",
                sj, bl, tr);
            fd = $fopen(fname, "r");
            if (fd == 0) disable load_trial;
            nread = 0;
            while (nread < NSAMP) begin
                r = $fscanf(fd, "%d %d %d %d %d %d %d %d\n",
                            s0,s1,s2,s3,s4,s5,s6,s7);
                if (r != 8) begin
                    $fclose(fd);
                    disable load_trial;
                end
                eeg_mem[0][nread]=s0; eeg_mem[1][nread]=s1;
                eeg_mem[2][nread]=s2; eeg_mem[3][nread]=s3;
                eeg_mem[4][nread]=s4; eeg_mem[5][nread]=s5;
                eeg_mem[6][nread]=s6; eeg_mem[7][nread]=s7;
                nread = nread + 1;
            end
            $fclose(fd);
            load_ok = 1;
        end
    endtask

    task set_refs;
        input integer tgt_i;
        input integer idx;
        begin
            ang = 2.0*PI*freq_hz[tgt_i]*(idx*1.0)/FS + phase_rad[tgt_i];
            s = $sin(ang);     c = $cos(ang);
            sin_h1 = $rtoi(s * REF_AMP); cos_h1 = $rtoi(c * REF_AMP);
            s = $sin(2.0*ang); c = $cos(2.0*ang);
            sin_h2 = $rtoi(s * REF_AMP); cos_h2 = $rtoi(c * REF_AMP);
            s = $sin(3.0*ang); c = $cos(3.0*ang);
            sin_h3 = $rtoi(s * REF_AMP); cos_h3 = $rtoi(c * REF_AMP);
            s = $sin(4.0*ang); c = $cos(4.0*ang);
            sin_h4 = $rtoi(s * REF_AMP); cos_h4 = $rtoi(c * REF_AMP);
            s = $sin(5.0*ang); c = $cos(5.0*ang);
            sin_h5 = $rtoi(s * REF_AMP); cos_h5 = $rtoi(c * REF_AMP);
        end
    endtask

    task send_pass;
        input integer tgt_i;
        begin
            for (i = 0; i < NSAMP; i = i + 1) begin
                @(posedge clk);
                eeg0 <= eeg_mem[0][i]; eeg1 <= eeg_mem[1][i];
                eeg2 <= eeg_mem[2][i]; eeg3 <= eeg_mem[3][i];
                eeg4 <= eeg_mem[4][i]; eeg5 <= eeg_mem[5][i];
                eeg6 <= eeg_mem[6][i]; eeg7 <= eeg_mem[7][i];
                set_refs(tgt_i, i);
                sample_valid <= 1;
            end
            @(posedge clk);
            sample_valid <= 0;
        end
    endtask

    task run_one_target;
        input integer tgt_i;
        begin
            @(posedge clk); start <= 1;
            @(posedge clk); start <= 0;
            for (band = 0; band < 5; band = band + 1)
                for (h = 0; h < 5; h = h + 1) begin
                    wait (need_pass1 == 1);
                    @(posedge clk);
                    send_pass(tgt_i);
                    wait (need_pass2 == 1);
                    @(posedge clk);
                    send_pass(tgt_i);
                end
            wait (done == 1);
            @(posedge clk);
            rho_now = rho_fb;
        end
    endtask

    initial begin
        clk=0; reset=1; start=0; sample_valid=0;
        num_samples = NSAMP;
        eeg0=0;eeg1=0;eeg2=0;eeg3=0;eeg4=0;eeg5=0;eeg6=0;eeg7=0;
        sin_h1=0;cos_h1=0;sin_h2=0;cos_h2=0;sin_h3=0;cos_h3=0;
        sin_h4=0;cos_h4=0;sin_h5=0;cos_h5=0;
        npass=0; nfail=0; nskip=0;
        repeat(20) @(posedge clk);
        reset=0;
        repeat(10) @(posedge clk);

        csv = $fopen("C:/bci_project/golden_ref_data/fbcca_all_W4s.csv", "w");
        $fwrite(csv, "subject,block,trial,exp,pred,rho,result,pass_cum,fail_cum\n");

        for (subj = S_FIRST; subj <= S_LAST; subj = subj + 1)
        for (blk  = B_FIRST; blk  <= B_LAST; blk  = blk  + 1)
        for (trial = T_FIRST; trial <= T_LAST; trial = trial + 1) begin
            load_trial(subj, blk, trial);
            if (!load_ok) begin
                nskip = nskip + 1;
            end else begin
                exp_tgt = trial - 1;
                rho_best = -32'sd2147483647;
                best_tgt = 0;
                for (tgt = 0; tgt < NTGT; tgt = tgt + 1) begin
                    run_one_target(tgt);
                    if (rho_now > rho_best) begin
                        rho_best = rho_now;
                        best_tgt = tgt;
                    end
                end
                if (best_tgt == exp_tgt) begin
                    npass = npass + 1;
                    $fwrite(csv, "%0d,%0d,%0d,%0d,%0d,%0d,PASS,%0d,%0d\n",
                            subj, blk, trial, exp_tgt, best_tgt, rho_best, npass, nfail);
                    $display("S%02d B%0d T%02d pred=%0d PASS %0d/%0d",
                             subj, blk, trial, best_tgt, npass, npass+nfail);
                end else begin
                    nfail = nfail + 1;
                    $fwrite(csv, "%0d,%0d,%0d,%0d,%0d,%0d,FAIL,%0d,%0d\n",
                            subj, blk, trial, exp_tgt, best_tgt, rho_best, npass, nfail);
                    $display("S%02d B%0d T%02d exp=%0d pred=%0d FAIL %0d/%0d",
                             subj, blk, trial, exp_tgt, best_tgt, npass, npass+nfail);
                end
                $fflush(csv);
            end
        end

        $fwrite(csv, "# DONE pass=%0d fail=%0d skip=%0d\n", npass, nfail, nskip);
        $fclose(csv);
        $display("DONE pass=%0d fail=%0d skip=%0d", npass, nfail, nskip);
        $display("CSV C:/bci_project/golden_ref_data/fbcca_all_W4s.csv");
        $finish;
    end
endmodule