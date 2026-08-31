`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.08.2026 00:48:11
// Design Name: 
// Module Name: sample_assesmbler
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

module sample_assembler (
    input  wire        clk,
    input  wire        reset,

    // From UART RX
    input  wire [7:0]  rx_data,
    input  wire        rx_done,       // 1-cycle pulse when a new byte is ready

    // To Circular Buffer
    output reg  [23:0] sample,        // 24-bit Q8.15 sample
    output reg         sample_valid   // 1-cycle pulse when a full sample is ready
);

    reg [1:0] byte_cnt;               // 0, 1, 2
    reg [23:0] sample_reg;

    always @(posedge clk) begin
        if (reset) begin
            byte_cnt     <= 2'd0;
            sample_reg   <= 24'd0;
            sample       <= 24'd0;
            sample_valid <= 1'b0;
        end
        else begin
            sample_valid <= 1'b0;     // default: pulse only 1 cycle

            if (rx_done) begin
                case (byte_cnt)
                    2'd0: begin
                        // First byte = LSB
                        sample_reg[7:0] <= rx_data;
                        byte_cnt        <= 2'd1;
                    end

                    2'd1: begin
                        // Second byte
                        sample_reg[15:8] <= rx_data;
                        byte_cnt         <= 2'd2;
                    end

                    2'd2: begin
                        // Third byte = MSB → sample complete
                        sample_reg[23:16] <= rx_data;
                        sample            <= {rx_data, sample_reg[15:0]};  // final 24-bit
                        sample_valid      <= 1'b1;
                        byte_cnt          <= 2'd0;   // ready for next sample
                    end

                    default: byte_cnt <= 2'd0;
                endcase
            end
        end
    end

endmodule