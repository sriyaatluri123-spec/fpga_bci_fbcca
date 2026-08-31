`timescale 1ns / 1ps
module jacobi_8x8 (
    input  wire clk,
    input  wire reset,
    input  wire start,
    input  wire signed [31:0] s00,
    input  wire signed [31:0] s01, s02, s03, s04, s05, s06, s07,
    input  wire signed [31:0] s11,
    input  wire signed [31:0] s12, s13, s14, s15, s16, s17,
    input  wire signed [31:0] s22,
    input  wire signed [31:0] s23, s24, s25, s26, s27,
    input  wire signed [31:0] s33,
    input  wire signed [31:0] s34, s35, s36, s37,
    input  wire signed [31:0] s44,
    input  wire signed [31:0] s45, s46, s47,
    input  wire signed [31:0] s55,
    input  wire signed [31:0] s56, s57,
    input  wire signed [31:0] s66,
    input  wire signed [31:0] s67,
    input  wire signed [31:0] s77,
    output reg done,
    output reg signed [31:0] d0, d1, d2, d3, d4, d5, d6, d7,
    output reg signed [31:0] inv_sqrt0, inv_sqrt1, inv_sqrt2, inv_sqrt3,
    output reg signed [31:0] inv_sqrt4, inv_sqrt5, inv_sqrt6, inv_sqrt7,
    output reg signed [31:0] V00, V01, V02, V03, V04, V05, V06, V07,
    output reg signed [31:0] V10, V11, V12, V13, V14, V15, V16, V17,
    output reg signed [31:0] V20, V21, V22, V23, V24, V25, V26, V27,
    output reg signed [31:0] V30, V31, V32, V33, V34, V35, V36, V37,
    output reg signed [31:0] V40, V41, V42, V43, V44, V45, V46, V47,
    output reg signed [31:0] V50, V51, V52, V53, V54, V55, V56, V57,
    output reg signed [31:0] V60, V61, V62, V63, V64, V65, V66, V67,
    output reg signed [31:0] V70, V71, V72, V73, V74, V75, V76, V77
);
    localparam IDLE=4'd0, LOAD=4'd1, PAIR=4'd2, SQRT=4'd3;
    localparam AFT1=4'd4, AFT2=4'd5, SETS=4'd6, APK=4'd7;
    localparam NEXT=4'd8, FIN0=4'd9, FIN1=4'd10, DONEST=4'd11;
    reg [3:0] state, retst;
    reg [3:0] sweep_cnt;
    reg [2:0] p, q, k, fin_i;
    reg signed [31:0] A [0:7][0:7];
    reg signed [31:0] Vmat [0:7][0:7];
    reg signed [63:0] app, aqq, apq, diff, sumv, den, num_c, num_s;
    reg signed [31:0] c, s;
    reg signed [63:0] tp, tq;
    reg [63:0] sqrt_n;
    reg [31:0] sl, sh, sans;
    reg [5:0]  siter;
    reg        sqrt_run;
    wire [32:0] mid33 = ({1'b0, sl} + {1'b0, sh}) >> 1;
    wire [31:0] mid   = mid33[31:0];
    wire [63:0] mid_sq = {32'd0, mid} * {32'd0, mid};

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE; done <= 0;
            sqrt_run <= 0; siter <= 0;
            sl <= 0; sh <= 32'hFFFFFFFF; sans <= 0; sqrt_n <= 0;
            sweep_cnt <= 0; p <= 0; q <= 1; k <= 0; fin_i <= 0;
            d0<=0;d1<=0;d2<=0;d3<=0;d4<=0;d5<=0;d6<=0;d7<=0;
            inv_sqrt0<=0;inv_sqrt1<=0;inv_sqrt2<=0;inv_sqrt3<=0;
            inv_sqrt4<=0;inv_sqrt5<=0;inv_sqrt6<=0;inv_sqrt7<=0;
        end else begin
            done <= 0;
            if (sqrt_run && (siter < 6'd32)) begin
                if (mid_sq <= sqrt_n) begin
                    sans <= mid;
                    sl   <= mid + 32'd1;
                end else if (mid != 32'd0)
                    sh <= mid - 32'd1;
                siter <= siter + 1'b1;
            end
            case (state)
                IDLE: if (start) state <= LOAD;
                LOAD: begin
                    A[0][0]<=s00;
                    A[0][1]<=s01; A[1][0]<=s01;
                    A[0][2]<=s02; A[2][0]<=s02;
                    A[0][3]<=s03; A[3][0]<=s03;
                    A[0][4]<=s04; A[4][0]<=s04;
                    A[0][5]<=s05; A[5][0]<=s05;
                    A[0][6]<=s06; A[6][0]<=s06;
                    A[0][7]<=s07; A[7][0]<=s07;
                    A[1][1]<=s11;
                    A[1][2]<=s12; A[2][1]<=s12;
                    A[1][3]<=s13; A[3][1]<=s13;
                    A[1][4]<=s14; A[4][1]<=s14;
                    A[1][5]<=s15; A[5][1]<=s15;
                    A[1][6]<=s16; A[6][1]<=s16;
                    A[1][7]<=s17; A[7][1]<=s17;
                    A[2][2]<=s22;
                    A[2][3]<=s23; A[3][2]<=s23;
                    A[2][4]<=s24; A[4][2]<=s24;
                    A[2][5]<=s25; A[5][2]<=s25;
                    A[2][6]<=s26; A[6][2]<=s26;
                    A[2][7]<=s27; A[7][2]<=s27;
                    A[3][3]<=s33;
                    A[3][4]<=s34; A[4][3]<=s34;
                    A[3][5]<=s35; A[5][3]<=s35;
                    A[3][6]<=s36; A[6][3]<=s36;
                    A[3][7]<=s37; A[7][3]<=s37;
                    A[4][4]<=s44;
                    A[4][5]<=s45; A[5][4]<=s45;
                    A[4][6]<=s46; A[6][4]<=s46;
                    A[4][7]<=s47; A[7][4]<=s47;
                    A[5][5]<=s55;
                    A[5][6]<=s56; A[6][5]<=s56;
                    A[5][7]<=s57; A[7][5]<=s57;
                    A[6][6]<=s66;
                    A[6][7]<=s67; A[7][6]<=s67;
                    A[7][7]<=s77;
                    Vmat[0][0]<=32'sd65536; Vmat[0][1]<=0; Vmat[0][2]<=0; Vmat[0][3]<=0;
                    Vmat[0][4]<=0; Vmat[0][5]<=0; Vmat[0][6]<=0; Vmat[0][7]<=0;
                    Vmat[1][0]<=0; Vmat[1][1]<=32'sd65536; Vmat[1][2]<=0; Vmat[1][3]<=0;
                    Vmat[1][4]<=0; Vmat[1][5]<=0; Vmat[1][6]<=0; Vmat[1][7]<=0;
                    Vmat[2][0]<=0; Vmat[2][1]<=0; Vmat[2][2]<=32'sd65536; Vmat[2][3]<=0;
                    Vmat[2][4]<=0; Vmat[2][5]<=0; Vmat[2][6]<=0; Vmat[2][7]<=0;
                    Vmat[3][0]<=0; Vmat[3][1]<=0; Vmat[3][2]<=0; Vmat[3][3]<=32'sd65536;
                    Vmat[3][4]<=0; Vmat[3][5]<=0; Vmat[3][6]<=0; Vmat[3][7]<=0;
                    Vmat[4][0]<=0; Vmat[4][1]<=0; Vmat[4][2]<=0; Vmat[4][3]<=0;
                    Vmat[4][4]<=32'sd65536; Vmat[4][5]<=0; Vmat[4][6]<=0; Vmat[4][7]<=0;
                    Vmat[5][0]<=0; Vmat[5][1]<=0; Vmat[5][2]<=0; Vmat[5][3]<=0;
                    Vmat[5][4]<=0; Vmat[5][5]<=32'sd65536; Vmat[5][6]<=0; Vmat[5][7]<=0;
                    Vmat[6][0]<=0; Vmat[6][1]<=0; Vmat[6][2]<=0; Vmat[6][3]<=0;
                    Vmat[6][4]<=0; Vmat[6][5]<=0; Vmat[6][6]<=32'sd65536; Vmat[6][7]<=0;
                    Vmat[7][0]<=0; Vmat[7][1]<=0; Vmat[7][2]<=0; Vmat[7][3]<=0;
                    Vmat[7][4]<=0; Vmat[7][5]<=0; Vmat[7][6]<=0; Vmat[7][7]<=32'sd65536;
                    sweep_cnt <= 0; p <= 0; q <= 1; state <= PAIR;
                end
                PAIR: begin
                    app = A[p][p]; aqq = A[q][q]; apq = A[p][q];
                    if (apq == 0) state <= NEXT;
                    else begin
                        diff = app - aqq;
                        sqrt_n <= diff*diff + ((apq*apq)<<2);
                        sl <= 0; sh <= 32'hFFFFFFFF; sans <= 0; siter <= 0;
                        sqrt_run <= 1; retst <= AFT1; state <= SQRT;
                    end
                end
                SQRT: if (siter == 6'd32) begin sqrt_run <= 0; state <= retst; end
                AFT1: begin
                    sumv = app + aqq;
                    A[p][p] <= (sumv + $signed({32'd0,sans})) >>> 1;
                    A[q][q] <= (sumv - $signed({32'd0,sans})) >>> 1;
                    A[p][q] <= 0; A[q][p] <= 0;
                    den = ({32'd0,sans} << 1); if (den == 0) den = 64'd1;
                    num_c = $signed({32'd0,sans}) + diff;
                    num_s = $signed({32'd0,sans}) - diff;
                    if (num_c < 0) num_c = 0; if (num_s < 0) num_s = 0;
                    sqrt_n <= (64'd65536 * 64'd65536 * num_c) / den;
                    sl <= 0; sh <= 32'hFFFFFFFF; sans <= 0; siter <= 0;
                    sqrt_run <= 1; retst <= AFT2; state <= SQRT;
                end
                AFT2: begin
                    c <= sans;
                    sqrt_n <= (64'd65536 * 64'd65536 * num_s) / den;
                    sl <= 0; sh <= 32'hFFFFFFFF; sans <= 0; siter <= 0;
                    sqrt_run <= 1; retst <= SETS; state <= SQRT;
                end
                SETS: begin
                    s <= (apq < 0) ? -$signed(sans) : $signed(sans);
                    k <= 0; state <= APK;
                end
APK: begin
    tp = {{32{Vmat[k][p][31]}}, Vmat[k][p]};
    tq = {{32{Vmat[k][q][31]}}, Vmat[k][q]};
    Vmat[k][p] <= ( $signed({{32{c[31]}},c})*tp
                  - $signed({{32{s[31]}},s})*tq
                  + 64'sd32768 ) >>> 16;
    Vmat[k][q] <= ( $signed({{32{s[31]}},s})*tp
                  + $signed({{32{c[31]}},c})*tq
                  + 64'sd32768 ) >>> 16;
    if ((k != p) && (k != q)) begin
        tp = {{32{A[k][p][31]}}, A[k][p]};
        tq = {{32{A[k][q][31]}}, A[k][q]};
        A[k][p] <= ( $signed({{32{c[31]}},c})*tp
                   - $signed({{32{s[31]}},s})*tq
                   + 64'sd32768 ) >>> 16;
        A[p][k] <= ( $signed({{32{c[31]}},c})*tp
                   - $signed({{32{s[31]}},s})*tq
                   + 64'sd32768 ) >>> 16;
        A[k][q] <= ( $signed({{32{s[31]}},s})*tp
                   + $signed({{32{c[31]}},c})*tq
                   + 64'sd32768 ) >>> 16;
        A[q][k] <= ( $signed({{32{s[31]}},s})*tp
                   + $signed({{32{c[31]}},c})*tq
                   + 64'sd32768 ) >>> 16;
    end
    if (k == 3'd7) state <= NEXT; else k <= k + 1'b1;
end
                NEXT: begin
                    if (q < 3'd7) begin q <= q + 1'b1; state <= PAIR;
                    end else if (p < 3'd6) begin p <= p + 1'b1; q <= p + 3'd2; state <= PAIR;
                    end else if (sweep_cnt < 4'd7) begin
                        sweep_cnt <= sweep_cnt + 1'b1; p <= 0; q <= 1; state <= PAIR;
                    end else begin fin_i <= 0; state <= FIN0; end
                end
                FIN0: begin
                    d0<=(A[0][0]<0)?0:A[0][0]; d1<=(A[1][1]<0)?0:A[1][1];
                    d2<=(A[2][2]<0)?0:A[2][2]; d3<=(A[3][3]<0)?0:A[3][3];
                    d4<=(A[4][4]<0)?0:A[4][4]; d5<=(A[5][5]<0)?0:A[5][5];
                    d6<=(A[6][6]<0)?0:A[6][6]; d7<=(A[7][7]<0)?0:A[7][7];
                    V00<=Vmat[0][0];V01<=Vmat[0][1];V02<=Vmat[0][2];V03<=Vmat[0][3];
                    V04<=Vmat[0][4];V05<=Vmat[0][5];V06<=Vmat[0][6];V07<=Vmat[0][7];
                    V10<=Vmat[1][0];V11<=Vmat[1][1];V12<=Vmat[1][2];V13<=Vmat[1][3];
                    V14<=Vmat[1][4];V15<=Vmat[1][5];V16<=Vmat[1][6];V17<=Vmat[1][7];
                    V20<=Vmat[2][0];V21<=Vmat[2][1];V22<=Vmat[2][2];V23<=Vmat[2][3];
                    V24<=Vmat[2][4];V25<=Vmat[2][5];V26<=Vmat[2][6];V27<=Vmat[2][7];
                    V30<=Vmat[3][0];V31<=Vmat[3][1];V32<=Vmat[3][2];V33<=Vmat[3][3];
                    V34<=Vmat[3][4];V35<=Vmat[3][5];V36<=Vmat[3][6];V37<=Vmat[3][7];
                    V40<=Vmat[4][0];V41<=Vmat[4][1];V42<=Vmat[4][2];V43<=Vmat[4][3];
                    V44<=Vmat[4][4];V45<=Vmat[4][5];V46<=Vmat[4][6];V47<=Vmat[4][7];
                    V50<=Vmat[5][0];V51<=Vmat[5][1];V52<=Vmat[5][2];V53<=Vmat[5][3];
                    V54<=Vmat[5][4];V55<=Vmat[5][5];V56<=Vmat[5][6];V57<=Vmat[5][7];
                    V60<=Vmat[6][0];V61<=Vmat[6][1];V62<=Vmat[6][2];V63<=Vmat[6][3];
                    V64<=Vmat[6][4];V65<=Vmat[6][5];V66<=Vmat[6][6];V67<=Vmat[6][7];
                    V70<=Vmat[7][0];V71<=Vmat[7][1];V72<=Vmat[7][2];V73<=Vmat[7][3];
                    V74<=Vmat[7][4];V75<=Vmat[7][5];V76<=Vmat[7][6];V77<=Vmat[7][7];
                    sqrt_n <= {32'd0,(A[0][0]<0)?32'd0:A[0][0]};
                    sl <= 0; sh <= 32'hFFFFFFFF; sans <= 0; siter <= 0;
                    sqrt_run <= 1; fin_i <= 0; retst <= FIN1; state <= SQRT;
                end
                FIN1: begin
                    if (sans == 32'd0) begin
                        case (fin_i)
                            0: inv_sqrt0<=0; 1: inv_sqrt1<=0; 2: inv_sqrt2<=0; 3: inv_sqrt3<=0;
                            4: inv_sqrt4<=0; 5: inv_sqrt5<=0; 6: inv_sqrt6<=0; default: inv_sqrt7<=0;
                        endcase
                    end else begin
                        case (fin_i)
                            0: inv_sqrt0<=32'd65536/sans; 1: inv_sqrt1<=32'd65536/sans;
                            2: inv_sqrt2<=32'd65536/sans; 3: inv_sqrt3<=32'd65536/sans;
                            4: inv_sqrt4<=32'd65536/sans; 5: inv_sqrt5<=32'd65536/sans;
                            6: inv_sqrt6<=32'd65536/sans; default: inv_sqrt7<=32'd65536/sans;
                        endcase
                    end
                    if (fin_i == 3'd7) state <= DONEST;
                    else begin
                        fin_i <= fin_i + 1'b1;
                        case (fin_i)
                            0: sqrt_n <= {32'd0,(A[1][1]<0)?32'd0:A[1][1]};
                            1: sqrt_n <= {32'd0,(A[2][2]<0)?32'd0:A[2][2]};
                            2: sqrt_n <= {32'd0,(A[3][3]<0)?32'd0:A[3][3]};
                            3: sqrt_n <= {32'd0,(A[4][4]<0)?32'd0:A[4][4]};
                            4: sqrt_n <= {32'd0,(A[5][5]<0)?32'd0:A[5][5]};
                            5: sqrt_n <= {32'd0,(A[6][6]<0)?32'd0:A[6][6]};
                            default: sqrt_n <= {32'd0,(A[7][7]<0)?32'd0:A[7][7]};
                        endcase
                        sl <= 0; sh <= 32'hFFFFFFFF; sans <= 0; siter <= 0;
                        sqrt_run <= 1; retst <= FIN1; state <= SQRT;
                    end
                end
                DONEST: begin done <= 1'b1; state <= IDLE; end
                default: state <= IDLE;
            endcase
        end
    end
endmodule