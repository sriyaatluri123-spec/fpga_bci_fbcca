`timescale 1ns / 1ps

module tb_cordic;

    reg                clk;
    reg                reset;
    reg                start;
    reg  [15:0]        angle_in;

    wire signed [15:0] sin_out;
    wire signed [15:0] cos_out;
    wire               busy;
    wire               done;

    // DUT
    cordic dut (
        .clk      (clk),
        .reset    (reset),
        .start    (start),
        .angle_in (angle_in),
        .sin_out  (sin_out),
        .cos_out  (cos_out),
        .busy     (busy),
        .done     (done)
    );

    // Clock
    always #5 clk = ~clk;

    //--------------------------------------------------
    // Task to test one angle
    //--------------------------------------------------
    task test_angle;
        input [15:0] angle;
        input [8*15:1] name;
        begin
            @(negedge clk);
            angle_in = angle;
            start    = 1;
            @(negedge clk);
            start    = 0;

            wait(done == 1);
            $display("%-12s | Angle = %h | SIN = %h (%6d) | COS = %h (%6d)",
                     name, angle, sin_out, sin_out, cos_out, cos_out);

            repeat(5) @(posedge clk);
        end
    endtask

    //--------------------------------------------------
    // Main
    //--------------------------------------------------
    initial begin
        clk      = 0;
        reset    = 1;
        start    = 0;
        angle_in = 0;

        repeat(15) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("==============================================================");
        $display("                 FULL CORDIC QUADRANT TEST");
        $display("==============================================================");
        $display("Name         | Angle      | SIN              | COS");
        $display("--------------------------------------------------------------");

        // Quadrant 1
        test_angle(16'h0000, "0 deg");
        test_angle(16'h2000, "45 deg");
        test_angle(16'h4000, "90 deg");

        // Quadrant 2
        test_angle(16'h6000, "135 deg");
        test_angle(16'h8000, "180 deg");

        // Quadrant 3
        test_angle(16'hA000, "225 deg");
        test_angle(16'hC000, "270 deg");

        // Quadrant 4
        test_angle(16'hE000, "315 deg");
        test_angle(16'hFFFF, "≈360 deg");

        $display("==============================================================");
        $display("                      TEST FINISHED");
        $display("==============================================================");
        #50;
        $finish;
    end

endmodule