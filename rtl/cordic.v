`timescale 1ns / 1ps

module cordic (
    input  wire                clk,
    input  wire                reset,
    input  wire                start,
    input  wire [15:0]         angle_in,      // 0x0000 = 0° ... 0xFFFF ≈ 360°
    output reg  signed [15:0]  sin_out,
    output reg  signed [15:0]  cos_out,
    output reg                 busy,
    output reg                 done
);

    localparam ITER = 16;

    // atan table
    reg [15:0] atan_table [0:15];
    initial begin
        atan_table[ 0] = 16'h2000;
        atan_table[ 1] = 16'h12E4;
        atan_table[ 2] = 16'h09FB;
        atan_table[ 3] = 16'h0511;
        atan_table[ 4] = 16'h028B;
        atan_table[ 5] = 16'h0146;
        atan_table[ 6] = 16'h00A3;
        atan_table[ 7] = 16'h0051;
        atan_table[ 8] = 16'h0029;
        atan_table[ 9] = 16'h0014;
        atan_table[10] = 16'h000A;
        atan_table[11] = 16'h0005;
        atan_table[12] = 16'h0002;
        atan_table[13] = 16'h0001;
        atan_table[14] = 16'h0000;
        atan_table[15] = 16'h0000;
    end

    reg signed [15:0] x, y, z;
    reg [4:0]         count;
    reg [1:0]         quadrant;

    always @(posedge clk) begin
        if (reset) begin
            x        <= 16'sd0;
            y        <= 16'sd0;
            z        <= 16'sd0;
            count    <= 5'd0;
            quadrant <= 2'd0;
            busy     <= 1'b0;
            done     <= 1'b0;
            sin_out  <= 16'sd0;
            cos_out  <= 16'sd0;
        end
        else begin
            done <= 1'b0;

            //--------------------------------------------------
            // Start new calculation
            //--------------------------------------------------
            if (start && !busy) begin
                busy  <= 1'b1;
                count <= 5'd0;

                // Initial vector (the value that worked)
                x <= 16'sh4DB9;
                y <= 16'sd0;

                // Reduce angle to 0°~90° and record quadrant
                if (angle_in <= 16'h4000) begin
                    // 0° ~ 90°
                    quadrant <= 2'd0;
                    z        <= angle_in;
                end
                else if (angle_in <= 16'h8000) begin
                    // 90° ~ 180°
                    quadrant <= 2'd1;
                    z        <= 16'h8000 - angle_in;
                end
                else if (angle_in <= 16'hC000) begin
                    // 180° ~ 270°
                    quadrant <= 2'd2;
                    z        <= angle_in - 16'h8000;
                end
                else begin
                    // 270° ~ 360°
                    quadrant <= 2'd3;
                    z        <= 16'h0000 - angle_in;
                end
            end

            //--------------------------------------------------
            // CORDIC iterations (same as the working core)
            //--------------------------------------------------
            else if (busy) begin
                if (count < ITER) begin
                    if (z[15] == 1'b0) begin
                        x <= x - (y >>> count);
                        y <= y + (x >>> count);
                        z <= z - $signed(atan_table[count]);
                    end else begin
                        x <= x + (y >>> count);
                        y <= y - (x >>> count);
                        z <= z + $signed(atan_table[count]);
                    end
                    count <= count + 1'b1;
                end
                else begin
                    //--------------------------------------------------
                    // Final quadrant correction
                    //--------------------------------------------------
                    case (quadrant)
                        2'd0: begin   // 0° ~ 90°
                            cos_out <=  x;
                            sin_out <=  y;
                        end
                        2'd1: begin   // 90° ~ 180°
                            cos_out <= -x;
                            sin_out <=  y;
                        end
                        2'd2: begin   // 180° ~ 270°
                            cos_out <= -x;
                            sin_out <= -y;
                        end
                        2'd3: begin   // 270° ~ 360°
                            cos_out <=  x;
                            sin_out <= -y;
                        end
                    endcase

                    busy <= 1'b0;
                    done <= 1'b1;
                end
            end
        end
    end

endmodule