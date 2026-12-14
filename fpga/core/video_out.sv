//============================================================================
//  video_out - Namco System 2 video (clk_sys 49.152 MHz, ce_pix = clk_sys/8)
//  to Pocket scaler (clk_vid 6.144 MHz).
//  While board_reset is asserted (e.g. game-selection menu / ROM loading),
//  generates a clean free-running 384x264 (288x224 active) black frame so
//  the Pocket scaler/OSD always has valid HSYNC/VSYNC/DE.
//============================================================================
`default_nettype none

module video_out #(
    parameter [3:0] HS_DLY = 4'd4
) (
    input  wire        clk_sys,
    input  wire        clk_vid,
    input  wire        board_reset,

    input  wire  [7:0] vid_r,
    input  wire  [7:0] vid_g,
    input  wire  [7:0] vid_b,
    input  wire        vid_hs,
    input  wire        vid_vs,
    input  wire        vid_hb,
    input  wire        vid_vb,

    output reg  [23:0] video_rgb,
    output reg         video_de,
    output reg         video_hs,
    output reg         video_vs,
    output wire        video_skip,

    input wire [1:0] scan,
    input wire dim,
    input  wire  [2:0] scaler_slot
);

assign video_skip = 1'b0;

// clk_sys side: mod-8 phase counter locked to clk_vid (49.152 / 6.144 = 8)
localparam [2:0] PH_EDGE = 3'd2;
localparam [2:0] PH_CAP  = 3'd5;

reg        vtog = 1'b0;
always @(posedge clk_vid) vtog <= ~vtog;

reg  [2:0] vtog_s = 3'b000;
reg  [2:0] vph = 3'd0;
reg        cap_en = 1'b0;
wire       vedge = vtog_s[2] ^ vtog_s[1];

reg [23:0] vo_hold_rgb = 24'd0;
reg  [3:0] vo_hold_t = 4'b0011;

always @(posedge clk_sys) begin
    vtog_s <= {vtog_s[1:0], vtog};

    vph <= vph + 3'd1;
    if (vedge && vph != PH_EDGE && vph != (PH_EDGE - 3'd1) && vph != (PH_EDGE + 3'd1))
        vph <= PH_EDGE + 3'd1;

    cap_en <= (vph == PH_CAP - 3'd1);
    if (cap_en) begin
        vo_hold_rgb <= {vid_r, vid_g, vid_b};
        vo_hold_t   <= {vid_hs, vid_vs, vid_hb, vid_vb};
    end
end

// clk_vid side: free-running 384x264 (288x224 active) fallback raster for reset
reg  [8:0] fr_h = 9'd0;
reg  [8:0] fr_v = 9'd224;
reg        rst_v1 = 1'b1, rst_v2 = 1'b1;

reg [23:0] vo_cap_rgb = 24'd0;
reg  [3:0] vo_cap_t = 4'b0011;
reg        hs_p = 1'b0, vs_p = 1'b0;
reg        vs_pend = 1'b0;
reg [15:0] hs_dl = 16'd0;

wire fr_hs = (fr_h >= 9'd320 && fr_h < 9'd352);
wire fr_vs = (fr_v >= 9'd240 && fr_v < 9'd243);
wire fr_hb = (fr_h >= 9'd320);
wire fr_vb = (fr_v >= 9'd224);

wire c_hs = rst_v2 ? fr_hs : vo_cap_t[3];
wire c_vs = rst_v2 ? fr_vs : vo_cap_t[2];
wire c_hb = rst_v2 ? fr_hb : vo_cap_t[1];
wire c_vb = rst_v2 ? fr_vb : vo_cap_t[0];
wire [23:0] c_rgb = rst_v2 ? 24'd0 : vo_cap_rgb;

reg  [2:0] slot_s1 = 3'd0, slot_s2 = 3'd0, slot = 3'd0;
wire hs_rise = c_hs & ~hs_p;
wire vs_rise = c_vs & ~vs_p;

reg [2:0] fx1=0,fx2=0,fx=0;
reg odd_line=0;
function automatic [7:0] shade(input [7:0] pixel);
 reg [7:0] p;
 begin
 p=fx[2] ? pixel>>1 : pixel;
 case(odd_line ? fx[1:0] : 2'd0)
   1: shade=p-(p>>2);
   2: shade=p>>1;
   3: shade=p>>2;
   default: shade=p;
 endcase
 end
endfunction
always @(posedge clk_vid) begin
    fx1<={dim,scan}; fx2<=fx1;
    if(c_vb && fx1==fx2) fx<=fx2;
    if(c_vb) odd_line<=0;
    else if(hs_rise) odd_line<=~odd_line;
    rst_v1 <= board_reset;
    rst_v2 <= rst_v1;

    if (fr_h == 9'd399) begin
        fr_h <= 9'd0;
        fr_v <= (fr_v == 9'd261) ? 9'd0 : (fr_v + 9'd1);
    end else begin
        fr_h <= fr_h + 9'd1;
    end

    vo_cap_rgb <= vo_hold_rgb;
    vo_cap_t   <= vo_hold_t;

    hs_p  <= c_hs;
    vs_p  <= c_vs;
    hs_dl <= {hs_dl[14:0], hs_rise};

    video_vs <= 1'b0;
    if (vs_rise) vs_pend <= 1'b1;
    if (hs_rise && (vs_pend || vs_rise)) begin
        video_vs <= 1'b1;
        vs_pend  <= 1'b0;
    end

    slot_s1 <= scaler_slot;
    slot_s2 <= slot_s1;
    if (slot_s2 == slot_s1) slot <= slot_s2;

    video_hs  <= hs_dl[HS_DLY - 4'd1];
    video_de  <= ~(c_hb | c_vb);
    video_rgb <= ~(c_hb | c_vb) ? {shade(c_rgb[23:16]),shade(c_rgb[15:8]),shade(c_rgb[7:0])} :
                 video_de       ? {8'd0, slot, 13'd0} :
                                  24'd0;
end

endmodule
`default_nettype wire
