`timescale 1ns / 1ps
module tb_fbcca_golden;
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

    localparam integer SUBJ_LO = 1, SUBJ_HI = 35;
    localparam integer BLK_LO  = 1, BLK_HI  = 6;
    localparam integer WIN_LO  = 1, WIN_HI  = 6;
    localparam integer TR_LO   = 1, TR_HI   = 40;

    integer subj, blk, win, tr, n, k, fd, csv, nrd, npass, nfail, nskip, N, tmp;
    integer tot;
    reg [1023:0] fname;
    reg signed [23:0] raw [0:16383];

    initial begin
        clk=0; reset=1; start=0; wr_en=0; wr_addr=0;
        num_samples=11'd250; n_targets=6'd40;
        wr0=0;wr1=0;wr2=0;wr3=0;wr4=0;wr5=0;wr6=0;wr7=0;
        npass=0; nfail=0; nskip=0; tot=0;
        csv = $fopen("C:/bci_project/results/fbcca_golden.csv", "w");
        if (!csv) csv = $fopen("fbcca_golden.csv", "w");
        $fwrite(csv, "subject,block,window_s,trial,N,pred,expected,rho_max,pass\n");
        repeat(10) @(posedge clk);
        reset=0;
        $display("=============================================");
        $display(" FBCCA GOLDEN  CSV + all S/B/W/T");
        $display("=============================================");

        for (subj=SUBJ_LO; subj<=SUBJ_HI; subj=subj+1)
        for (blk=BLK_LO;  blk<=BLK_HI;  blk=blk+1)
        for (win=WIN_LO;  win<=WIN_HI;  win=win+1)
        for (tr=TR_LO;    tr<=TR_HI;    tr=tr+1) begin
            N = win * 250;
            nrd = 0;
            $sformat(fname,
                "C:/bci_project/golden_ref_data/S%02d_B%0d_W%0ds/T%02d.txt",
                subj, blk, win, tr);
            fd = $fopen(fname, "r");
            if (!fd) begin
                $display("MISSING %s", fname);
                nskip = nskip + 1;
            end else begin
                while (!$feof(fd) && (nrd < N*8)) begin
                    tmp = $fscanf(fd, "%h\n", raw[nrd]);
                    if (tmp == 1) nrd = nrd + 1;
                    else tmp = $fgetc(fd);
                end
                $fclose(fd);
                if (nrd < N*8) begin
                    $display("SHORT %s words=%0d expect=%0d", fname, nrd, N*8);
                    nskip = nskip + 1;
                end else begin
                    tot = tot + 1;
                    $display("--- S%02d B%0d W%0ds T%02d N=%0d ---", subj,blk,win,tr,N);
                    num_samples = N[10:0];
                    n_targets   = 6'd40;
                    for (n=0; n<N; n=n+1) begin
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
                    if (pred_idx == (tr-1)) begin
                        npass = npass + 1;
                        $display("PASS S%02d B%0d W%0ds T%02d pred=%0d rho=%0d",
                                 subj,blk,win,tr,pred_idx,rho_max);
                        $fwrite(csv, "%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,1\n",
                                subj,blk,win,tr,N,pred_idx,tr-1,rho_max);
                    end else begin
                        nfail = nfail + 1;
                        $display("FAIL S%02d B%0d W%0ds T%02d pred=%0d exp=%0d rho=%0d",
                                 subj,blk,win,tr,pred_idx,tr-1,rho_max);
                        $fwrite(csv, "%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,0\n",
                                subj,blk,win,tr,N,pred_idx,tr-1,rho_max);
                    end
                    $fflush(csv);
                    $display("STATS so far pass=%0d fail=%0d skip=%0d tot=%0d acc=%0d%%",
                             npass,nfail,nskip,tot, (tot==0)?0:(100*npass/tot));
                end
            end
        end
        $fwrite(csv, "\n# pass=%0d fail=%0d skip=%0d tot=%0d\n", npass,nfail,nskip,tot);
        $fclose(csv);
        $display("=============================================");
        $display(" pass=%0d fail=%0d skip=%0d tot=%0d", npass,nfail,nskip,tot);
        $display(" CSV = C:/bci_project/results/fbcca_golden.csv");
        $display("=============================================");
        #20 $finish;
    end
endmodule