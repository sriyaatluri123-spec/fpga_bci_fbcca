`timescale 1ns / 1ps
module form_matrix_M (
    input  wire clk,
    input  wire reset,
    input  wire start,
    input  wire signed [31:0] V00, V01, V02, V03, V04, V05, V06, V07,
    input  wire signed [31:0] V10, V11, V12, V13, V14, V15, V16, V17,
    input  wire signed [31:0] V20, V21, V22, V23, V24, V25, V26, V27,
    input  wire signed [31:0] V30, V31, V32, V33, V34, V35, V36, V37,
    input  wire signed [31:0] V40, V41, V42, V43, V44, V45, V46, V47,
    input  wire signed [31:0] V50, V51, V52, V53, V54, V55, V56, V57,
    input  wire signed [31:0] V60, V61, V62, V63, V64, V65, V66, V67,
    input  wire signed [31:0] V70, V71, V72, V73, V74, V75, V76, V77,
    input  wire signed [31:0] inv0, inv1, inv2, inv3, inv4, inv5, inv6, inv7,
    input  wire signed [31:0] Sxy0_sin, Sxy0_cos,
    input  wire signed [31:0] Sxy1_sin, Sxy1_cos,
    input  wire signed [31:0] Sxy2_sin, Sxy2_cos,
    input  wire signed [31:0] Sxy3_sin, Sxy3_cos,
    input  wire signed [31:0] Sxy4_sin, Sxy4_cos,
    input  wire signed [31:0] Sxy5_sin, Sxy5_cos,
    input  wire signed [31:0] Sxy6_sin, Sxy6_cos,
    input  wire signed [31:0] Sxy7_sin, Sxy7_cos,
    input  wire signed [31:0] inv_syy00,
    input  wire signed [31:0] inv_syy01,
    input  wire signed [31:0] inv_syy11,
    output reg  done,
    output reg  signed [31:0] m0_0, m1_0, m2_0, m3_0, m4_0, m5_0, m6_0, m7_0,
    output reg  signed [31:0] m0_1, m1_1, m2_1, m3_1, m4_1, m5_1, m6_1, m7_1
);
    reg signed [31:0] Vmat [0:7][0:7];
    reg signed [31:0] invv [0:7];
    reg signed [31:0] W    [0:7][0:7];
    reg signed [31:0] Ssin [0:7];
    reg signed [31:0] Scos [0:7];
    reg signed [63:0] acc, accs, accc, term;
    reg [2:0] i, j, k;
    reg [2:0] state;
    localparam IDLE=0, LOAD=1, WCALC=2, MCALC=3, MIX=4, FINISH=5;
    localparam M_OUT_SHIFT = 20;

    function signed [31:0] sat32;
        input signed [63:0] v;
        begin
            if (v >  64'sd2147483647) sat32 = 32'sd2147483647;
            else if (v < -64'sd2147483648) sat32 = -32'sd2147483648;
            else sat32 = v[31:0];
        end
    endfunction

    function signed [63:0] mul32;
        input signed [31:0] a, b;
        begin
            mul32 = $signed({{32{a[31]}}, a}) * $signed({{32{b[31]}}, b});
        end
    endfunction
function signed [63:0] wterm;
    input signed [31:0] vik, vjk, invk;
    begin
        wterm = mul32(vik, vjk);
        wterm = (wterm >>> 8) * $signed({{32{invk[31]}}, invk});
        wterm = wterm >>> 8;
    end
endfunction

    function signed [31:0] pack2;
        input signed [63:0] ws, wc;
        input signed [31:0] a, b;
        reg signed [95:0] p;
        begin
            p = {{32{ws[63]}}, ws} * {{64{a[31]}}, a}
              + {{32{wc[63]}}, wc} * {{64{b[31]}}, b};
            pack2 = sat32(p >>> M_OUT_SHIFT);
        end
    endfunction

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE; done <= 0;
            i<=0; j<=0; k<=0; acc<=0; accs<=0; accc<=0;
            m0_0<=0;m1_0<=0;m2_0<=0;m3_0<=0;m4_0<=0;m5_0<=0;m6_0<=0;m7_0<=0;
            m0_1<=0;m1_1<=0;m2_1<=0;m3_1<=0;m4_1<=0;m5_1<=0;m6_1<=0;m7_1<=0;
        end else begin
            done <= 0;
            case (state)
                IDLE: if (start) state <= LOAD;

                LOAD: begin
                    Vmat[0][0]<=V00; Vmat[0][1]<=V01; Vmat[0][2]<=V02; Vmat[0][3]<=V03;
                    Vmat[0][4]<=V04; Vmat[0][5]<=V05; Vmat[0][6]<=V06; Vmat[0][7]<=V07;
                    Vmat[1][0]<=V10; Vmat[1][1]<=V11; Vmat[1][2]<=V12; Vmat[1][3]<=V13;
                    Vmat[1][4]<=V14; Vmat[1][5]<=V15; Vmat[1][6]<=V16; Vmat[1][7]<=V17;
                    Vmat[2][0]<=V20; Vmat[2][1]<=V21; Vmat[2][2]<=V22; Vmat[2][3]<=V23;
                    Vmat[2][4]<=V24; Vmat[2][5]<=V25; Vmat[2][6]<=V26; Vmat[2][7]<=V27;
                    Vmat[3][0]<=V30; Vmat[3][1]<=V31; Vmat[3][2]<=V32; Vmat[3][3]<=V33;
                    Vmat[3][4]<=V34; Vmat[3][5]<=V35; Vmat[3][6]<=V36; Vmat[3][7]<=V37;
                    Vmat[4][0]<=V40; Vmat[4][1]<=V41; Vmat[4][2]<=V42; Vmat[4][3]<=V43;
                    Vmat[4][4]<=V44; Vmat[4][5]<=V45; Vmat[4][6]<=V46; Vmat[4][7]<=V47;
                    Vmat[5][0]<=V50; Vmat[5][1]<=V51; Vmat[5][2]<=V52; Vmat[5][3]<=V53;
                    Vmat[5][4]<=V54; Vmat[5][5]<=V55; Vmat[5][6]<=V56; Vmat[5][7]<=V57;
                    Vmat[6][0]<=V60; Vmat[6][1]<=V61; Vmat[6][2]<=V62; Vmat[6][3]<=V63;
                    Vmat[6][4]<=V64; Vmat[6][5]<=V65; Vmat[6][6]<=V66; Vmat[6][7]<=V67;
                    Vmat[7][0]<=V70; Vmat[7][1]<=V71; Vmat[7][2]<=V72; Vmat[7][3]<=V73;
                    Vmat[7][4]<=V74; Vmat[7][5]<=V75; Vmat[7][6]<=V76; Vmat[7][7]<=V77;
                    invv[0]<=inv0; invv[1]<=inv1; invv[2]<=inv2; invv[3]<=inv3;
                    invv[4]<=inv4; invv[5]<=inv5; invv[6]<=inv6; invv[7]<=inv7;
                    Ssin[0]<=Sxy0_sin; Ssin[1]<=Sxy1_sin; Ssin[2]<=Sxy2_sin; Ssin[3]<=Sxy3_sin;
                    Ssin[4]<=Sxy4_sin; Ssin[5]<=Sxy5_sin; Ssin[6]<=Sxy6_sin; Ssin[7]<=Sxy7_sin;
                    Scos[0]<=Sxy0_cos; Scos[1]<=Sxy1_cos; Scos[2]<=Sxy2_cos; Scos[3]<=Sxy3_cos;
                    Scos[4]<=Sxy4_cos; Scos[5]<=Sxy5_cos; Scos[6]<=Sxy6_cos; Scos[7]<=Sxy7_cos;
                    i<=0; j<=0; k<=0; acc<=0;
                   // $display("LOAD V00=%0d inv0=%0d p=%0d q=%0d r=%0d Sxy0s=%0d",
     //    V00, inv0, inv_syy00, inv_syy01, inv_syy11, Sxy0_sin);
                    state <= WCALC;
                    
                end

                WCALC: begin
                    term = wterm(Vmat[i][k], Vmat[j][k], invv[k]);
                    if (k == 0)
                        acc <= term;
                    else if (k < 7)
                        acc <= acc + term;
                    else begin
                        W[i][j] <= sat32(acc + term);
                        k <= 0;
                        acc <= 0;
                        if (j == 7) begin
                            j <= 0;
                            if (i == 7) begin
                                i <= 0;
                                state <= MCALC;
                            end else
                                i <= i + 1;
                        end else
                            j <= j + 1;
                    end
                    if (k < 7) k <= k + 1;
                end

                MCALC: begin
                    if (j == 0)
                        term = mul32(W[i][k], Ssin[k]);
                    else
                        term = mul32(W[i][k], Scos[k]);
                    if (k == 0)
                        acc <= term;
                    else if (k < 7)
                        acc <= acc + term;
                    else begin
                        if (j == 0) begin
                            accs <= acc + term;
                            j <= 1; k <= 0; acc <= 0;
                        end else begin
                            accc <= acc + term;
                            k <= 0; acc <= 0;
                            state <= MIX;
                        end
                    end
                    if (k < 7) k <= k + 1;
                end

                MIX: begin
                    case (i)
                        3'd0: begin
                            m0_0 <= pack2(accs, accc, inv_syy00, inv_syy01);
                            m0_1 <= pack2(accs, accc, inv_syy01, inv_syy11);
                        end
                        3'd1: begin
                            m1_0 <= pack2(accs, accc, inv_syy00, inv_syy01);
                            m1_1 <= pack2(accs, accc, inv_syy01, inv_syy11);
                        end
                        3'd2: begin
                            m2_0 <= pack2(accs, accc, inv_syy00, inv_syy01);
                            m2_1 <= pack2(accs, accc, inv_syy01, inv_syy11);
                        end
                        3'd3: begin
                            m3_0 <= pack2(accs, accc, inv_syy00, inv_syy01);
                            m3_1 <= pack2(accs, accc, inv_syy01, inv_syy11);
                        end
                        3'd4: begin
                            m4_0 <= pack2(accs, accc, inv_syy00, inv_syy01);
                            m4_1 <= pack2(accs, accc, inv_syy01, inv_syy11);
                        end
                        3'd5: begin
                            m5_0 <= pack2(accs, accc, inv_syy00, inv_syy01);
                            m5_1 <= pack2(accs, accc, inv_syy01, inv_syy11);
                        end
                        3'd6: begin
                            m6_0 <= pack2(accs, accc, inv_syy00, inv_syy01);
                            m6_1 <= pack2(accs, accc, inv_syy01, inv_syy11);
                        end
                        default: begin
                            m7_0 <= pack2(accs, accc, inv_syy00, inv_syy01);
                            m7_1 <= pack2(accs, accc, inv_syy01, inv_syy11);
                        end
                    endcase
                    j <= 0; k <= 0; acc <= 0;
                    if (i == 7) state <= FINISH;
                    else begin i <= i + 1; state <= MCALC; end
                end
FINISH: begin
    done <= 1;
   // $display("[%0t] FORM_M m0_0=%0d m0_1=%0d m7_0=%0d m7_1=%0d",
        //     $time, m0_0, m0_1, m7_0, m7_1);
    state <= IDLE;
end
            endcase
        end
    end
endmodule