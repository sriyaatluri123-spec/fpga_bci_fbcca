`timescale 1ns / 1ps

module tb_golden_all_subjects;
    // =========================================================
    // CONFIG - full 35-subject run
    // =========================================================
    localparam SUBJECT_LO = 1;
    localparam SUBJECT_HI = 35;
    localparam DATA_ROOT  = "C:/bci_project/golden_ref_data";
    localparam MAX_BLK    = 6;
    localparam MAX_WIN    = 6;
    localparam MAX_TGT    = 40;

    // 0 = quiet (recommended overnight). 1 = print every ref
    localparam VERBOSE_REF = 0;

    // =========================================================
    // DUT
    // =========================================================
    reg clk, reset, start, sample_valid;
    reg signed [23:0] eeg0, eeg1, eeg2, eeg3, eeg4, eeg5, eeg6, eeg7;
    reg [10:0] num_samples;
    reg [5:0]  target_idx;

    wire signed [31:0] rho_final;
    wire done;
    wire need_pass1, need_pass2;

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

    // =========================================================
    // Storage / CSV
    // =========================================================
    reg signed [23:0] eeg_mem [0:7][0:1499];
    integer num_samps;
    integer fid, scan_ret, csv_fd;
    reg [8*512-1:0] fname;

    reg signed [31:0] rho_list [0:39];
    reg signed [31:0] best_rho;
    integer best_idx, predicted;

    integer subject, blk, win, true_tgt, t, i;
    integer c0,c1,c2,c3,c4,c5,c6,c7;
    integer correct_win, total_win;
    integer correct_subj, total_subj;
    integer correct_all, total_all;

    function integer win_samples;
        input integer w;
        begin
            case (w)
                1: win_samples = 250;
                2: win_samples = 500;
                3: win_samples = 750;
                4: win_samples = 1000;
                5: win_samples = 1250;
                6: win_samples = 1500;
                default: win_samples = 1000;
            endcase
        end
    endfunction

    // =========================================================
    // Load Txx.txt
    // =========================================================
    task load_target_file;
        input integer subj;
        input integer block;
        input integer window_s;
        input integer target_1based;
        input integer n_samp;
        integer n;
        begin
            $sformat(fname, "%0s/S%02d_B%0d_W%0ds/T%02d.txt",
                     DATA_ROOT, subj, block, window_s, target_1based);
            fid = $fopen(fname, "r");
            if (fid == 0) begin
                $display("ERROR: cannot open %0s", fname);
                $finish;
            end
            n = 0;
            begin : load_loop
                while (n < n_samp && !$feof(fid)) begin
                    scan_ret = $fscanf(fid, "%d %d %d %d %d %d %d %d\n",
                        c0,c1,c2,c3,c4,c5,c6,c7);
                    if (scan_ret != 8)
                        disable load_loop;
                    eeg_mem[0][n]=c0; eeg_mem[1][n]=c1;
                    eeg_mem[2][n]=c2; eeg_mem[3][n]=c3;
                    eeg_mem[4][n]=c4; eeg_mem[5][n]=c5;
                    eeg_mem[6][n]=c6; eeg_mem[7][n]=c7;
                    n = n + 1;
                end
            end
            $fclose(fid);
            if (n != n_samp) begin
                $display("ERROR: %0s got %0d, expected %0d", fname, n, n_samp);
                $finish;
            end
            num_samps = n_samp;
        end
    endtask

    task send_pass;
        begin
            for (i = 0; i < num_samps; i = i + 1) begin
                @(negedge clk);
                eeg0 = eeg_mem[0][i]; eeg1 = eeg_mem[1][i];
                eeg2 = eeg_mem[2][i]; eeg3 = eeg_mem[3][i];
                eeg4 = eeg_mem[4][i]; eeg5 = eeg_mem[5][i];
                eeg6 = eeg_mem[6][i]; eeg7 = eeg_mem[7][i];
                sample_valid = 1;
                @(posedge clk);
                @(negedge clk);
                sample_valid = 0;
            end
        end
    endtask

    task run_one_ref;
        input [5:0] tid;
        begin
            target_idx = tid;
            @(negedge clk);
            start = 1;
            @(posedge clk);
            @(negedge clk);
            start = 0;

            repeat (5) begin
                wait (need_pass1 == 1);
                repeat (3) @(posedge clk);
                send_pass();
                wait (need_pass2 == 1);
                repeat (2) @(posedge clk);
                send_pass();
            end

            wait (done == 1);
            @(posedge clk);
            rho_list[tid] = rho_final;
            if (VERBOSE_REF)
                $display("[%0t] ref %0d rho=%0d", $time, tid+1, rho_final);
            repeat (5) @(posedge clk);
        end
    endtask

    task classify_one;
        begin
            for (t = 0; t < 40; t = t + 1)
                run_one_ref(t[5:0]);

            best_rho = rho_list[0];
            best_idx = 0;
            for (t = 1; t < 40; t = t + 1) begin
                if (rho_list[t] > best_rho) begin
                    best_rho = rho_list[t];
                    best_idx = t;
                end
            end
            predicted = best_idx + 1;
        end
    endtask

    // =========================================================
    // Main - subjects 1..35 → one shared CSV
    // =========================================================
    initial begin
        clk = 0;
        reset = 1;
        start = 0;
        sample_valid = 0;
        num_samples = 11'd250;
        target_idx = 0;
        correct_all = 0;
        total_all = 0;

        // Single CSV updated live for all subjects
        csv_fd = $fopen("C:/bci_project/results_all_subjects.csv", "w");
        if (csv_fd == 0) begin
            $display("ERROR: cannot create results_all_subjects.csv");
            $finish;
        end
        $fwrite(csv_fd,
            "subject,block,window_s,n_samples,true_target,pred_target,best_rho,correct\n");
        $fflush(csv_fd);

        repeat (30) @(posedge clk);
        reset = 0;
        repeat (20) @(posedge clk);

        $display("==============================================");
        $display(" ALL SUBJECTS  S%0d .. S%0d", SUBJECT_LO, SUBJECT_HI);
        $display(" CSV → C:/bci_project/results_all_subjects.csv");
        $display("==============================================");

        for (subject = SUBJECT_LO; subject <= SUBJECT_HI; subject = subject + 1) begin
            correct_subj = 0;
            total_subj   = 0;

            $display("\n############## SUBJECT S%02d START ##############", subject);

            for (blk = 1; blk <= MAX_BLK; blk = blk + 1) begin
                for (win = 1; win <= MAX_WIN; win = win + 1) begin
                    num_samps   = win_samples(win);
                    num_samples = num_samps;
                    correct_win = 0;
                    total_win   = 0;

                    $display("\n===== S%02d B%0d W%0ds N=%0d =====",
                             subject, blk, win, num_samps);

                    for (true_tgt = 1; true_tgt <= MAX_TGT; true_tgt = true_tgt + 1) begin
                        load_target_file(subject, blk, win, true_tgt, num_samps);
                        classify_one();

                        total_win  = total_win  + 1;
                        total_subj = total_subj + 1;
                        total_all  = total_all  + 1;

                        if (predicted == true_tgt) begin
                            correct_win  = correct_win  + 1;
                            correct_subj = correct_subj + 1;
                            correct_all  = correct_all  + 1;
                        end

                        $display("========================================");
                        $display(" CLASSIFY  S%02d B%0d W%0ds", subject, blk, win);
                        $display(" true=%0d pred=%0d best_rho=%0d %s",
                                 true_tgt, predicted, best_rho,
                                 (predicted == true_tgt) ? "OK" : "X");
                        $display("========================================");

                        // Append + flush so Excel/copy stays current if sim stops
                        $fwrite(csv_fd, "%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d\n",
                                subject, blk, win, num_samps,
                                true_tgt, predicted, best_rho,
                                (predicted == true_tgt) ? 1 : 0);
                        $fflush(csv_fd);
                    end

                    $display(" Window S%02d B%0d W%0ds: %0d/%0d (%.1f%%)",
                             subject, blk, win, correct_win, total_win,
                             (total_win > 0) ? (100.0 * correct_win / total_win) : 0.0);
                end
            end

            $display(" SUBJECT S%02d DONE: %0d/%0d (%.1f%%)",
                     subject, correct_subj, total_subj,
                     (total_subj > 0) ? (100.0 * correct_subj / total_subj) : 0.0);
        end

        $fclose(csv_fd);
        $display("\n==============================================");
        $display(" ALL SUBJECTS DONE");
        $display(" Overall: %0d / %0d (%.1f%%)",
                 correct_all, total_all,
                 (total_all > 0) ? (100.0 * correct_all / total_all) : 0.0);
        $display(" CSV: C:/bci_project/results_all_subjects.csv");
        $display("==============================================");
        $finish;
    end

endmodule