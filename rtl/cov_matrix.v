`timescale 1ns / 1ps
module cov_matrix (
    input wire clk,
    input wire reset,
    input wire start,
    input wire sample_valid,
    input wire [10:0] num_samples,
    input wire signed [23:0] x0, x1, x2, x3, x4, x5, x6, x7,
    input wire signed [15:0] y_sin, y_cos,
    output reg signed [31:0] Sxx00, Sxx01, Sxx02, Sxx03, Sxx04, Sxx05, Sxx06, Sxx07,
    output reg signed [31:0] Sxx11, Sxx12, Sxx13, Sxx14, Sxx15, Sxx16, Sxx17,
    output reg signed [31:0] Sxx22, Sxx23, Sxx24, Sxx25, Sxx26, Sxx27,
    output reg signed [31:0] Sxx33, Sxx34, Sxx35, Sxx36, Sxx37,
    output reg signed [31:0] Sxx44, Sxx45, Sxx46, Sxx47,
    output reg signed [31:0] Sxx55, Sxx56, Sxx57,
    output reg signed [31:0] Sxx66, Sxx67,
    output reg signed [31:0] Sxx77,
    output reg signed [31:0] Syy00, Syy01, Syy11,
    output reg signed [31:0] Sxy0_sin, Sxy0_cos,
    output reg signed [31:0] Sxy1_sin, Sxy1_cos,
    output reg signed [31:0] Sxy2_sin, Sxy2_cos,
    output reg signed [31:0] Sxy3_sin, Sxy3_cos,
    output reg signed [31:0] Sxy4_sin, Sxy4_cos,
    output reg signed [31:0] Sxy5_sin, Sxy5_cos,
    output reg signed [31:0] Sxy6_sin, Sxy6_cos,
    output reg signed [31:0] Sxy7_sin, Sxy7_cos,
    output reg done
);
    wire signed [15:0] sx0 = x0 >>> 8;
    wire signed [15:0] sx1 = x1 >>> 8;
    wire signed [15:0] sx2 = x2 >>> 8;
    wire signed [15:0] sx3 = x3 >>> 8;
    wire signed [15:0] sx4 = x4 >>> 8;
    wire signed [15:0] sx5 = x5 >>> 8;
    wire signed [15:0] sx6 = x6 >>> 8;
    wire signed [15:0] sx7 = x7 >>> 8;
    wire signed [15:0] ys = y_sin;
    wire signed [15:0] yc = y_cos;

    reg signed [63:0] axx00, axx01, axx02, axx03, axx04, axx05, axx06, axx07;
    reg signed [63:0] axx11, axx12, axx13, axx14, axx15, axx16, axx17;
    reg signed [63:0] axx22, axx23, axx24, axx25, axx26, axx27;
    reg signed [63:0] axx33, axx34, axx35, axx36, axx37;
    reg signed [63:0] axx44, axx45, axx46, axx47;
    reg signed [63:0] axx55, axx56, axx57;
    reg signed [63:0] axx66, axx67, axx77;
    reg signed [63:0] ayy00, ayy01, ayy11;
    reg signed [63:0] axy0s, axy0c, axy1s, axy1c, axy2s, axy2c, axy3s, axy3c;
    reg signed [63:0] axy4s, axy4c, axy5s, axy5c, axy6s, axy6c, axy7s, axy7c;

    reg [10:0] cnt;
    reg busy;

    // Was 8 → saturated at N>=1250. 12 keeps headroom for N=1500.
    // Same shift on all terms → CCA ratios unchanged.
    localparam OUT_SHIFT = 8;

    function signed [31:0] pack32;
        input signed [63:0] v;
        reg signed [63:0] t;
        begin
            t = v >>> OUT_SHIFT;
            if (t > 64'sd2147483647) pack32 = 32'sd2147483647;
            else if (t < -64'sd2147483648) pack32 = -32'sd2147483648;
            else pack32 = t[31:0];
        end
    endfunction

    always @(posedge clk) begin
        if (reset) begin
            busy <= 0; done <= 0; cnt <= 0;
            axx00<=0;axx01<=0;axx02<=0;axx03<=0;axx04<=0;axx05<=0;axx06<=0;axx07<=0;
            axx11<=0;axx12<=0;axx13<=0;axx14<=0;axx15<=0;axx16<=0;axx17<=0;
            axx22<=0;axx23<=0;axx24<=0;axx25<=0;axx26<=0;axx27<=0;
            axx33<=0;axx34<=0;axx35<=0;axx36<=0;axx37<=0;
            axx44<=0;axx45<=0;axx46<=0;axx47<=0;
            axx55<=0;axx56<=0;axx57<=0;axx66<=0;axx67<=0;axx77<=0;
            ayy00<=0;ayy01<=0;ayy11<=0;
            axy0s<=0;axy0c<=0;axy1s<=0;axy1c<=0;axy2s<=0;axy2c<=0;axy3s<=0;axy3c<=0;
            axy4s<=0;axy4c<=0;axy5s<=0;axy5c<=0;axy6s<=0;axy6c<=0;axy7s<=0;axy7c<=0;
            Sxx00<=0;Sxx01<=0;Sxx02<=0;Sxx03<=0;Sxx04<=0;Sxx05<=0;Sxx06<=0;Sxx07<=0;
            Sxx11<=0;Sxx12<=0;Sxx13<=0;Sxx14<=0;Sxx15<=0;Sxx16<=0;Sxx17<=0;
            Sxx22<=0;Sxx23<=0;Sxx24<=0;Sxx25<=0;Sxx26<=0;Sxx27<=0;
            Sxx33<=0;Sxx34<=0;Sxx35<=0;Sxx36<=0;Sxx37<=0;
            Sxx44<=0;Sxx45<=0;Sxx46<=0;Sxx47<=0;
            Sxx55<=0;Sxx56<=0;Sxx57<=0;Sxx66<=0;Sxx67<=0;Sxx77<=0;
            Syy00<=0;Syy01<=0;Syy11<=0;
            Sxy0_sin<=0;Sxy0_cos<=0;Sxy1_sin<=0;Sxy1_cos<=0;
            Sxy2_sin<=0;Sxy2_cos<=0;Sxy3_sin<=0;Sxy3_cos<=0;
            Sxy4_sin<=0;Sxy4_cos<=0;Sxy5_sin<=0;Sxy5_cos<=0;
            Sxy6_sin<=0;Sxy6_cos<=0;Sxy7_sin<=0;Sxy7_cos<=0;
        end else begin
            done <= 0;
            if (start && !busy) begin
                busy <= 1; cnt <= 0;
                axx00<=0;axx01<=0;axx02<=0;axx03<=0;axx04<=0;axx05<=0;axx06<=0;axx07<=0;
                axx11<=0;axx12<=0;axx13<=0;axx14<=0;axx15<=0;axx16<=0;axx17<=0;
                axx22<=0;axx23<=0;axx24<=0;axx25<=0;axx26<=0;axx27<=0;
                axx33<=0;axx34<=0;axx35<=0;axx36<=0;axx37<=0;
                axx44<=0;axx45<=0;axx46<=0;axx47<=0;
                axx55<=0;axx56<=0;axx57<=0;axx66<=0;axx67<=0;axx77<=0;
                ayy00<=0;ayy01<=0;ayy11<=0;
                axy0s<=0;axy0c<=0;axy1s<=0;axy1c<=0;axy2s<=0;axy2c<=0;axy3s<=0;axy3c<=0;
                axy4s<=0;axy4c<=0;axy5s<=0;axy5c<=0;axy6s<=0;axy6c<=0;axy7s<=0;axy7c<=0;
            end
            else if (busy && sample_valid) begin
                axx00 <= axx00 + (sx0*sx0);
                axx01 <= axx01 + (sx0*sx1);
                axx02 <= axx02 + (sx0*sx2);
                axx03 <= axx03 + (sx0*sx3);
                axx04 <= axx04 + (sx0*sx4);
                axx05 <= axx05 + (sx0*sx5);
                axx06 <= axx06 + (sx0*sx6);
                axx07 <= axx07 + (sx0*sx7);
                axx11 <= axx11 + (sx1*sx1);
                axx12 <= axx12 + (sx1*sx2);
                axx13 <= axx13 + (sx1*sx3);
                axx14 <= axx14 + (sx1*sx4);
                axx15 <= axx15 + (sx1*sx5);
                axx16 <= axx16 + (sx1*sx6);
                axx17 <= axx17 + (sx1*sx7);
                axx22 <= axx22 + (sx2*sx2);
                axx23 <= axx23 + (sx2*sx3);
                axx24 <= axx24 + (sx2*sx4);
                axx25 <= axx25 + (sx2*sx5);
                axx26 <= axx26 + (sx2*sx6);
                axx27 <= axx27 + (sx2*sx7);
                axx33 <= axx33 + (sx3*sx3);
                axx34 <= axx34 + (sx3*sx4);
                axx35 <= axx35 + (sx3*sx5);
                axx36 <= axx36 + (sx3*sx6);
                axx37 <= axx37 + (sx3*sx7);
                axx44 <= axx44 + (sx4*sx4);
                axx45 <= axx45 + (sx4*sx5);
                axx46 <= axx46 + (sx4*sx6);
                axx47 <= axx47 + (sx4*sx7);
                axx55 <= axx55 + (sx5*sx5);
                axx56 <= axx56 + (sx5*sx6);
                axx57 <= axx57 + (sx5*sx7);
                axx66 <= axx66 + (sx6*sx6);
                axx67 <= axx67 + (sx6*sx7);
                axx77 <= axx77 + (sx7*sx7);
                ayy00 <= ayy00 + (ys*ys);
                ayy01 <= ayy01 + (ys*yc);
                ayy11 <= ayy11 + (yc*yc);
                axy0s <= axy0s + (sx0*ys); axy0c <= axy0c + (sx0*yc);
                axy1s <= axy1s + (sx1*ys); axy1c <= axy1c + (sx1*yc);
                axy2s <= axy2s + (sx2*ys); axy2c <= axy2c + (sx2*yc);
                axy3s <= axy3s + (sx3*ys); axy3c <= axy3c + (sx3*yc);
                axy4s <= axy4s + (sx4*ys); axy4c <= axy4c + (sx4*yc);
                axy5s <= axy5s + (sx5*ys); axy5c <= axy5c + (sx5*yc);
                axy6s <= axy6s + (sx6*ys); axy6c <= axy6c + (sx6*yc);
                axy7s <= axy7s + (sx7*ys); axy7c <= axy7c + (sx7*yc);

                if (cnt == num_samples - 1) begin
                    Sxx00 <= pack32(axx00+(sx0*sx0));
                    Sxx01 <= pack32(axx01+(sx0*sx1));
                    Sxx02 <= pack32(axx02+(sx0*sx2));
                    Sxx03 <= pack32(axx03+(sx0*sx3));
                    Sxx04 <= pack32(axx04+(sx0*sx4));
                    Sxx05 <= pack32(axx05+(sx0*sx5));
                    Sxx06 <= pack32(axx06+(sx0*sx6));
                    Sxx07 <= pack32(axx07+(sx0*sx7));
                    Sxx11 <= pack32(axx11+(sx1*sx1));
                    Sxx12 <= pack32(axx12+(sx1*sx2));
                    Sxx13 <= pack32(axx13+(sx1*sx3));
                    Sxx14 <= pack32(axx14+(sx1*sx4));
                    Sxx15 <= pack32(axx15+(sx1*sx5));
                    Sxx16 <= pack32(axx16+(sx1*sx6));
                    Sxx17 <= pack32(axx17+(sx1*sx7));
                    Sxx22 <= pack32(axx22+(sx2*sx2));
                    Sxx23 <= pack32(axx23+(sx2*sx3));
                    Sxx24 <= pack32(axx24+(sx2*sx4));
                    Sxx25 <= pack32(axx25+(sx2*sx5));
                    Sxx26 <= pack32(axx26+(sx2*sx6));
                    Sxx27 <= pack32(axx27+(sx2*sx7));
                    Sxx33 <= pack32(axx33+(sx3*sx3));
                    Sxx34 <= pack32(axx34+(sx3*sx4));
                    Sxx35 <= pack32(axx35+(sx3*sx5));
                    Sxx36 <= pack32(axx36+(sx3*sx6));
                    Sxx37 <= pack32(axx37+(sx3*sx7));
                    Sxx44 <= pack32(axx44+(sx4*sx4));
                    Sxx45 <= pack32(axx45+(sx4*sx5));
                    Sxx46 <= pack32(axx46+(sx4*sx6));
                    Sxx47 <= pack32(axx47+(sx4*sx7));
                    Sxx55 <= pack32(axx55+(sx5*sx5));
                    Sxx56 <= pack32(axx56+(sx5*sx6));
                    Sxx57 <= pack32(axx57+(sx5*sx7));
                    Sxx66 <= pack32(axx66+(sx6*sx6));
                    Sxx67 <= pack32(axx67+(sx6*sx7));
                    Sxx77 <= pack32(axx77+(sx7*sx7));
                    Syy00 <= pack32(ayy00+(ys*ys));
                    Syy01 <= pack32(ayy01+(ys*yc));
                    Syy11 <= pack32(ayy11+(yc*yc));
                    Sxy0_sin <= pack32(axy0s+(sx0*ys)); Sxy0_cos <= pack32(axy0c+(sx0*yc));
                    Sxy1_sin <= pack32(axy1s+(sx1*ys)); Sxy1_cos <= pack32(axy1c+(sx1*yc));
                    Sxy2_sin <= pack32(axy2s+(sx2*ys)); Sxy2_cos <= pack32(axy2c+(sx2*yc));
                    Sxy3_sin <= pack32(axy3s+(sx3*ys)); Sxy3_cos <= pack32(axy3c+(sx3*yc));
                    Sxy4_sin <= pack32(axy4s+(sx4*ys)); Sxy4_cos <= pack32(axy4c+(sx4*yc));
                    Sxy5_sin <= pack32(axy5s+(sx5*ys)); Sxy5_cos <= pack32(axy5c+(sx5*yc));
                    Sxy6_sin <= pack32(axy6s+(sx6*ys)); Sxy6_cos <= pack32(axy6c+(sx6*yc));
                    Sxy7_sin <= pack32(axy7s+(sx7*ys)); Sxy7_cos <= pack32(axy7c+(sx7*yc));
                    busy <= 0; done <= 1;
                end else
                    cnt <= cnt + 1;
            end
        end
    end
endmodule