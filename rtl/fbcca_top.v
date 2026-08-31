`timescale 1ns / 1ps
module fbcca_top (
    input  wire               clk,
    input  wire               reset,
    input  wire               start,
    input  wire signed [23:0] eeg0, eeg1, eeg2, eeg3, eeg4, eeg5, eeg6, eeg7,
    input  wire               sample_valid,
    input  wire        [10:0] num_samples,
    input  wire signed [15:0] sin_h1, cos_h1,
    input  wire signed [15:0] sin_h2, cos_h2,
    input  wire signed [15:0] sin_h3, cos_h3,
    input  wire signed [15:0] sin_h4, cos_h4,
    input  wire signed [15:0] sin_h5, cos_h5,
    output reg  signed [31:0] rho_fb,
    output reg                done,
    output wire               need_pass1,
    output wire               need_pass2
);
    localparam S_IDLE=0, S_PULSE=1, S_WAIT=2, S_ACC=3, S_NEXT=4, S_DONE=5;
    localparam N_BAND = 3'd5;
    localparam BYPASS_FILT = 1'b0;

    function [8:0] band_w;
        input [2:0] b;
        begin
            case (b)
                3'd0: band_w = 9'd256;
                3'd1: band_w = 9'd142;
                3'd2: band_w = 9'd98;
                3'd3: band_w = 9'd75;
                default: band_w = 9'd61;
            endcase
        end
    endfunction

    wire signed [23:0] f0_0,f0_1,f0_2,f0_3,f0_4,f0_5,f0_6,f0_7;
    wire signed [23:0] f1_0,f1_1,f1_2,f1_3,f1_4,f1_5,f1_6,f1_7;
    wire signed [23:0] f2_0,f2_1,f2_2,f2_3,f2_4,f2_5,f2_6,f2_7;
    wire signed [23:0] f3_0,f3_1,f3_2,f3_3,f3_4,f3_5,f3_6,f3_7;
    wire signed [23:0] f4_0,f4_1,f4_2,f4_3,f4_4,f4_5,f4_6,f4_7;

    reg p1d, p2d;
    always @(posedge clk) begin
        if (reset) begin p1d <= 0; p2d <= 0; end
        else begin p1d <= need_pass1; p2d <= need_pass2; end
    end
    wire clr_f = reset | (need_pass1 & ~p1d) | (need_pass2 & ~p2d);

    fb_filter_8ch #(.BAND(0)) u_b0 (
        .clk(clk),.reset(reset),.clr(clr_f),.sample_valid(sample_valid),
        .in0(eeg0),.in1(eeg1),.in2(eeg2),.in3(eeg3),.in4(eeg4),.in5(eeg5),.in6(eeg6),.in7(eeg7),
        .out0(f0_0),.out1(f0_1),.out2(f0_2),.out3(f0_3),.out4(f0_4),.out5(f0_5),.out6(f0_6),.out7(f0_7));
    fb_filter_8ch #(.BAND(1)) u_b1 (
        .clk(clk),.reset(reset),.clr(clr_f),.sample_valid(sample_valid),
        .in0(eeg0),.in1(eeg1),.in2(eeg2),.in3(eeg3),.in4(eeg4),.in5(eeg5),.in6(eeg6),.in7(eeg7),
        .out0(f1_0),.out1(f1_1),.out2(f1_2),.out3(f1_3),.out4(f1_4),.out5(f1_5),.out6(f1_6),.out7(f1_7));
    fb_filter_8ch #(.BAND(2)) u_b2 (
        .clk(clk),.reset(reset),.clr(clr_f),.sample_valid(sample_valid),
        .in0(eeg0),.in1(eeg1),.in2(eeg2),.in3(eeg3),.in4(eeg4),.in5(eeg5),.in6(eeg6),.in7(eeg7),
        .out0(f2_0),.out1(f2_1),.out2(f2_2),.out3(f2_3),.out4(f2_4),.out5(f2_5),.out6(f2_6),.out7(f2_7));
    fb_filter_8ch #(.BAND(3)) u_b3 (
        .clk(clk),.reset(reset),.clr(clr_f),.sample_valid(sample_valid),
        .in0(eeg0),.in1(eeg1),.in2(eeg2),.in3(eeg3),.in4(eeg4),.in5(eeg5),.in6(eeg6),.in7(eeg7),
        .out0(f3_0),.out1(f3_1),.out2(f3_2),.out3(f3_3),.out4(f3_4),.out5(f3_5),.out6(f3_6),.out7(f3_7));
    fb_filter_8ch #(.BAND(4)) u_b4 (
        .clk(clk),.reset(reset),.clr(clr_f),.sample_valid(sample_valid),
        .in0(eeg0),.in1(eeg1),.in2(eeg2),.in3(eeg3),.in4(eeg4),.in5(eeg5),.in6(eeg6),.in7(eeg7),
        .out0(f4_0),.out1(f4_1),.out2(f4_2),.out3(f4_3),.out4(f4_4),.out5(f4_5),.out6(f4_6),.out7(f4_7));

    reg [2:0] band, st;
    reg cca_start;
    reg signed [23:0] x0,x1,x2,x3,x4,x5,x6,x7;
    wire signed [31:0] rho_m;
    wire cca_done;

    always @(*) begin
        if (BYPASS_FILT) begin
            x0=eeg0; x1=eeg1; x2=eeg2; x3=eeg3;
            x4=eeg4; x5=eeg5; x6=eeg6; x7=eeg7;
        end else case (band)
            3'd0: begin x0=f0_0;x1=f0_1;x2=f0_2;x3=f0_3;x4=f0_4;x5=f0_5;x6=f0_6;x7=f0_7; end
            3'd1: begin x0=f1_0;x1=f1_1;x2=f1_2;x3=f1_3;x4=f1_4;x5=f1_5;x6=f1_6;x7=f1_7; end
            3'd2: begin x0=f2_0;x1=f2_1;x2=f2_2;x3=f2_3;x4=f2_4;x5=f2_5;x6=f2_6;x7=f2_7; end
            3'd3: begin x0=f3_0;x1=f3_1;x2=f3_2;x3=f3_3;x4=f3_4;x5=f3_5;x6=f3_6;x7=f3_7; end
            default: begin x0=f4_0;x1=f4_1;x2=f4_2;x3=f4_3;x4=f4_4;x5=f4_5;x6=f4_6;x7=f4_7; end
        endcase
    end

    cca_weighted_top u_cca (
        .clk(clk), .reset(reset), .start(cca_start),
        .eeg0(x0),.eeg1(x1),.eeg2(x2),.eeg3(x3),
        .eeg4(x4),.eeg5(x5),.eeg6(x6),.eeg7(x7),
        .sample_valid(sample_valid), .num_samples(num_samples),
        .sin_h1(sin_h1),.cos_h1(cos_h1),
        .sin_h2(sin_h2),.cos_h2(cos_h2),
        .sin_h3(sin_h3),.cos_h3(cos_h3),
        .sin_h4(sin_h4),.cos_h4(cos_h4),
        .sin_h5(sin_h5),.cos_h5(cos_h5),
        .rho_final(rho_m), .done(cca_done),
        .need_pass1(need_pass1), .need_pass2(need_pass2)
    );

    reg signed [63:0] acc64;
    wire signed [63:0] w64   = {55'd0, band_w(band)};
    wire signed [63:0] r64   = {{32{rho_m[31]}}, rho_m};
    wire signed [63:0] add64 = w64 * r64;

    always @(posedge clk) begin
        if (reset) begin
            st<=S_IDLE; band<=0; cca_start<=0; done<=0;
            rho_fb<=0; acc64<=0;
        end else begin
            cca_start<=0; done<=0;
            case (st)
                S_IDLE: if (start) begin
                    band<=0; acc64<=0; rho_fb<=0;
                    st<=S_PULSE;
                  //  $display("[%0t] FBCCA start", $time);
                end
                S_PULSE: begin
                    cca_start<=1;
                   // $display("FBCCA chk BYPASS=%0d band=%0d eeg0=%0d f0=%0d f1=%0d f2=%0d",
    //     BYPASS_FILT, band, eeg0, f0_0, f1_0, f2_0);
                    st<=S_WAIT;
                end
                S_WAIT: if (cca_done) begin
                  //  $display("[%0t] FBCCA band=%0d rho_m=%0d", $time, band, rho_m);
                    st<=S_ACC;
                end
                S_ACC: begin
                    acc64 <= acc64 + add64;
                    st<=S_NEXT;
                end
                S_NEXT: begin
                    if (band == (N_BAND - 1)) st <= S_DONE;
                    else begin band <= band + 1; st <= S_PULSE; end
                end
                S_DONE: begin
                    rho_fb <= acc64[39:8];
                    done   <= 1;
                   // $display("[%0t] FBCCA done rho_fb=%0d", $time, acc64[39:8]);
                    st<=S_IDLE;
                end
                default: st<=S_IDLE;
            endcase
        end
    end
endmodule