`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.08.2026 16:59:32
// Design Name: 
// Module Name: buffer_trail_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


`timescale 1ns / 1ps

module tb_trial_buffer;

    reg clk;
    reg reset;

    // Control
    reg [2:0]  window_sel;
    reg        trial_start;

    // Sample inputs
    reg [23:0] sample_ch0, sample_ch1, sample_ch2, sample_ch3;
    reg [23:0] sample_ch4, sample_ch5, sample_ch6, sample_ch7;
    reg        sample_valid;

    // Read
    reg [10:0] read_addr;
    wire [23:0] read_ch0, read_ch1, read_ch2, read_ch3;
    wire [23:0] read_ch4, read_ch5, read_ch6, read_ch7;

    // Status
    wire [10:0] write_ptr;
    wire        trial_full;
    wire [10:0] max_samples;

    // Instantiate DUT
    trial_buffer dut (
        .clk         (clk),
        .reset       (reset),
        .window_sel  (window_sel),
        .trial_start (trial_start),
        .sample_ch0  (sample_ch0),
        .sample_ch1  (sample_ch1),
        .sample_ch2  (sample_ch2),
        .sample_ch3  (sample_ch3),
        .sample_ch4  (sample_ch4),
        .sample_ch5  (sample_ch5),
        .sample_ch6  (sample_ch6),
        .sample_ch7  (sample_ch7),
        .sample_valid(sample_valid),
        .read_addr   (read_addr),
        .read_ch0    (read_ch0),
        .read_ch1    (read_ch1),
        .read_ch2    (read_ch2),
        .read_ch3    (read_ch3),
        .read_ch4    (read_ch4),
        .read_ch5    (read_ch5),
        .read_ch6    (read_ch6),
        .read_ch7    (read_ch7),
        .write_ptr   (write_ptr),
        .trial_full  (trial_full),
        .max_samples (max_samples)
    );

    // Clock
    always #5 clk = ~clk;

    //--------------------------------------------------
    // Task: Send one set of 8 channel samples
    //--------------------------------------------------
    task send_sample;
        input [23:0] base_value;
        begin
            @(posedge clk);
            sample_ch0 = base_value + 0;
            sample_ch1 = base_value + 1;
            sample_ch2 = base_value + 2;
            sample_ch3 = base_value + 3;
            sample_ch4 = base_value + 4;
            sample_ch5 = base_value + 5;
            sample_ch6 = base_value + 6;
            sample_ch7 = base_value + 7;
            sample_valid = 1;

            @(posedge clk);
            sample_valid = 0;
        end
    endtask

    //--------------------------------------------------
    // Main Test
    //--------------------------------------------------
    integer i;

    initial begin
        clk = 0;
        reset = 1;
        window_sel = 3'd0;
        trial_start = 0;
        sample_valid = 0;
        read_addr = 0;

        sample_ch0 = 0; sample_ch1 = 0; sample_ch2 = 0; sample_ch3 = 0;
        sample_ch4 = 0; sample_ch5 = 0; sample_ch6 = 0; sample_ch7 = 0;

        // Reset
        repeat(10) @(posedge clk);
        reset = 0;
        repeat(5) @(posedge clk);

        $display("==============================================");
        $display("     Trial Buffer Test Started");
        $display("==============================================");

        //----------------------------------------------
        // Test 1: 1 second window (250 samples)
        //----------------------------------------------
        $display("\n--- Test 1: 1 second window (250 samples) ---");
        window_sel  = 3'd0;          // 1s → 250 samples
        trial_start = 1;
        @(posedge clk);
        trial_start = 0;

        for (i = 0; i < 260; i = i + 1) begin   // send a few extra
            send_sample(24'h1000 + i);
        end

        $display("write_ptr = %0d, trial_full = %b, max_samples = %0d", 
                  write_ptr, trial_full, max_samples);

        //----------------------------------------------
        // Test 2: 2 second window (500 samples)
        //----------------------------------------------
        $display("\n--- Test 2: 2 second window (500 samples) ---");
        window_sel  = 3'd1;          // 2s → 500 samples
        trial_start = 1;
        @(posedge clk);
        trial_start = 0;

        for (i = 0; i < 510; i = i + 1) begin
            send_sample(24'h2000 + i);
        end

        $display("write_ptr = %0d, trial_full = %b, max_samples = %0d", 
                  write_ptr, trial_full, max_samples);

        //----------------------------------------------
        // Test 3: Read back some values
        //----------------------------------------------
        $display("\n--- Reading back some stored values ---");
        read_addr = 11'd0;
        #10;
        $display("Addr 0 → Ch0=%h Ch1=%h Ch2=%h", read_ch0, read_ch1, read_ch2);

        read_addr = 11'd10;
        #10;
        $display("Addr 10 → Ch0=%h Ch1=%h Ch2=%h", read_ch0, read_ch1, read_ch2);

        $display("\n==============================================");
        $display("     Trial Buffer Test Finished");
        $display("==============================================");
        $finish;
    end

endmodule
