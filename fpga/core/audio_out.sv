//============================================================================
//  audio_out - Stereo YM2151 + C140 mixer (clk_sys) -> 48 kHz I2S (clk_74a)
//============================================================================
`default_nettype none

module audio_out (
    input  wire        clk_sys,
    input  wire        clk_74a,

    input  wire signed [15:0] ym_l,
    input  wire signed [15:0] ym_r,
    input  wire signed [15:0] c140_l,
    input  wire signed [15:0] c140_r,

    output reg         audio_mclk,
    output reg         audio_lrck,
    output reg         audio_dac
);

// clk_sys side: mix YM2151 + C140 (same balance as NamcoS2.sv: ym*205 + c140*256)
reg signed [24:0] mix_l_p, mix_r_p;
reg signed [15:0] mix_l, mix_r;

function signed [15:0] sat16(input signed [16:0] v);
    sat16 = (v > 17'sd32767) ? 16'sh7FFF : (v < -17'sd32768) ? -16'sh8000 : v[15:0];
endfunction

reg        rq_t = 1'b0;
reg  [2:0] rq_s = 3'b000;
reg signed [15:0] cap_l = 16'sd0, cap_r = 16'sd0;
reg        ack = 1'b0;

always @(posedge clk_sys) begin
    mix_l_p <= (ym_l * 25'sd205) + (c140_l <<< 8);
    mix_r_p <= (ym_r * 25'sd205) + (c140_r <<< 8);
    mix_l   <= sat16(mix_l_p[24:8]);
    mix_r   <= sat16(mix_r_p[24:8]);

    rq_s <= {rq_s[1:0], rq_t};
    if (rq_s[2] ^ rq_s[1]) begin
        cap_l <= mix_l;
        cap_r <= mix_r;
        ack   <= ~ack;
    end
end

// clk_74a side: 12.288 MHz MCLK -> 3.072 MHz SCLK -> 48 kHz LRCK stereo I2S
reg [21:0] accum = 22'd0;
reg  [1:0] sdiv  = 2'd0;
reg        sfall = 1'b0;
reg  [4:0] bitc  = 5'd0;
reg [15:0] sh    = 16'd0;
reg [15:0] smp_l = 16'd0, smp_r = 16'd0;
reg [15:0] fr_r  = 16'd0;
reg  [2:0] ack_s = 3'b000;

initial begin
    audio_mclk = 1'b0;
    audio_lrck = 1'b0;
    audio_dac  = 1'b0;
end

always @(posedge clk_74a) begin
    sfall <= 1'b0;
    if (accum >= 22'd742500) begin
        accum      <= accum - 22'd742500 + 22'd245760;
        audio_mclk <= ~audio_mclk;
        if (!audio_mclk) begin
            sdiv <= sdiv + 2'd1;
            if (sdiv == 2'd3) sfall <= 1'b1;
        end
    end else begin
        accum <= accum + 22'd245760;
    end

    ack_s <= {ack_s[1:0], ack};
    if (ack_s[2] ^ ack_s[1]) begin
        smp_l <= cap_l;
        smp_r <= cap_r;
    end

    if (sfall) begin
        bitc      <= bitc + 5'd1;
        audio_dac <= sh[15];
        sh        <= {sh[14:0], 1'b0};
        if (bitc == 5'd31) begin
            audio_lrck <= ~audio_lrck;
            if (audio_lrck) begin
                // entering left channel: start new stereo frame
                sh   <= smp_l;
                fr_r <= smp_r;
                rq_t <= ~rq_t;
            end else begin
                // entering right channel
                sh <= fr_r;
            end
        end
    end
end

endmodule
`default_nettype wire
