`timescale 1ns / 1ps
module tb_jacobi_8x8_offdiag;
    reg clk, reset, start;
    wire done;
    wire signed [31:0] d0,d1,d2,d3,d4,d5,d6,d7;
    wire signed [31:0] inv0,inv1,inv2,inv3,inv4,inv5,inv6,inv7;
    wire signed [31:0] V00,V01,V10,V11,V22;

    jacobi_8x8 dut (
        .clk(clk), .reset(reset), .start(start),
        .s00(32'sd5),
        .s01(32'sd3), .s02(0),.s03(0),.s04(0),.s05(0),.s06(0),.s07(0),
        .s11(32'sd5),
        .s12(0),.s13(0),.s14(0),.s15(0),.s16(0),.s17(0),
        .s22(32'sd36),
        .s23(0),.s24(0),.s25(0),.s26(0),.s27(0),
        .s33(32'sd49),
        .s34(0),.s35(0),.s36(0),.s37(0),
        .s44(32'sd64),
        .s45(0),.s46(0),.s47(0),
        .s55(32'sd81),
        .s56(0),.s57(0),
        .s66(32'sd100),
        .s67(0),
        .s77(32'sd121),
        .done(done),
        .d0(d0),.d1(d1),.d2(d2),.d3(d3),.d4(d4),.d5(d5),.d6(d6),.d7(d7),
        .inv_sqrt0(inv0),.inv_sqrt1(inv1),.inv_sqrt2(inv2),.inv_sqrt3(inv3),
        .inv_sqrt4(inv4),.inv_sqrt5(inv5),.inv_sqrt6(inv6),.inv_sqrt7(inv7),
        .V00(V00),.V01(V01),.V02(),.V03(),.V04(),.V05(),.V06(),.V07(),
        .V10(V10),.V11(V11),.V12(),.V13(),.V14(),.V15(),.V16(),.V17(),
        .V20(),.V21(),.V22(V22),.V23(),.V24(),.V25(),.V26(),.V27(),
        .V30(),.V31(),.V32(),.V33(),.V34(),.V35(),.V36(),.V37(),
        .V40(),.V41(),.V42(),.V43(),.V44(),.V45(),.V46(),.V47(),
        .V50(),.V51(),.V52(),.V53(),.V54(),.V55(),.V56(),.V57(),
        .V60(),.V61(),.V62(),.V63(),.V64(),.V65(),.V66(),.V67(),
        .V70(),.V71(),.V72(),.V73(),.V74(),.V75(),.V76(),.V77()
    );

    always #5 clk = ~clk;

    function integer abs32;
        input integer x;
        begin
            abs32 = (x<0) ? -x : x;
        end
    endfunction

    initial begin
        clk=0; reset=1; start=0;
        repeat(10) @(posedge clk);
        reset=0;
        repeat(5) @(posedge clk);
        start=1; @(posedge clk); start=0;
        wait(done);
        @(posedge clk);
        $display("d0=%0d d1=%0d  (expect 8 and 2, any order)", d0, d1);
        $display("d2=%0d (expect 36)", d2);
        $display("inv0=%0d inv1=%0d", inv0, inv1);
        $display("  expect 23170 (1/sqrt8) and 46340 (1/sqrt2), any order");
        $display("V00=%0d V10=%0d V01=%0d V11=%0d", V00, V10, V01, V11);
        $display("  |V| for 45deg columns expect ~46341");
        if ( ((d0==8 && d1==2) || (d0==2 && d1==8)) && d2==36 &&
             abs32(V00)>40000 && abs32(V10)>40000 )
            $display(">>> JACOBI OFFDIAG TEST PASS");
        else
            $display(">>> JACOBI OFFDIAG TEST FAIL");
        #50 $finish;
    end
endmodule