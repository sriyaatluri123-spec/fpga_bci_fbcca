`timescale 1ns / 1ps
module tb_allsubj_b1_w4s;

    reg clk, reset, wr_en, start;
    reg [10:0] wr_addr;
    reg signed [23:0] wr0,wr1,wr2,wr3,wr4,wr5,wr6,wr7;
    reg [10:0] num_samples;
    reg [5:0]  n_targets;
    wire [5:0] pred_idx;
    wire signed [31:0] rho_max;
    wire done;

    fbcca_class_top dut (
        .clk(clk), .reset(reset),
        .wr_en(wr_en), .wr_addr(wr_addr),
        .wr0(wr0),.wr1(wr1),.wr2(wr2),.wr3(wr3),
        .wr4(wr4),.wr5(wr5),.wr6(wr6),.wr7(wr7),
        .num_samples(num_samples),
        .start(start), .n_targets(n_targets),
        .pred_idx(pred_idx), .rho_max(rho_max), .done(done)
    );

    always #5 clk = ~clk;

    integer fid, csv, code, i, s, t, nread, pass_n, tot;
    integer v0,v1,v2,v3,v4,v5,v6,v7;
    reg [8*160-1:0] fname;

    task load_file;
        input integer subj, targ;
        output integer nout;
        begin
            nout = 0;
            $sformat(fname, "C:/bci_project/golden_ref_data/S%0d_B1_T%02d.txt", subj, targ);
            fid = $fopen(fname, "r");
            if (fid == 0) disable load_file;
            wr_en = 0;
            i = 0;
            begin : RD
                while (i < 1000) begin
                    code = $fscanf(fid, "%d %d %d %d %d %d %d %d",
                                   v0,v1,v2,v3,v4,v5,v6,v7);
                    if (code != 8) disable RD;
                    @(posedge clk);
                    wr_addr <= i[10:0];
                    wr0<=v0; wr1<=v1; wr2<=v2; wr3<=v3;
                    wr4<=v4; wr5<=v5; wr6<=v6; wr7<=v7;
                    wr_en <= 1;
                    @(posedge clk);
                    wr_en <= 0;
                    i = i + 1;
                end
            end
            $fclose(fid);
            nout = i;
        end
    endtask

    initial begin
        clk=0; reset=1; wr_en=0; start=0;
        wr_addr=0; num_samples=11'd1000; n_targets=6'd40;
        wr0=0;wr1=0;wr2=0;wr3=0;wr4=0;wr5=0;wr6=0;wr7=0;
        pass_n=0; tot=0;

        csv = $fopen("C:/bci_project/golden_ref_data/fbcca_allsubj_b1_w4s.csv", "w");
        $fwrite(csv, "subject,block,window_s,target,exp_idx,pred_idx,rho_max,pass\n");

        repeat(20) @(posedge clk);
        reset=0;
        repeat(5) @(posedge clk);

        for (s=1; s<=35; s=s+1) begin
            for (t=12; t<=40; t=t+1) begin
                load_file(s, t, nread);
                if (nread != 1000) begin
                    $display("SKIP S%0d T%02d n=%0d", s, t, nread);
                end else begin
                    @(posedge clk);
                    start=1; @(posedge clk); start=0;
                    wait(done==1);
                    @(posedge clk);
                    tot = tot+1;
                    if (pred_idx == (t-1)) begin
                        pass_n = pass_n+1;
                        $display("S%0d T%02d pred=%0d rho=%0d PASS  %0d/%0d",
                                 s, t, pred_idx, rho_max, pass_n, tot);
                        $fwrite(csv, "%0d,1,4,%0d,%0d,%0d,%0d,PASS\n",
                                s, t, t-1, pred_idx, rho_max);
                    end else begin
                        $display("S%0d T%02d pred=%0d rho=%0d FAIL  %0d/%0d",
                                 s, t, pred_idx, rho_max, pass_n, tot);
                        $fwrite(csv, "%0d,1,4,%0d,%0d,%0d,%0d,FAIL\n",
                                s, t, t-1, pred_idx, rho_max);
                    end
                    $fflush(csv);
                    repeat(5) @(posedge clk);
                end
            end
        end

        $fclose(csv);
        $display("DONE %0d/%0d", pass_n, tot);
        $finish;
    end
endmodule