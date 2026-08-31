`timescale 1ns / 1ps

module uart_tb;

    reg clk;
    reg reset;
    reg start_bit;
    reg [7:0] tx_data;

    wire tx;
    wire tx_busy;
    wire tx_done;
    wire [7:0] rx_data;
    wire rx_done;
    wire rx_valid;

    // Instantiate TX
    uart_tx tx_inst (
        .tx_data   (tx_data),
        .clk       (clk),
        .reset     (reset),
        .start_bit (start_bit),
        .tx        (tx),
        .tx_busy   (tx_busy),
        .tx_done   (tx_done)
    );

    // Instantiate RX (loopback)
    uart_rx rx_inst (
        .in       (tx),
        .clk      (clk),
        .reset    (reset),
        .rx_data  (rx_data),
        .rx_done  (rx_done),
        .rx_valid (rx_valid)
    );

    // 100 MHz clock
    always #5 clk = ~clk;

    //--------------------------------------------------
    // Task to send one byte and check result
    //--------------------------------------------------
    task send_byte;
        input [7:0] data;
        integer timeout;
        begin
            // Wait until TX is free
            wait (tx_busy == 0);

            @(posedge clk);
            tx_data   = data;
            start_bit = 1;

            @(posedge clk);
            start_bit = 0;

            // Wait for TX to finish
            wait (tx_done == 1);
            @(posedge clk);

            // Wait for RX done with timeout (safety)
            timeout = 0;
            while (rx_done == 0 && timeout < 20000) begin
                @(posedge clk);
                timeout = timeout + 1;
            end

            if (timeout >= 20000) begin
                $display("TIMEOUT  Sent = %h", data);
            end
            else if (rx_valid && rx_data == data) begin
                $display("PASS     Sent = %h  Received = %h  Time = %0t", data, rx_data, $time);
            end
            else begin
                $display("FAIL     Sent = %h  Received = %h  Time = %0t", data, rx_data, $time);
            end

            // Small gap between bytes
            repeat (50) @(posedge clk);
        end
    endtask

    //--------------------------------------------------
    // Main test
    //--------------------------------------------------
    initial begin
        clk       = 0;
        reset     = 1;
        start_bit = 0;
        tx_data   = 8'h00;

        // Reset
        repeat (20) @(posedge clk);
        reset = 0;
        repeat (10) @(posedge clk);

        $display("=======================================");
        $display("       UART TX -> RX Test Started");
        $display("=======================================");

        send_byte(8'hA5);
        send_byte(8'h3C);
        send_byte(8'hFF);
        send_byte(8'h00);
        send_byte(8'h96);
        send_byte(8'h55);
        send_byte(8'hAA);
        send_byte(8'h01);
        send_byte(8'h80);
        send_byte(8'h7E);

        $display("=======================================");
        $display("       UART Test Completed");
        $display("=======================================");
        $finish;
    end

endmodule