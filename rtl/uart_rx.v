`timescale 1ns / 1ps

module uart_rx (
    input  wire       in,
    input  wire       clk,
    input  wire       reset,
    output reg  [7:0] rx_data,
    output reg        rx_done,
    output reg        rx_valid
);

    // 100 MHz / 115200 ≈ 868
    localparam BAUD_DIV  = 868;
    localparam HALF_BAUD = 434;

    reg [1:0] state;
    reg [9:0] baud_count;
    reg [3:0] bit_count;

    localparam IDLE  = 2'd0;
    localparam START = 2'd1;
    localparam DATA  = 2'd2;
    localparam STOP  = 2'd3;

    always @(posedge clk) begin
        if (reset) begin
            state      <= IDLE;
            baud_count <= 0;
            bit_count  <= 0;
            rx_data    <= 8'h00;
            rx_done    <= 1'b0;
            rx_valid   <= 1'b0;
        end
        else begin
            // default: clear the done pulse
            rx_done  <= 1'b0;
            rx_valid <= 1'b0;

            case (state)

                IDLE: begin
                    baud_count <= 0;
                    bit_count  <= 0;
                    if (in == 1'b0) begin          // falling edge detected
                        state      <= START;
                        baud_count <= 0;
                    end
                end

                START: begin
                    if (baud_count == HALF_BAUD-1) begin
                        if (in == 1'b0) begin      // confirm it is really a start bit
                            state      <= DATA;
                            baud_count <= 0;
                            bit_count  <= 0;
                        end
                        else begin
                            state <= IDLE;         // false start
                        end
                    end
                    else begin
                        baud_count <= baud_count + 1;
                    end
                end

                DATA: begin
                    if (baud_count == BAUD_DIV-1) begin
                        rx_data[bit_count] <= in;  // sample in the middle of the bit
                        baud_count <= 0;

                        if (bit_count == 4'd7) begin
                            state <= STOP;
                        end
                        else begin
                            bit_count <= bit_count + 1;
                        end
                    end
                    else begin
                        baud_count <= baud_count + 1;
                    end
                end

                STOP: begin
                    if (baud_count == BAUD_DIV-1) begin
                        // You can optionally check (in == 1'b1) for framing error
                        rx_done  <= 1'b1;
                        rx_valid <= 1'b1;
                        state    <= IDLE;
                        baud_count <= 0;
                    end
                    else begin
                        baud_count <= baud_count + 1;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule