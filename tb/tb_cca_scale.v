`timescale 1ns / 1ps
module tb_cca_scale_sweep;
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
        .wr0(wr0),.wr1(wr1),.wr2(wr2),.wr3(wr3),
        .wr4(wr4),.wr5(wr5),.wr6(wr6),.wr7(wr7),
        .num_samples(num_samples), .start(start), .n_targets(n_targets),
        .pred_idx(pred_idx), .rho_max(rho_max), .done(done)
    );

    always #5 clk = ~clk;

    localparam integer FS = 250;
    integer N;
    integer csv, fd, n, k, nrd, tmp, pass_n, fail_n, miss_n;
    integer sub, blk, win, tgt, exp_i;
    reg [1023:0] fname;
    reg signed [23:0] raw [0:16383];

    initial begin
        clk=0; reset=1; start=0; wr_en=0; wr_addr=0;
        n_targets = 6'd40;
        wr0=0;wr1=0;wr2=0;wr3=0;wr4=0;wr5=0;wr6=0;wr7=0;
        pass_n=0; fail_n=0; miss_n=0;
        repeat(10) @(posedge clk);
        reset=0;

        csv = $fopen("C:/bci_project/golden_ref_data/fbccaf_results.csv", "w");
        $fwrite(csv, "subject,block,window_s,target,exp_idx,pred_idx,rho_max,pass\n");

        for (sub = 1; sub <= 35; sub = sub + 1)
        for (blk = 1; blk <= 6; blk = blk + 1)
        for (win = 1; win <= 6; win = win + 1)
        for (tgt = 1; tgt <= 40; tgt = tgt + 1) begin
            N = win * FS;
            num_samples = N[10:0];
            $sformat(fname,
                "C:/bci_project/golden_ref_data/S%02d_B%0d_W%0ds/T%02d.txt",
                sub, blk, win, tgt);
            fd = $fopen(fname, "r");
            if (!fd) begin
                $display("MISSING %s", fname);
                $fwrite(csv, "%0d,%0d,%0d,%0d,%0d,-1,0,MISS\n",
                        sub, blk, win, tgt, tgt-1);
                miss_n = miss_n + 1;
            end else begin
                nrd=0;
                while (!$feof(fd) && nrd < (N*8)) begin
                    tmp = $fscanf(fd, "%h\n", raw[nrd]);
                    if (tmp==1) nrd = nrd + 1;
                    else tmp = $fgetc(fd);
                end
                $fclose(fd);
                if (nrd < (N*8)) begin
                    $display("SHORT %s words=%0d need=%0d", fname, nrd, N*8);
                    $fwrite(csv, "%0d,%0d,%0d,%0d,%0d,-1,0,SHORT\n",
                            sub, blk, win, tgt, tgt-1);
                    miss_n = miss_n + 1;
                end else begin
                    for (n = 0; n < N; n = n + 1) begin
                        @(negedge clk);
                        wr_addr = n[10:0];
                        k = n*8;
                        wr0=raw[k+0]; wr1=raw[k+1]; wr2=raw[k+2]; wr3=raw[k+3];
                        wr4=raw[k+4]; wr5=raw[k+5]; wr6=raw[k+6]; wr7=raw[k+7];
                        wr_en=1;
                        @(negedge clk);
                        wr_en=0;
                    end
                    @(negedge clk); start=1;
                    @(negedge clk); start=0;
                    wait(done);
                    @(posedge clk);
                    exp_i = tgt - 1;
                    $display("S%02d B%0d W%0ds T%02d pred=%0d exp=%0d rho=%0d %s",
                             sub, blk, win, tgt, pred_idx, exp_i, rho_max,
                             (pred_idx==exp_i[5:0]) ? "PASS" : "FAIL");
                    $fwrite(csv, "%0d,%0d,%0d,%0d,%0d,%0d,%0d,%s\n",
                            sub, blk, win, tgt, exp_i, pred_idx, rho_max,
                            (pred_idx==exp_i[5:0]) ? "PASS" : "FAIL");
                    $fflush(csv);
                    if (pred_idx==exp_i[5:0]) pass_n = pass_n + 1;
                    else fail_n = fail_n + 1;
                end
            end
        end

        $fwrite(csv, "\n# pass=%0d fail=%0d miss=%0d acc=%.2f%%\n",
                pass_n, fail_n, miss_n,
                (pass_n+fail_n)==0 ? 0.0 : (100.0*pass_n)/(pass_n+fail_n));
        $fclose(csv);
        $display("=============================================");
        $display(" pass=%0d fail=%0d miss=%0d", pass_n, fail_n, miss_n);
        $display(" wrote C:/bci_project/golden_ref_data/fbccaf_results.csv");
        $display("=============================================");
        #20 $finish;
    end
endmodule