`timescale 1ns / 1ps
module fbcca_class_top (
    input  wire               clk,
    input  wire               reset,
    input  wire               wr_en,
    input  wire        [10:0] wr_addr,
    input  wire signed [23:0] wr0, wr1, wr2, wr3, wr4, wr5, wr6, wr7,
    input  wire        [10:0] num_samples,
    input  wire               start,
    input  wire        [5:0]  n_targets,
    output reg         [5:0]  pred_idx,
    output reg  signed [31:0] rho_max,
    output reg                done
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
    localparam S_IDLE=0, S_PULSE=1, S_WAIT=2, S_KICK=3, S_CORD=4, S_EMIT=5, S_NEXT=6, S_RST=7;
    reg [2:0] st;
    reg [5:0] tgt;
    reg [10:0] rd;
    reg fb_start, sample_valid, cstart, rst_fb;
    reg signed [23:0] e0,e1,e2,e3,e4,e5,e6,e7;
    wire signed [15:0] s1,c1,s2,c2,s3,c3,s4,c4,s5,c5;
    wire cref;
    wire signed [31:0] rho_fb;
    wire fb_done, np1, np2;
    wire rst_int = reset | rst_fb;
    ref_play_cordic u_ref (
        .clk(clk), .reset(rst_int), .start_sample(cstart),
        .target_idx(tgt), .time_idx(rd),
        .ready(cref),
        .sin_h1(s1), .cos_h1(c1), .sin_h2(s2), .cos_h2(c2),
        .sin_h3(s3), .cos_h3(c3), .sin_h4(s4), .cos_h4(c4),
        .sin_h5(s5), .cos_h5(c5)
    );
    fbcca_top u_fb (
        .clk(clk), .reset(rst_int), .start(fb_start),
        .eeg0(e0), .eeg1(e1), .eeg2(e2), .eeg3(e3),
        .eeg4(e4), .eeg5(e5), .eeg6(e6), .eeg7(e7),
        .sample_valid(sample_valid), .num_samples(num_samples),
        .sin_h1(s1), .cos_h1(c1), .sin_h2(s2), .cos_h2(c2),
        .sin_h3(s3), .cos_h3(c3), .sin_h4(s4), .cos_h4(c4),
        .sin_h5(s5), .cos_h5(c5),
        .rho_fb(rho_fb), .done(fb_done),
        .need_pass1(np1), .need_pass2(np2)
    );
    always @(posedge clk) begin
        if (reset) begin
            st<=S_IDLE; tgt<=0; rd<=0; done<=0;
            pred_idx<=0; rho_max<=0;
            fb_start<=0; sample_valid<=0; cstart<=0; rst_fb<=0;
            e0<=0; e1<=0; e2<=0; e3<=0; e4<=0; e5<=0; e6<=0; e7<=0;
        end else begin
            fb_start<=0; sample_valid<=0; cstart<=0; done<=0; rst_fb<=0;
            case (st)
                S_IDLE: if (start) begin
                    tgt<=0; rho_max<=32'sd0; pred_idx<=0;
                    st<=S_PULSE;
                end
                S_PULSE: begin
                    fb_start<=1;
                    st<=S_WAIT;
                end
                S_WAIT: begin
                    if (fb_done) st<=S_NEXT;
                    else if (np1 || np2) begin
                        rd<=0;
                        st<=S_KICK;
                    end
                end
                S_KICK: begin
                    cstart<=1;
                    st<=S_CORD;
                end
                S_CORD: if (cref) begin
                    e0<=mem0[rd]; e1<=mem1[rd]; e2<=mem2[rd]; e3<=mem3[rd];
                    e4<=mem4[rd]; e5<=mem5[rd]; e6<=mem6[rd]; e7<=mem7[rd];
                    sample_valid<=1;
                    st<=S_EMIT;
                end
                S_EMIT: begin
                    if (rd==num_samples-1) st<=S_WAIT;
                    else begin
                        rd<=rd+1;
                        st<=S_KICK;
                    end
                end
                S_NEXT: begin
                    $display("TGT %0d rho_fb=%0d", tgt, rho_fb);
                    if ((tgt==0) || (rho_fb>rho_max)) begin
                        rho_max <= rho_fb;
                        pred_idx <= tgt;
                    end
                    if (tgt==n_targets-1) begin
                        $display("PRED=%0d RHOMAX=%0d",
                            ((tgt==0)||(rho_fb>rho_max)) ? tgt : pred_idx,
                            ((tgt==0)||(rho_fb>rho_max)) ? rho_fb : rho_max);
                        done<=1;
                        st<=S_IDLE;
                    end else begin
                        tgt<=tgt+1;
                        rst_fb<=1;
                        st<=S_RST;
                    end
                end
                S_RST: begin
                    rst_fb<=1;
                    st<=S_PULSE;
                end
                default: st<=S_IDLE;
            endcase
        end
    end
endmodule