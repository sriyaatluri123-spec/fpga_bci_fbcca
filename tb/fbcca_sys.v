`timescale 1ns / 1ps
module fbcca_sys (
    input  wire               clk,
    input  wire               reset,
    input  wire               wr_en,
    input  wire        [10:0] wr_addr,
    input  wire signed [23:0] wr0, wr1, wr2, wr3, wr4, wr5, wr6, wr7,
    input  wire        [10:0] num_samples,
    input  wire               start,
    output wire signed [31:0] rho_fb,
    output wire               done
);
    (* ram_style="block" *)
    reg signed [23:0] mem0[0:2047], mem1[0:2047], mem2[0:2047], mem3[0:2047];
    reg signed [23:0] mem4[0:2047], mem5[0:2047], mem6[0:2047], mem7[0:2047];
    always @(posedge clk) begin
        if (wr_en) begin
            mem0[wr_addr]<=wr0; mem1[wr_addr]<=wr1; mem2[wr_addr]<=wr2; mem3[wr_addr]<=wr3;
            mem4[wr_addr]<=wr4; mem5[wr_addr]<=wr5; mem6[wr_addr]<=wr6; mem7[wr_addr]<=wr7;
        end
    end
    wire need_pass1, need_pass2;
    reg [10:0] rd;
    reg sample_valid, busy, np1_d, np2_d;
    reg signed [23:0] e0,e1,e2,e3,e4,e5,e6,e7;
    reg signed [15:0] s1,c1,s2,c2,s3,c3,s4,c4,s5,c5;
    reg signed [23:0] eeg_lut[0:24];
    reg signed [15:0] sin_lut[0:24], cos_lut[0:24];
    wire kick = ((need_pass1 & ~np1_d) | (need_pass2 & ~np2_d)) & ~busy;
    initial begin
        eeg_lut[0]=0; eeg_lut[1]=2487; eeg_lut[2]=4818; eeg_lut[3]=6845; eeg_lut[4]=8443;
        eeg_lut[5]=9511; eeg_lut[6]=9980; eeg_lut[7]=9823; eeg_lut[8]=9048; eeg_lut[9]=7705;
        eeg_lut[10]=5878; eeg_lut[11]=3681; eeg_lut[12]=1253; eeg_lut[13]=-1253;
        eeg_lut[14]=-3681; eeg_lut[15]=-5878; eeg_lut[16]=-7705; eeg_lut[17]=-9048;
        eeg_lut[18]=-9823; eeg_lut[19]=-9980; eeg_lut[20]=-9511; eeg_lut[21]=-8443;
        eeg_lut[22]=-6845; eeg_lut[23]=-4818; eeg_lut[24]=-2487;
        sin_lut[0]=0; sin_lut[1]=8149; sin_lut[2]=15786; sin_lut[3]=22431; sin_lut[4]=27666;
        sin_lut[5]=31163; sin_lut[6]=32702; sin_lut[7]=32187; sin_lut[8]=29648; sin_lut[9]=25247;
        sin_lut[10]=19260; sin_lut[11]=12062; sin_lut[12]=4107; sin_lut[13]=-4107;
        sin_lut[14]=-12062; sin_lut[15]=-19260; sin_lut[16]=-25247; sin_lut[17]=-29648;
        sin_lut[18]=-32187; sin_lut[19]=-32702; sin_lut[20]=-31163; sin_lut[21]=-27666;
        sin_lut[22]=-22431; sin_lut[23]=-15786; sin_lut[24]=-8149;
        cos_lut[0]=32767; cos_lut[1]=31738; cos_lut[2]=28714; cos_lut[3]=23886; cos_lut[4]=17557;
        cos_lut[5]=10126; cos_lut[6]=2057; cos_lut[7]=-6140; cos_lut[8]=-13952; cos_lut[9]=-20886;
        cos_lut[10]=-26509; cos_lut[11]=-30466; cos_lut[12]=-32509; cos_lut[13]=-32509;
        cos_lut[14]=-30466; cos_lut[15]=-26509; cos_lut[16]=-20886; cos_lut[17]=-13952;
        cos_lut[18]=-6140; cos_lut[19]=2057; cos_lut[20]=10126; cos_lut[21]=17557;
        cos_lut[22]=23886; cos_lut[23]=28714; cos_lut[24]=31738;
    end
    always @(posedge clk) begin
        if (reset) begin
            rd<=0; sample_valid<=0; busy<=0; np1_d<=0; np2_d<=0;
            e0<=0;e1<=0;e2<=0;e3<=0;e4<=0;e5<=0;e6<=0;e7<=0;
            s1<=0;c1<=0;s2<=0;c2<=0;s3<=0;c3<=0;s4<=0;c4<=0;s5<=0;c5<=0;
        end else begin
            np1_d <= need_pass1;
            np2_d <= need_pass2;
            sample_valid <= 1'b0;
            if (kick) begin
                busy <= 1'b1;
                rd   <= 11'd0;
                $display("[%0t] SYS PLAY start np1=%0d np2=%0d", $time, need_pass1, need_pass2);
            end else if (busy) begin
                e0 <= mem0[rd]; e1 <= mem1[rd]; e2 <= mem2[rd]; e3 <= mem3[rd];
                e4 <= mem4[rd]; e5 <= mem5[rd]; e6 <= mem6[rd]; e7 <= mem7[rd];
                s1 <= sin_lut[rd % 25]; c1 <= cos_lut[rd % 25];
                s2 <= 0; c2 <= 16'sd32767;
                s3 <= 0; c3 <= 16'sd32767;
                s4 <= 0; c4 <= 16'sd32767;
                s5 <= 0; c5 <= 16'sd32767;
                sample_valid <= 1'b1;
                if (rd == 0)
                    $display("[%0t] SYS first sample mem0=%0d", $time, mem0[rd]);
                if (rd == num_samples-1) begin
                    busy <= 1'b0;
                    $display("[%0t] SYS PLAY done rd=%0d", $time, rd);
                end else
                    rd <= rd + 1'b1;
            end
        end
    end
    fbcca_top u_fb (
        .clk(clk), .reset(reset), .start(start),
        .eeg0(e0),.eeg1(e1),.eeg2(e2),.eeg3(e3),
        .eeg4(e4),.eeg5(e5),.eeg6(e6),.eeg7(e7),
        .sample_valid(sample_valid), .num_samples(num_samples),
        .sin_h1(s1),.cos_h1(c1),.sin_h2(s2),.cos_h2(c2),
        .sin_h3(s3),.cos_h3(c3),.sin_h4(s4),.cos_h4(c4),
        .sin_h5(s5),.cos_h5(c5),
        .rho_fb(rho_fb), .done(done),
        .need_pass1(need_pass1), .need_pass2(need_pass2)
    );
endmodule