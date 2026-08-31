`timescale 1ns / 1ps
module tb_form_matrix_M;
    reg clk, reset, start;
    reg signed [31:0] V00,V01,V02,V03,V04,V05,V06,V07;
    reg signed [31:0] V10,V11,V12,V13,V14,V15,V16,V17;
    reg signed [31:0] V20,V21,V22,V23,V24,V25,V26,V27;
    reg signed [31:0] V30,V31,V32,V33,V34,V35,V36,V37;
    reg signed [31:0] V40,V41,V42,V43,V44,V45,V46,V47;
    reg signed [31:0] V50,V51,V52,V53,V54,V55,V56,V57;
    reg signed [31:0] V60,V61,V62,V63,V64,V65,V66,V67;
    reg signed [31:0] V70,V71,V72,V73,V74,V75,V76,V77;
    reg signed [31:0] inv0,inv1,inv2,inv3,inv4,inv5,inv6,inv7;
    reg signed [31:0] Sxy0_sin,Sxy0_cos,Sxy1_sin,Sxy1_cos;
    reg signed [31:0] Sxy2_sin,Sxy2_cos,Sxy3_sin,Sxy3_cos;
    reg signed [31:0] Sxy4_sin,Sxy4_cos,Sxy5_sin,Sxy5_cos;
    reg signed [31:0] Sxy6_sin,Sxy6_cos,Sxy7_sin,Sxy7_cos;
    reg signed [31:0] inv_syy00, inv_syy01, inv_syy11;
    wire done;
    wire signed [31:0] m0_0,m1_0,m2_0,m3_0,m4_0,m5_0,m6_0,m7_0;
    wire signed [31:0] m0_1,m1_1,m2_1,m3_1,m4_1,m5_1,m6_1,m7_1;

    form_matrix_M dut (
        .clk(clk), .reset(reset), .start(start),
        .V00(V00),.V01(V01),.V02(V02),.V03(V03),.V04(V04),.V05(V05),.V06(V06),.V07(V07),
        .V10(V10),.V11(V11),.V12(V12),.V13(V13),.V14(V14),.V15(V15),.V16(V16),.V17(V17),
        .V20(V20),.V21(V21),.V22(V22),.V23(V23),.V24(V24),.V25(V25),.V26(V26),.V27(V27),
        .V30(V30),.V31(V31),.V32(V32),.V33(V33),.V34(V34),.V35(V35),.V36(V36),.V37(V37),
        .V40(V40),.V41(V41),.V42(V42),.V43(V43),.V44(V44),.V45(V45),.V46(V46),.V47(V47),
        .V50(V50),.V51(V51),.V52(V52),.V53(V53),.V54(V54),.V55(V55),.V56(V56),.V57(V57),
        .V60(V60),.V61(V61),.V62(V62),.V63(V63),.V64(V64),.V65(V65),.V66(V66),.V67(V67),
        .V70(V70),.V71(V71),.V72(V72),.V73(V73),.V74(V74),.V75(V75),.V76(V76),.V77(V77),
        .inv0(inv0),.inv1(inv1),.inv2(inv2),.inv3(inv3),
        .inv4(inv4),.inv5(inv5),.inv6(inv6),.inv7(inv7),
        .Sxy0_sin(Sxy0_sin),.Sxy0_cos(Sxy0_cos),
        .Sxy1_sin(Sxy1_sin),.Sxy1_cos(Sxy1_cos),
        .Sxy2_sin(Sxy2_sin),.Sxy2_cos(Sxy2_cos),
        .Sxy3_sin(Sxy3_sin),.Sxy3_cos(Sxy3_cos),
        .Sxy4_sin(Sxy4_sin),.Sxy4_cos(Sxy4_cos),
        .Sxy5_sin(Sxy5_sin),.Sxy5_cos(Sxy5_cos),
        .Sxy6_sin(Sxy6_sin),.Sxy6_cos(Sxy6_cos),
        .Sxy7_sin(Sxy7_sin),.Sxy7_cos(Sxy7_cos),
        .inv_syy00(inv_syy00), .inv_syy01(inv_syy01), .inv_syy11(inv_syy11),
        .done(done),
        .m0_0(m0_0),.m1_0(m1_0),.m2_0(m2_0),.m3_0(m3_0),
        .m4_0(m4_0),.m5_0(m5_0),.m6_0(m6_0),.m7_0(m7_0),
        .m0_1(m0_1),.m1_1(m1_1),.m2_1(m2_1),.m3_1(m3_1),
        .m4_1(m4_1),.m5_1(m5_1),.m6_1(m6_1),.m7_1(m7_1)
    );

    always #5 clk = ~clk;

    integer cyc;

    initial begin
        clk=0; reset=1; start=0;
        V00=0;V01=0;V02=0;V03=0;V04=0;V05=0;V06=0;V07=0;
        V10=0;V11=0;V12=0;V13=0;V14=0;V15=0;V16=0;V17=0;
        V20=0;V21=0;V22=0;V23=0;V24=0;V25=0;V26=0;V27=0;
        V30=0;V31=0;V32=0;V33=0;V34=0;V35=0;V36=0;V37=0;
        V40=0;V41=0;V42=0;V43=0;V44=0;V45=0;V46=0;V47=0;
        V50=0;V51=0;V52=0;V53=0;V54=0;V55=0;V56=0;V57=0;
        V60=0;V61=0;V62=0;V63=0;V64=0;V65=0;V66=0;V67=0;
        V70=0;V71=0;V72=0;V73=0;V74=0;V75=0;V76=0;V77=0;
        inv0=0;inv1=0;inv2=0;inv3=0;inv4=0;inv5=0;inv6=0;inv7=0;
        Sxy0_sin=0;Sxy0_cos=0;Sxy1_sin=0;Sxy1_cos=0;
        Sxy2_sin=0;Sxy2_cos=0;Sxy3_sin=0;Sxy3_cos=0;
        Sxy4_sin=0;Sxy4_cos=0;Sxy5_sin=0;Sxy5_cos=0;
        Sxy6_sin=0;Sxy6_cos=0;Sxy7_sin=0;Sxy7_cos=0;
        inv_syy00=0; inv_syy01=0; inv_syy11=0;
        repeat(10) @(posedge clk);
        reset=0;

        // V = I * 65536 (Q16 1.0), inv = 65536
        V00=32'sd65536; V11=32'sd65536; V22=32'sd65536; V33=32'sd65536;
        V44=32'sd65536; V55=32'sd65536; V66=32'sd65536; V77=32'sd65536;
        inv0=32'sd65536; inv1=32'sd65536; inv2=32'sd65536; inv3=32'sd65536;
        inv4=32'sd65536; inv5=32'sd65536; inv6=32'sd65536; inv7=32'sd65536;
        Sxy0_sin=32'sd1000; Sxy0_cos=32'sd0;
        Sxy1_sin=0; Sxy2_sin=0; Sxy3_sin=0; Sxy4_sin=0;
        Sxy5_sin=0; Sxy6_sin=0; Sxy7_sin=0;
        Sxy1_cos=0; Sxy2_cos=0; Sxy3_cos=0; Sxy4_cos=0;
        Sxy5_cos=0; Sxy6_cos=0; Sxy7_cos=32'sd2000;
        inv_syy00=32'sd65536;
        inv_syy01=32'sd0;
        inv_syy11=32'sd65536;

        $display("=== form_matrix_M standalone ===");
        @(posedge clk);
        start=1;
        @(posedge clk);
        start=0;

        for (cyc=0; cyc<5000; cyc=cyc+1) begin
            @(posedge clk);
            if (done) begin
                $display("done at cycle %0d", cyc);
                $display("m0_0=%0d m1_0=%0d m2_0=%0d m3_0=%0d", m0_0,m1_0,m2_0,m3_0);
                $display("m4_0=%0d m5_0=%0d m6_0=%0d m7_0=%0d", m4_0,m5_0,m6_0,m7_0);
                $display("m0_1=%0d m1_1=%0d m2_1=%0d m3_1=%0d", m0_1,m1_1,m2_1,m3_1);
                $display("m4_1=%0d m5_1=%0d m6_1=%0d m7_1=%0d", m4_1,m5_1,m6_1,m7_1);
                $display("EXPECT m0_0=1000  m7_1=2000  others=0");
                if ((m0_0==32'sd1000) && (m7_1==32'sd2000) &&
                    (m1_0==0)&&(m0_1==0)&&(m7_0==0))
                    $display(">>> FORM_M PASS <<<");
                else
                    $display(">>> FORM_M FAIL <<<");
                $finish;
            end
        end
        $display("TIMEOUT form_M done never rose");
        $finish;
    end
endmodule