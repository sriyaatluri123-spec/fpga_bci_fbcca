`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.08.2026 00:55:56
// Design Name: 
// Module Name: sample_assembler_tb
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

module tb_sample_assembler;

    // Clock & Reset
    reg clk;
    reg reset;

    // UART TX signals
    reg         start_bit;
    reg  [7:0]  tx_data;
    wire        tx;
    wire        tx_busy;
    wire        tx_done;

    // UART RX signals
    wire [7:0]  rx_data;
    wire        rx_done;
    wire        rx_valid;

    // Sample Assembler signals
    wire [23:0] sample;
    wire        sample_valid;

    //--------------------------------------------------
    // Instantiations
    //--------------------------------------------------

    // UART TX
    uart_tx tx_inst (
        .tx_data   (tx_data),
        .clk       (clk),
        .reset     (reset),
        .start_bit (start_bit),
        .tx        (tx),
        .tx_busy   (tx_busy),
        .tx_done   (tx_done)
    );

    // UART RX (loopback)
    uart_rx rx_inst (
        .in        (tx),
        .clk       (clk),
        .reset     (reset),
        .rx_data   (rx_data),
        .rx_done   (rx_done),
        .rx_valid  (rx_valid)
    );

    // Sample Assembler
    sample_assembler dut (
        .clk          (clk),
        .reset        (reset),
        .rx_data      (rx_data),
        .rx_done      (rx_done),
        .sample       (sample),
        .sample_valid (sample_valid)
    );

    // 100 MHz clock
    always #5 clk = ~clk;

    //--------------------------------------------------
    // Task: Send one byte through UART
    //--------------------------------------------------
    task send_byte;
        input [7:0] data;
        begin
            wait (tx_busy == 0);
            @(posedge clk);
            tx_data   = data;
            start_bit = 1;
            @(posedge clk);
            start_bit = 0;

            wait (tx_done == 1);
            @(posedge clk);
            // small gap
            repeat(10) @(posedge clk);
        end
    endtask

    //--------------------------------------------------
    // Task: Send one 24-bit sample (LSB first)
    //--------------------------------------------------
    task send_sample;
        input [23:0] value;
        begin
            $display("Sending sample: 0x%06h", value);

            // LSB first
            send_byte(value[7:0]);     // Byte 0 (LSB)
            send_byte(value[15:8]);    // Byte 1
            send_byte(value[23:16]);   // Byte 2 (MSB)
        end
    endtask

    //--------------------------------------------------
    // Main Test
    //--------------------------------------------------
    integer sample_count;

    initial begin
        clk       = 0;
        reset     = 1;
        start_bit = 0;
        tx_data   = 8'h00;
        sample_count = 0;

        // Reset
        repeat(20) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("=============================================");
        $display("   Sample Assembler Test Started");
        $display("=============================================");

        // -------- Send 4 different 24-bit samples --------
        send_sample(24'hA1B2C3);
        send_sample(24'h112233);
        send_sample(24'hFFEEDD);
        send_sample(24'h0000FF);

        // Wait a bit more for last sample to finish
        repeat(100) @(posedge clk);

        $display("=============================================");
        $display("   Test Finished. Total samples received: %0d", sample_count);
        $display("=============================================");
        $finish;
    end

    //--------------------------------------------------
    // Monitor: Capture assembled samples
    //--------------------------------------------------
    always @(posedge clk) begin
        if (sample_valid) begin
            sample_count = sample_count + 1;
            $display("  --> Sample %0d received: 0x%06h   at time %0t", 
                      sample_count, sample, $time);
        end
    end

endmodule
