`timescale 1ns / 1ps
module cca_core (
    input  wire        clk,
    input  wire        reset,
    input  wire        start,
    input  wire signed [23:0] eeg0, eeg1, eeg2, eeg3,
    input  wire signed [23:0] eeg4, eeg5, eeg6, eeg7,
    input  wire signed [15:0] ref_sin, ref_cos,
    input  wire        sample_valid,
    input  wire [10:0] num_samples,
    output reg  signed [31:0] rho,
    output reg         done,
    output reg [31:0] sxy_score,
    output reg         pass2_ready
);
    localparam IDLE        = 4'd0;
    localparam START_DELAY = 4'd1;
    localparam PASS1       = 4'd2;
    localparam WAIT_ACCUM  = 4'd3;
    localparam PASS2       = 4'd4;
    localparam WAIT_SUB    = 4'd5;
    localparam WAIT_COV    = 4'd6;
    localparam WAIT_INV    = 4'd7;
    localparam WAIT_FORM_M = 4'd8;
    localparam WAIT_SV     = 4'd9;
    localparam FINISH      = 4'd10;
    function [31:0] abs32;
        input signed [31:0] v;
        begin
            abs32 = v[31] ? (~v + 32'd1) : v;
        end
    endfunction
    wire signed [23:0] x0 = eeg0 ;
    wire signed [23:0] x1 = eeg1 ;
    wire signed [23:0] x2 = eeg2;
    wire signed [23:0] x3 = eeg3 ;
    wire signed [23:0] x4 = eeg4 ;
    wire signed [23:0] x5 = eeg5;
    wire signed [23:0] x6 = eeg6 ;
    wire signed [23:0] x7 = eeg7 ;
    reg [3:0]  state;
    reg [10:0] cnt;
    reg        start_accum, start_sub, cov_start;
    reg        form_start, sv_start;
    reg        cov_done_flag;
    reg        inv2_done_sticky, jacobi_done_sticky;
    
    wire signed [23:0] cx0,cx1,cx2,cx3,cx4,cx5,cx6,cx7;
    wire c_valid, accum8_done, sub8_done;
    mean_center_simple u_mean8 (
        .clk(clk), .reset(reset),
        .start_accum(start_accum), .start_sub(start_sub),
        .in_ch0(x0), .in_ch1(x1), .in_ch2(x2), .in_ch3(x3),
        .in_ch4(x4), .in_ch5(x5), .in_ch6(x6), .in_ch7(x7),
        .sample_valid(sample_valid), .num_samples(num_samples),
        .out_ch0(cx0), .out_ch1(cx1), .out_ch2(cx2), .out_ch3(cx3),
        .out_ch4(cx4), .out_ch5(cx5), .out_ch6(cx6), .out_ch7(cx7),
        .out_valid(c_valid), .accum_done(accum8_done), .sub_done(sub8_done)
    );
    wire signed [15:0] cy_sin, cy_cos;
    wire accum2_done, sub2_done;
    mean_center_2ch_simple u_mean2 (
        .clk(clk), .reset(reset),
        .start_accum(start_accum), .start_sub(start_sub),
        .in_sin(ref_sin), .in_cos(ref_cos),
        .sample_valid(sample_valid), .num_samples(num_samples),
        .out_sin(cy_sin), .out_cos(cy_cos), .out_valid(),
        .accum_done(accum2_done), .sub_done(sub2_done)
    );
    wire cov_done;
    wire signed [31:0] Syy00, Syy01, Syy11;
    wire signed [31:0] Sxy0_sin,Sxy0_cos,Sxy1_sin,Sxy1_cos;
    wire signed [31:0] Sxy2_sin,Sxy2_cos,Sxy3_sin,Sxy3_cos;
    wire signed [31:0] Sxy4_sin,Sxy4_cos,Sxy5_sin,Sxy5_cos;
    wire signed [31:0] Sxy6_sin,Sxy6_cos,Sxy7_sin,Sxy7_cos;
    wire signed [31:0] Sxx00,Sxx11,Sxx22,Sxx33,Sxx44,Sxx55,Sxx66,Sxx77;
    wire signed [31:0] Sxx01,Sxx02,Sxx03,Sxx04,Sxx05,Sxx06,Sxx07;
    wire signed [31:0] Sxx12,Sxx13,Sxx14,Sxx15,Sxx16,Sxx17;
    wire signed [31:0] Sxx23,Sxx24,Sxx25,Sxx26,Sxx27;
    wire signed [31:0] Sxx34,Sxx35,Sxx36,Sxx37;
    wire signed [31:0] Sxx45,Sxx46,Sxx47;
    wire signed [31:0] Sxx56,Sxx57,Sxx67;
    cov_matrix u_cov (
        .clk(clk), .reset(reset), .start(cov_start),
        .x0(cx0), .x1(cx1), .x2(cx2), .x3(cx3),
        .x4(cx4), .x5(cx5), .x6(cx6), .x7(cx7),
        .y_sin(cy_sin), .y_cos(cy_cos),
        .sample_valid(c_valid), .num_samples(num_samples),
        .done(cov_done),
        .Syy00(Syy00), .Syy01(Syy01), .Syy11(Syy11),
        .Sxy0_sin(Sxy0_sin), .Sxy0_cos(Sxy0_cos),
        .Sxy1_sin(Sxy1_sin), .Sxy1_cos(Sxy1_cos),
        .Sxy2_sin(Sxy2_sin), .Sxy2_cos(Sxy2_cos),
        .Sxy3_sin(Sxy3_sin), .Sxy3_cos(Sxy3_cos),
        .Sxy4_sin(Sxy4_sin), .Sxy4_cos(Sxy4_cos),
        .Sxy5_sin(Sxy5_sin), .Sxy5_cos(Sxy5_cos),
        .Sxy6_sin(Sxy6_sin), .Sxy6_cos(Sxy6_cos),
        .Sxy7_sin(Sxy7_sin), .Sxy7_cos(Sxy7_cos),
        .Sxx00(Sxx00), .Sxx11(Sxx11), .Sxx22(Sxx22), .Sxx33(Sxx33),
        .Sxx44(Sxx44), .Sxx55(Sxx55), .Sxx66(Sxx66), .Sxx77(Sxx77),
        .Sxx01(Sxx01), .Sxx02(Sxx02), .Sxx03(Sxx03), .Sxx04(Sxx04),
        .Sxx05(Sxx05), .Sxx06(Sxx06), .Sxx07(Sxx07),
        .Sxx12(Sxx12), .Sxx13(Sxx13), .Sxx14(Sxx14), .Sxx15(Sxx15),
        .Sxx16(Sxx16), .Sxx17(Sxx17),
        .Sxx23(Sxx23), .Sxx24(Sxx24), .Sxx25(Sxx25), .Sxx26(Sxx26), .Sxx27(Sxx27),
        .Sxx34(Sxx34), .Sxx35(Sxx35), .Sxx36(Sxx36), .Sxx37(Sxx37),
        .Sxx45(Sxx45), .Sxx46(Sxx46), .Sxx47(Sxx47),
        .Sxx56(Sxx56), .Sxx57(Sxx57), .Sxx67(Sxx67)
    );
    wire inv2_done;
    wire signed [31:0] inv_p, inv_r;
    inv_sqrt_2x2 u_inv2 (
        .clk(clk), .reset(reset),
        .start(cov_done_flag),
        .a(Syy00), .b(Syy01), .c(Syy11),
        .done(inv2_done), .p(inv_p), .q(), .r(inv_r)
    );
    wire jacobi_done;
    wire signed [31:0] inv8_0,inv8_1,inv8_2,inv8_3,inv8_4,inv8_5,inv8_6,inv8_7;
    wire signed [31:0] V00,V01,V02,V03,V04,V05,V06,V07;
    wire signed [31:0] V10,V11,V12,V13,V14,V15,V16,V17;
    wire signed [31:0] V20,V21,V22,V23,V24,V25,V26,V27;
    wire signed [31:0] V30,V31,V32,V33,V34,V35,V36,V37;
    wire signed [31:0] V40,V41,V42,V43,V44,V45,V46,V47;
    wire signed [31:0] V50,V51,V52,V53,V54,V55,V56,V57;
    wire signed [31:0] V60,V61,V62,V63,V64,V65,V66,V67;
    wire signed [31:0] V70,V71,V72,V73,V74,V75,V76,V77;
    jacobi_8x8 u_jacobi (
        .clk(clk), .reset(reset),
        .start(cov_done_flag),
        .s00(Sxx00),
        .s01(Sxx01), .s02(Sxx02), .s03(Sxx03), .s04(Sxx04),
        .s05(Sxx05), .s06(Sxx06), .s07(Sxx07),
        .s11(Sxx11),
        .s12(Sxx12), .s13(Sxx13), .s14(Sxx14), .s15(Sxx15),
        .s16(Sxx16), .s17(Sxx17),
        .s22(Sxx22),
        .s23(Sxx23), .s24(Sxx24), .s25(Sxx25), .s26(Sxx26), .s27(Sxx27),
        .s33(Sxx33),
        .s34(Sxx34), .s35(Sxx35), .s36(Sxx36), .s37(Sxx37),
        .s44(Sxx44),
        .s45(Sxx45), .s46(Sxx46), .s47(Sxx47),
        .s55(Sxx55),
        .s56(Sxx56), .s57(Sxx57),
        .s66(Sxx66),
        .s67(Sxx67),
        .s77(Sxx77),
        .done(jacobi_done),
        .d0(), .d1(), .d2(), .d3(), .d4(), .d5(), .d6(), .d7(),
        .inv_sqrt0(inv8_0), .inv_sqrt1(inv8_1),
        .inv_sqrt2(inv8_2), .inv_sqrt3(inv8_3),
        .inv_sqrt4(inv8_4), .inv_sqrt5(inv8_5),
        .inv_sqrt6(inv8_6), .inv_sqrt7(inv8_7),
        .V00(V00), .V01(V01), .V02(V02), .V03(V03),
        .V04(V04), .V05(V05), .V06(V06), .V07(V07),
        .V10(V10), .V11(V11), .V12(V12), .V13(V13),
        .V14(V14), .V15(V15), .V16(V16), .V17(V17),
        .V20(V20), .V21(V21), .V22(V22), .V23(V23),
        .V24(V24), .V25(V25), .V26(V26), .V27(V27),
        .V30(V30), .V31(V31), .V32(V32), .V33(V33),
        .V34(V34), .V35(V35), .V36(V36), .V37(V37),
        .V40(V40), .V41(V41), .V42(V42), .V43(V43),
        .V44(V44), .V45(V45), .V46(V46), .V47(V47),
        .V50(V50), .V51(V51), .V52(V52), .V53(V53),
        .V54(V54), .V55(V55), .V56(V56), .V57(V57),
        .V60(V60), .V61(V61), .V62(V62), .V63(V63),
        .V64(V64), .V65(V65), .V66(V66), .V67(V67),
        .V70(V70), .V71(V71), .V72(V72), .V73(V73),
        .V74(V74), .V75(V75), .V76(V76), .V77(V77)
    );
    wire form_done;
    wire signed [31:0] m0_0,m1_0,m2_0,m3_0,m4_0,m5_0,m6_0,m7_0;
    wire signed [31:0] m0_1,m1_1,m2_1,m3_1,m4_1,m5_1,m6_1,m7_1;
    form_matrix_M u_form_M (
    .inv_syy01(32'sd0),
        .clk(clk), .reset(reset), .start(form_start),
        .V00(V00), .V01(V01), .V02(V02), .V03(V03),
        .V04(V04), .V05(V05), .V06(V06), .V07(V07),
        .V10(V10), .V11(V11), .V12(V12), .V13(V13),
        .V14(V14), .V15(V15), .V16(V16), .V17(V17),
        .V20(V20), .V21(V21), .V22(V22), .V23(V23),
        .V24(V24), .V25(V25), .V26(V26), .V27(V27),
        .V30(V30), .V31(V31), .V32(V32), .V33(V33),
        .V34(V34), .V35(V35), .V36(V36), .V37(V37),
        .V40(V40), .V41(V41), .V42(V42), .V43(V43),
        .V44(V44), .V45(V45), .V46(V46), .V47(V47),
        .V50(V50), .V51(V51), .V52(V52), .V53(V53),
        .V54(V54), .V55(V55), .V56(V56), .V57(V57),
        .V60(V60), .V61(V61), .V62(V62), .V63(V63),
        .V64(V64), .V65(V65), .V66(V66), .V67(V67),
        .V70(V70), .V71(V71), .V72(V72), .V73(V73),
        .V74(V74), .V75(V75), .V76(V76), .V77(V77),
        .inv0(inv8_0), .inv1(inv8_1), .inv2(inv8_2), .inv3(inv8_3),
        .inv4(inv8_4), .inv5(inv8_5), .inv6(inv8_6), .inv7(inv8_7),
        .Sxy0_sin(Sxy0_sin), .Sxy0_cos(Sxy0_cos),
        .Sxy1_sin(Sxy1_sin), .Sxy1_cos(Sxy1_cos),
        .Sxy2_sin(Sxy2_sin), .Sxy2_cos(Sxy2_cos),
        .Sxy3_sin(Sxy3_sin), .Sxy3_cos(Sxy3_cos),
        .Sxy4_sin(Sxy4_sin), .Sxy4_cos(Sxy4_cos),
        .Sxy5_sin(Sxy5_sin), .Sxy5_cos(Sxy5_cos),
        .Sxy6_sin(Sxy6_sin), .Sxy6_cos(Sxy6_cos),
        .Sxy7_sin(Sxy7_sin), .Sxy7_cos(Sxy7_cos),
        .inv_syy00(inv_p),
        .inv_syy11(inv_r),
        .done(form_done),
        .m0_0(m0_0), .m1_0(m1_0), .m2_0(m2_0), .m3_0(m3_0),
        .m4_0(m4_0), .m5_0(m5_0), .m6_0(m6_0), .m7_0(m7_0),
        .m0_1(m0_1), .m1_1(m1_1), .m2_1(m2_1), .m3_1(m3_1),
        .m4_1(m4_1), .m5_1(m5_1), .m6_1(m6_1), .m7_1(m7_1)
    );
    wire sv_done;
    wire signed [31:0] sigma;
    largest_sv_8x2 u_sv (
        .clk(clk), .reset(reset),
        .start(sv_start),
        .m0_0(m0_0), .m1_0(m1_0), .m2_0(m2_0), .m3_0(m3_0),
        .m4_0(m4_0), .m5_0(m5_0), .m6_0(m6_0), .m7_0(m7_0),
        .m0_1(m0_1), .m1_1(m1_1), .m2_1(m2_1), .m3_1(m3_1),
        .m4_1(m4_1), .m5_1(m5_1), .m6_1(m6_1), .m7_1(m7_1),
        .done(sv_done), .sigma_max(sigma)
    );
    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE; cnt <= 0;
            start_accum <= 0; start_sub <= 0; cov_start <= 0;
            form_start <= 0; sv_start <= 0; cov_done_flag <= 0;
            inv2_done_sticky <= 0; jacobi_done_sticky <= 0;
            rho <= 0; done <= 0; pass2_ready <= 0; sxy_score <= 0;
        end else begin
            start_accum <= 0; start_sub <= 0; cov_start <= 0;
            form_start <= 0; sv_start <= 0; cov_done_flag <= 0;
            done <= 0; pass2_ready <= 0;
            if (inv2_done)   inv2_done_sticky   <= 1;
            if (jacobi_done) jacobi_done_sticky <= 1;
            case (state)
                IDLE: if (start) begin
                 
                    start_accum <= 1; cnt <= 0;
                    inv2_done_sticky <= 0; jacobi_done_sticky <= 0;
                    state <= START_DELAY;
                end
                START_DELAY: state <= PASS1;
                PASS1: if (sample_valid) begin
                    if (cnt == num_samples - 1) state <= WAIT_ACCUM;
                    else cnt <= cnt + 1;
                end
                WAIT_ACCUM: if (accum8_done && accum2_done) begin
                    pass2_ready <= 1; start_sub <= 1; cov_start <= 1;
                    cnt <= 0; state <= PASS2;
                end
                PASS2: if (sample_valid) begin
                    if (cnt == num_samples - 1) state <= WAIT_SUB;
                    else cnt <= cnt + 1;
                end
                WAIT_SUB: if (sub8_done && sub2_done) state <= WAIT_COV;
                WAIT_COV: if (cov_done) begin
                    sxy_score <=
                        abs32(Sxy0_sin)+abs32(Sxy0_cos)+
                        abs32(Sxy1_sin)+abs32(Sxy1_cos)+
                        abs32(Sxy2_sin)+abs32(Sxy2_cos)+
                        abs32(Sxy3_sin)+abs32(Sxy3_cos)+
                        abs32(Sxy4_sin)+abs32(Sxy4_cos)+
                        abs32(Sxy5_sin)+abs32(Sxy5_cos)+
                        abs32(Sxy6_sin)+abs32(Sxy6_cos)+
                        abs32(Sxy7_sin)+abs32(Sxy7_cos);
                    
                    cov_done_flag <= 1;
                    inv2_done_sticky <= 0; jacobi_done_sticky <= 0;
                    state <= WAIT_INV;
                end
                WAIT_INV: if (inv2_done_sticky && jacobi_done_sticky) begin
                    
                    form_start <= 1;
                    inv2_done_sticky <= 0; jacobi_done_sticky <= 0;
                    state <= WAIT_FORM_M;
                end
                WAIT_FORM_M: if (form_done) begin
                   
                    sv_start <= 1; state <= WAIT_SV;
                end
                WAIT_SV: if (sv_done) begin
                  rho <= sigma;
                   
                    state <= FINISH;
                end
                FINISH: begin
                    done <= 1;
                    
                    state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule 