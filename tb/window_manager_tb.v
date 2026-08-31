`timescale 1ns / 1ps

module tb_window_manager;

    reg clk;
    reg reset;

    // Trial Buffer signals
    reg [2:0]  window_sel;
    reg        trial_start;
    reg [23:0] sample_ch0, sample_ch1, sample_ch2, sample_ch3;
    reg [23:0] sample_ch4, sample_ch5, sample_ch6, sample_ch7;
    reg        sample_valid;

    wire [10:0] write_ptr;
    wire        trial_full;
    wire [10:0] max_samples;

    // Window Manager signals
    reg         start_window;
    wire [10:0] read_addr;
    wire [23:0] read_ch0, read_ch1, read_ch2, read_ch3;
    wire [23:0] read_ch4, read_ch5, read_ch6, read_ch7;

    wire [23:0] out_ch0, out_ch1, out_ch2, out_ch3;
    wire [23:0] out_ch4, out_ch5, out_ch6, out_ch7;
    wire        data_valid;
    wire        window_done;

    //--------------------------------------------------
    // Instantiate Trial Buffer
    //--------------------------------------------------
    trial_buffer u_trial_buffer (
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

    //--------------------------------------------------
    // Instantiate Window Manager
    //--------------------------------------------------
    window_manager u_window_manager (
        .clk          (clk),
        .reset        (reset),
        .trial_full   (trial_full),
        .max_samples  (max_samples),
        .read_addr    (read_addr),
        .read_ch0     (read_ch0),
        .read_ch1     (read_ch1),
        .read_ch2     (read_ch2),
        .read_ch3     (read_ch3),
        .read_ch4     (read_ch4),
        .read_ch5     (read_ch5),
        .read_ch6     (read_ch6),
        .read_ch7     (read_ch7),
        .start_window (start_window),
        .out_ch0      (out_ch0),
        .out_ch1      (out_ch1),
        .out_ch2      (out_ch2),
        .out_ch3      (out_ch3),
        .out_ch4      (out_ch4),
        .out_ch5      (out_ch5),
        .out_ch6      (out_ch6),
        .out_ch7      (out_ch7),
        .data_valid   (data_valid),
        .window_done  (window_done)
    );

    // Clock
    always #5 clk = ~clk;

    //--------------------------------------------------
    // Task: Send one sample
    //--------------------------------------------------
    task send_sample;
        input [23:0] base;
        begin
            @(posedge clk);
            sample_ch0 = base + 0;
            sample_ch1 = base + 1;
            sample_ch2 = base + 2;
            sample_ch3 = base + 3;
            sample_ch4 = base + 4;
            sample_ch5 = base + 5;
            sample_ch6 = base + 6;
            sample_ch7 = base + 7;
            sample_valid = 1;

            @(posedge clk);
            sample_valid = 0;
        end
    endtask

    //--------------------------------------------------
    // Main Test
    //--------------------------------------------------
    integer i;
    integer received_count;

    initial begin
        clk = 0;
        reset = 1;
        window_sel = 3'd0;          // 1s → 250 samples
        trial_start = 0;
        start_window = 0;
        sample_valid = 0;
        received_count = 0;

        sample_ch0 = 0; sample_ch1 = 0; sample_ch2 = 0; sample_ch3 = 0;
        sample_ch4 = 0; sample_ch5 = 0; sample_ch6 = 0; sample_ch7 = 0;

        // Reset
        repeat(20) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("====================================================");
        $display("       Window Manager + Trial Buffer Test");
        $display("====================================================");

        // 1. Start new trial
        $display("Starting new trial...");
        trial_start = 1;
        @(posedge clk);
        trial_start = 0;

        // 2. Fill buffer with 250 samples
        $display("Filling Trial Buffer with 250 samples...");
        for (i = 0; i < 250; i = i + 1) begin
            send_sample(24'h1000 + i);
        end

        // 3. Wait until trial_full becomes 1
        wait (trial_full == 1);
        $display("Trial Buffer is FULL at time %0t", $time);
        $display("write_ptr = %0d | max_samples = %0d", write_ptr, max_samples);

        repeat(10) @(posedge clk);

        // 4. Start Window Manager
        $display("Pulsing start_window...");
        start_window = 1;
        @(posedge clk);
        start_window = 0;

        // 5. Collect samples
        received_count = 0;
        while (received_count < 250) begin
            @(posedge clk);
            if (data_valid) begin
                if (received_count < 5 || received_count >= 245) begin
                    $display("Sample %0d : Ch0=%h  Ch1=%h  Ch2=%h",
                             received_count, out_ch0, out_ch1, out_ch2);
                end
                received_count = received_count + 1;
            end
        end

        // 6. Wait for window_done
        wait (window_done == 1);
        $display("\nwindow_done received at time %0t", $time);
        $display("Total samples delivered = %0d", received_count);

        $display("====================================================");
        $display("                  TEST FINISHED");
        $display("====================================================");
        $finish;
    end

endmodule