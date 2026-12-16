//============================================================================
//  Sega X Board - Analogue Pocket openFPGA top level
//  Board RTL: rossops (Arcade-SegaXBoard_MiSTer, GPL-3.0)
//  Wrapper adapted from the EmDav Namco System 2 port (kuzearcade board RTL).
//  Pocket APF wrapper: EmDav
//
//  Modified 2026-12-15 by Javier (RndMnkIII): Analogizer support (cartridge-port
//  video DAC and SNAC controllers, analogizer.bin settings, optional Pocket
//  screen blanking). The game logic is unchanged. See Analogizer.md.
//  Modified 2026-12-16: GunCon (SNAC PSX) for Line of Fire.
//============================================================================
`default_nettype none

module core_top (
input   wire            clk_74a,
input   wire            clk_74b,

inout   wire    [7:0]   cart_tran_bank2,
output  wire            cart_tran_bank2_dir,
inout   wire    [7:0]   cart_tran_bank3,
output  wire            cart_tran_bank3_dir,
inout   wire    [7:0]   cart_tran_bank1,
output  wire            cart_tran_bank1_dir,
inout   wire    [7:4]   cart_tran_bank0,
output  wire            cart_tran_bank0_dir,
inout   wire            cart_tran_pin30,
output  wire            cart_tran_pin30_dir,
output  wire            cart_pin30_pwroff_reset,
inout   wire            cart_tran_pin31,
output  wire            cart_tran_pin31_dir,

input   wire            port_ir_rx,
output  wire            port_ir_tx,
output  wire            port_ir_rx_disable,

inout   wire            port_tran_si,
output  wire            port_tran_si_dir,
inout   wire            port_tran_so,
output  wire            port_tran_so_dir,
inout   wire            port_tran_sck,
output  wire            port_tran_sck_dir,
inout   wire            port_tran_sd,
output  wire            port_tran_sd_dir,

output  wire    [21:16] cram0_a,
inout   wire    [15:0]  cram0_dq,
input   wire            cram0_wait,
output  wire            cram0_clk,
output  wire            cram0_adv_n,
output  wire            cram0_cre,
output  wire            cram0_ce0_n,
output  wire            cram0_ce1_n,
output  wire            cram0_oe_n,
output  wire            cram0_we_n,
output  wire            cram0_ub_n,
output  wire            cram0_lb_n,

output  wire    [21:16] cram1_a,
inout   wire    [15:0]  cram1_dq,
input   wire            cram1_wait,
output  wire            cram1_clk,
output  wire            cram1_adv_n,
output  wire            cram1_cre,
output  wire            cram1_ce0_n,
output  wire            cram1_ce1_n,
output  wire            cram1_oe_n,
output  wire            cram1_we_n,
output  wire            cram1_ub_n,
output  wire            cram1_lb_n,

output  wire    [12:0]  dram_a,
output  wire    [1:0]   dram_ba,
inout   wire    [15:0]  dram_dq,
output  wire    [1:0]   dram_dqm,
output  wire            dram_clk,
output  wire            dram_cke,
output  wire            dram_ras_n,
output  wire            dram_cas_n,
output  wire            dram_we_n,

output  wire    [16:0]  sram_a,
inout   wire    [15:0]  sram_dq,
output  wire            sram_oe_n,
output  wire            sram_we_n,
output  wire            sram_ub_n,
output  wire            sram_lb_n,

input   wire            vblank,

output  wire            dbg_tx,
input   wire            dbg_rx,
output  wire            user1,
input   wire            user2,
inout   wire            aux_sda,
output  wire            aux_scl,
output  wire            vpll_feed,

output  wire    [23:0]  video_rgb,
output  wire            video_rgb_clock,
output  wire            video_rgb_clock_90,
output  wire            video_de,
output  wire            video_skip,
output  wire            video_vs,
output  wire            video_hs,

output  wire            audio_mclk,
input   wire            audio_adc,
output  wire            audio_dac,
output  wire            audio_lrck,

output  wire            bridge_endian_little,
input   wire    [31:0]  bridge_addr,
input   wire            bridge_rd,
output  reg     [31:0]  bridge_rd_data,
input   wire            bridge_wr,
input   wire    [31:0]  bridge_wr_data,

input   wire    [31:0]  cont1_key,
input   wire    [31:0]  cont2_key,
input   wire    [31:0]  cont3_key,
input   wire    [31:0]  cont4_key,
input   wire    [31:0]  cont1_joy,
input   wire    [31:0]  cont2_joy,
input   wire    [31:0]  cont3_joy,
input   wire    [31:0]  cont4_joy,
input   wire    [15:0]  cont1_trig,
input   wire    [15:0]  cont2_trig,
input   wire    [15:0]  cont3_trig,
input   wire    [15:0]  cont4_trig
);

// ---------------------------------------------------------------- safe tie-offs
assign port_ir_tx = 1'b0;
assign port_ir_rx_disable = 1'b1;
assign bridge_endian_little = 1'b0;
// The cartridge port is driven by the Analogizer layer (end of this file).
// GunCon sync: open drain on the link port SO (the SNAC PSX adapter has the pull-up), driven
// only for a gun game with a PSX SNAC type, as in the other Analogizer cores.
wire gun_sync_low;
assign port_tran_so = gun_sync_low ? 1'b0 : 1'bz;      assign port_tran_so_dir = gun_sync_low;
assign port_tran_si = 1'bz;      assign port_tran_si_dir = 1'b0;
assign port_tran_sck = 1'bz;     assign port_tran_sck_dir = 1'b0;
assign port_tran_sd = 1'bz;      assign port_tran_sd_dir = 1'b0;

assign dbg_tx = 1'bZ; assign user1 = 1'bZ; assign aux_scl = 1'bZ; assign vpll_feed = 1'bZ;

// ---------------------------------------------------------------- clocks
wire clk_sys;          // 49.152 MHz
wire clk_sd;           // 98.304 MHz
wire clk_vid;          //  6.144 MHz
wire clk_vid_90;       //  6.144 MHz, 90 deg
wire clk_sdo;          // 98.304 MHz, ~250 deg (SDRAM pin clock)
wire pll_core_locked;

mf_pllbase mp1 (
    .refclk   ( clk_74a ),
    .rst      ( 1'b0 ),
    .outclk_0 ( clk_sys ),
    .outclk_1 ( clk_sd ),
    .outclk_2 ( clk_vid ),
    .outclk_3 ( clk_vid_90 ),
    .outclk_4 ( clk_sdo ),
    .locked   ( pll_core_locked )
);

// SDRAM clock: clk_sdo (~250 deg) via DDIO (closes setup & hold on AS4C32M16MSA-6BIN)
altddio_out #(
    .extend_oe_disable("OFF"), .intended_device_family("Cyclone V"), .invert_output("OFF"),
    .lpm_hint("UNUSED"), .lpm_type("altddio_out"), .oe_reg("UNREGISTERED"),
    .power_up_high("OFF"), .width(1)
) sdramclk_ddr (
    .datain_h(1'b1), .datain_l(1'b0), .outclock(clk_sdo), .dataout(dram_clk),
    .aclr(1'b0), .aset(1'b0), .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0)
);

// Power-on reset for SDRAM/mem/filter (clk_sys domain)
reg [3:0] por_cnt = 4'd0;
reg       por_rst = 1'b1;
reg [2:0] lock_s  = 3'b000;
always @(posedge clk_sys) begin
    lock_s <= {lock_s[1:0], pll_core_locked};
    if (!lock_s[2]) begin
        por_cnt <= 4'd0;
        por_rst <= 1'b1;
    end else if (por_rst) begin
        if (por_cnt == 4'd15) por_rst <= 1'b0;
        else por_cnt <= por_cnt + 4'd1;
    end
end

// ---------------------------------------------------------------- APF bridge commands
wire        reset_n;
wire [31:0] cmd_bridge_rd_data;
wire        ld_boot_done;
wire        status_boot_done  = ld_boot_done;
wire        status_setup_done = ld_boot_done;
wire        status_running    = reset_n;

wire        dataslot_requestread;      wire [15:0] dataslot_requestread_id;
wire        dataslot_requestwrite;     wire [15:0] dataslot_requestwrite_id;  wire [31:0] dataslot_requestwrite_size;
wire        dataslot_update;           wire [15:0] dataslot_update_id;        wire [31:0] dataslot_update_size;
wire        dataslot_allcomplete;
wire [31:0] rtc_epoch_seconds, rtc_date_bcd, rtc_time_bcd;  wire rtc_valid;
wire        savestate_start, savestate_load;
wire        savestate_start_ack, savestate_start_busy, savestate_start_ok, savestate_start_err;
wire        savestate_load_ack, savestate_load_busy, savestate_load_ok, savestate_load_err;
wire        osnotify_inmenu;
wire        target_dataslot_ack, target_dataslot_done;  wire [2:0] target_dataslot_err;
wire [31:0] target_buffer_param_struct, target_buffer_resp_struct;
wire  [9:0] datatable_addr;  wire datatable_wren;  wire [31:0] datatable_data, datatable_q;

core_bridge_cmd icb (
    .clk ( clk_74a ), .reset_n ( reset_n ),
    .bridge_endian_little ( bridge_endian_little ),
    .bridge_addr ( bridge_addr ), .bridge_rd ( bridge_rd ), .bridge_rd_data ( cmd_bridge_rd_data ),
    .bridge_wr ( bridge_wr ), .bridge_wr_data ( bridge_wr_data ),
    .status_boot_done ( status_boot_done ), .status_setup_done ( status_setup_done ), .status_running ( status_running ),
    .dataslot_requestread ( dataslot_requestread ), .dataslot_requestread_id ( dataslot_requestread_id ),
    .dataslot_requestread_ack ( 1'b1 ), .dataslot_requestread_ok ( 1'b1 ),
    .dataslot_requestwrite ( dataslot_requestwrite ), .dataslot_requestwrite_id ( dataslot_requestwrite_id ),
    .dataslot_requestwrite_size ( dataslot_requestwrite_size ),
    .dataslot_requestwrite_ack ( 1'b1 ), .dataslot_requestwrite_ok ( 1'b1 ),
    .dataslot_update ( dataslot_update ), .dataslot_update_id ( dataslot_update_id ), .dataslot_update_size ( dataslot_update_size ),
    .dataslot_allcomplete ( dataslot_allcomplete ),
    .rtc_epoch_seconds ( rtc_epoch_seconds ), .rtc_date_bcd ( rtc_date_bcd ), .rtc_time_bcd ( rtc_time_bcd ), .rtc_valid ( rtc_valid ),
    .savestate_supported ( 1'b0 ), .savestate_addr ( 32'd0 ), .savestate_size ( 32'd0 ), .savestate_maxloadsize ( 32'd0 ),
    .savestate_start ( savestate_start ), .savestate_start_ack ( savestate_start_ack ), .savestate_start_busy ( savestate_start_busy ),
    .savestate_start_ok ( savestate_start_ok ), .savestate_start_err ( savestate_start_err ),
    .savestate_load ( savestate_load ), .savestate_load_ack ( savestate_load_ack ), .savestate_load_busy ( savestate_load_busy ),
    .savestate_load_ok ( savestate_load_ok ), .savestate_load_err ( savestate_load_err ),
    .osnotify_inmenu ( osnotify_inmenu ),
    .target_dataslot_read ( 1'b0 ), .target_dataslot_write ( 1'b0 ),
    .target_dataslot_getfile ( 1'b0 ), .target_dataslot_openfile ( 1'b0 ),
    .target_dataslot_ack ( target_dataslot_ack ), .target_dataslot_done ( target_dataslot_done ), .target_dataslot_err ( target_dataslot_err ),
    .target_dataslot_id ( 16'd0 ), .target_dataslot_slotoffset ( 32'd0 ),
    .target_dataslot_bridgeaddr ( 32'd0 ), .target_dataslot_length ( 32'd0 ),
    .target_buffer_param_struct ( target_buffer_param_struct ), .target_buffer_resp_struct ( target_buffer_resp_struct ),
    .datatable_addr ( datatable_addr ), .datatable_wren ( datatable_wren ),
    .datatable_data ( datatable_data ), .datatable_q ( datatable_q )
);

// ---------------------------------------------------------------- interact settings (0x200000xx) & game config (0x10000000)
import xb_pkg::*;
// Analogizer: settings read-back window (0xF7xxxxxx) and the controller words with
// the SNAC pads merged in (both clk_74a)
wire        ana_bridge_hit;
wire [31:0] ana_bridge_rd_data;
wire [31:0] cont1_key_mix, cont1_joy_mix, cont2_key_mix, cont2_joy_mix;
// backup RAM save window (0x4xxxxxxx), pocket_nvram below
wire        nv_hit;
wire [31:0] nv_rd_data;
always @(posedge clk_74a) bridge_rd_data <= ana_bridge_hit ? ana_bridge_rd_data : nv_hit ? nv_rd_data : cmd_bridge_rd_data;
// Size of the save in the data slot table, word index*2+1. Its slot is index 2 (third) in
// data.json, both in the multi-game core and in the launchers Package.ps1 writes.
assign datatable_addr = 10'd5;
assign datatable_data = 32'h0000_8000;
assign datatable_wren = 1'b1;
wire clk_ram=clk_sd, pll_locked=pll_core_locked;
wire sdram_ready,rom_loaded,ioctl_download,ioctl_wr,ioctl_wait,ioctl_overflow,store_busy;
wire [15:0] ioctl_index,ioctl_dout;
wire [26:0] ioctl_addr;
reg [2:0] boot=0;
always @(posedge clk_74a) boot<={boot[1:0],sdram_ready};
assign ld_boot_done=boot[2];
reg [1:0] mem_sync=0;
always @(posedge clk_sys) mem_sync <= {mem_sync[0],sdram_ready};
wire sdram_ready_sys=mem_sync[1];
pocket_ioctl_shim #(.WIDE(1),.GAP(2)) shim(.reset_n(pll_locked),.ioctl_wait(ioctl_wait|store_busy),.overflow(ioctl_overflow),.*);
wire [15:0] tile_row;
wire [23:0] row_data;
wire row_wait;
wire [7:0] r,g,b;
wire ce_pix,hs,vs,hb,vb;
wire signed [15:0] aud_l,aud_r;
reg [2:0] run=0,menu=0;
reg [15:0] pad0,pad;
always @(posedge clk_sys) begin run<={run[1:0],reset_n}; menu<={menu[1:0],osnotify_inmenu};pad0<=cont1_key_mix[15:0];pad<=pad0; end
wire reset=por_rst||!run[2]||!rom_loaded||ioctl_overflow;

board_desc_t board_desc;
// APF menu writes stay separate from ROM slot 1 and command registers.
// Stable defaults match v0.0.2 even before the OS sends the first write.
localparam [34:0] DEFAULTS = 35'h800010;
reg [34:0] sw74=DEFAULTS, sw_meta=DEFAULTS, sw_sync=DEFAULTS, stable_sw=DEFAULTS;
always @(posedge clk_74a)
 if (bridge_wr && bridge_addr[31:8]==24'h200000) begin
   case (bridge_addr[7:0])
       8'h00: sw74[1:0] <= bridge_wr_data[1:0]; // Aspect Ratio
       8'h04: sw74[3:2] <= bridge_wr_data[1:0]; // Scanlines
       8'h08: sw74[5:4] <= bridge_wr_data[1:0]; // Menu Pause
       8'h0c: sw74[7:6] <= bridge_wr_data[1:0]; // Service Mode
       8'h10: sw74[9:8] <= bridge_wr_data[1:0]; // Stick Input
       8'h14: sw74[11:10] <= bridge_wr_data[1:0]; // AB D-Pad Stick
       8'h18: sw74[15:12] <= bridge_wr_data[3:0]; // Analog Response
       8'h1c: sw74[17:16] <= bridge_wr_data[1:0]; // Invert Analog
       8'h20: sw74[18] <= bridge_wr_data[0:0]; // AB Analog Zero
       8'h24: sw74[22:19] <= bridge_wr_data[3:0]; // Line of Fire Speed
       8'h28: sw74[23] <= bridge_wr_data[0:0]; // Line of Fire Crosshair
       8'h2c: sw74[24] <= bridge_wr_data[0:0]; // Free Play
       8'h30: sw74[27:25] <= bridge_wr_data[2:0]; // Difficulty
       8'h34: sw74[29:28] <= bridge_wr_data[1:0]; // Demo Sounds
       8'h38: sw74[31:30] <= bridge_wr_data[1:0]; // Allow Continue
       8'h3c: sw74[34:32] <= bridge_wr_data[2:0]; // Flight Game Lives
       default: ;
   endcase
 end
reg [31:0] joy_a=0, joy_b=0;
always @(posedge clk_sys) begin
 sw_meta<=sw74; sw_sync<=sw_meta; stable_sw<=sw_sync;
 joy_a<=cont1_joy_mix; joy_b<=joy_a;
end
wire [1:0] aspect = stable_sw[1:0];
wire [1:0] crt = stable_sw[3:2];
wire [1:0] pauses = stable_sw[5:4];
wire [1:0] diagnostics = stable_sw[7:6];
wire [1:0] controls = stable_sw[9:8];
wire [1:0] abpad = stable_sw[11:10];
wire [3:0] shape = stable_sw[15:12];
wire [1:0] inverts = stable_sw[17:16];
wire [0:0] calibrate = stable_sw[18];
wire [3:0] speed = stable_sw[22:19];
wire [0:0] cross_on = stable_sw[23];
wire [0:0] freeplay = stable_sw[24];
wire [2:0] level = stable_sw[27:25];
wire [1:0] demo = stable_sw[29:28];
wire [1:0] cont = stable_sw[31:30];
wire [2:0] lives = stable_sw[34:32];
wire pause=menu[2] && pauses!=0;
wire auto_dim=pauses==2;
wire ramp_on=~abpad[0], center_on=~abpad[1];
wire invert_y=inverts[0],invert_t=inverts[1];
wire [1:0] curve=(shape==1 || shape==4 || shape==7) ? 2'd1 : (shape==2 || shape==5 || shape==8) ? 2'd2 : 2'd0;
wire [1:0] span=shape>=6 ? 2'd2 : shape>=3 ? 2'd1 : 2'd0;
wire [3:0] cursor_speed = (speed<4'd4) ? speed+4'd6 : speed-4'd4;
wire [1:0] mode = controls==0 ? 2'd1 : controls==1 ? 2'd0 : 2'd2;
wire analog_on=controls!=0 && joy_b!=0;
function automatic [7:0] axis(input [7:0] u,input inv);
 begin
  axis = !analog_on ? 8'd0 : inv ? ((u==0)?8'h7f:(8'h80-u)) : (u^8'h80);
 end
endfunction
wire [7:0] ax=axis(joy_b[7:0],1'b0);
wire [7:0] ay=axis(joy_b[15:8],invert_y && !board_desc.gun_inputs);
wire [7:0] at_y=axis(joy_b[31:24],invert_t);

// GunCon (SNAC PSX, port 1 = player 1, port 2 = player 2): while one is in use, aim, fire and
// bomb are only the gun's. Coin, start, service and test come from the Pocket's Select/Start
// (with the gun's B button added to Start), and Pocket X calibrates.
wire gun_active, gun_fire, gun_bomb, gun_coin;
wire gun2_active, gun2_fire, gun2_bomb;
wire [7:0] gun_aim_x, gun_aim_y, gun2_aim_x, gun2_aim_y;

// Line of Fire with a gamepad: R and R2 also fire and L also throws grenades, so a PSX or N64
// pad has them under the fingers that hold it.
wire        gun_pads = board_desc.gun_inputs;
wire        pad_fire = pad[4] | (gun_pads & (pad[9] | pad[11]));
wire        pad_bomb = pad[5] | (gun_pads & pad[8]);
wire [15:0] pad_in = !gun_active ? {pad[15:6], pad_bomb, pad_fire, pad[3:0]} :
                     {pad[15], pad[14] | gun_coin, pad[13:6], gun_bomb, gun_fire, pad[3:0]};

// Player 2, only in Line of Fire: a second SNAC pad (assignment P1/P2), a second Pocket
// controller or a second GunCon. The cabinet has one credit counter as set here (coin chute
// "Single") and no start button, so its Select and Start join player 1's.
reg [15:0] pad2_0=0, pad2=0;
reg [31:0] joy2_a=0, joy2_b=0;
always @(posedge clk_sys) begin pad2_0<=cont2_key_mix[15:0]; pad2<=pad2_0; joy2_a<=cont2_joy_mix; joy2_b<=joy2_a; end
wire        p2_fire = gun2_active ? gun2_fire : pad2[4] | pad2[9] | pad2[11];
wire        p2_bomb = gun2_active ? gun2_bomb : pad2[5] | pad2[8];
wire        p2_coin = gun_pads & pad2[14], p2_start = gun_pads & pad2[15];

// R + D-pad moves where the shots of the light guns land with respect to the crosshair, for
// what the game's own gun adjustment leaves off. Kept until the core is left.
reg signed [7:0] shot_x=0, shot_y=0;
reg [3:0]   dpad_q=0;
wire [3:0]  dpad_press = pad[3:0] & ~dpad_q;
always @(posedge clk_sys) begin
    dpad_q <= pad[3:0];
    if (gun_active && pad[9] && !pad[6]) begin
        if (dpad_press[0] && shot_y > -8'sd64) shot_y <= shot_y - 8'sd2;
        if (dpad_press[1] && shot_y <  8'sd64) shot_y <= shot_y + 8'sd2;
        if (dpad_press[2] && shot_x > -8'sd64) shot_x <= shot_x - 8'sd2;
        if (dpad_press[3] && shot_x <  8'sd64) shot_x <= shot_x + 8'sd2;
    end
end

// L + D-pad holds the guns at that edge of the range, to record the game's own GUN ADJUSTMENT
// with the exact corners (a gun cannot read a dark corner). The shot offset is left out then.
wire        corner = gun_pads && pad[8] && !pad[6] && !pad[9];
wire        at_left = corner && pad[2], at_right = corner && pad[3];
wire        at_top  = corner && pad[0], at_bottom = corner && pad[1];
wire [7:0]  held1_x = at_left ? 8'h00 : at_right  ? 8'hFF : gun_aim_x;
wire [7:0]  held1_y = at_top  ? 8'h00 : at_bottom ? 8'hFF : gun_aim_y;
wire [7:0]  held2_x = at_left ? 8'h00 : at_right  ? 8'hFF : gun2_aim_x;
wire [7:0]  held2_y = at_top  ? 8'h00 : at_bottom ? 8'hFF : gun2_aim_y;

// Line of Fire: Y (Square on a PSX pad, C-up on an N64 one) presses the MISSILE buttons of both players. The
// game leaves its GUN ADJUSTMENT screen only with the two pressed together.
wire        both_missiles = gun_pads && ((pad[7] && !pad[6]) || pad2[7]);

// X + Y shows or hides a light screen with the crosshairs, to set up the guns without the
// game's dark scenes. The game goes on behind it.
reg         gun_screen=1'b0, xy_q=1'b0;
wire        xy = gun_pads && pad[6] && pad[7];
always @(posedge clk_sys) begin
    xy_q <= xy;
    if (xy && !xy_q) gun_screen <= ~gun_screen;
end
wire [15:0] p2_btn = !gun_pads ? 16'd0 :
                     {10'd0, p2_bomb | both_missiles, p2_fire, pad2[0], pad2[1], pad2[2], pad2[3]};
wire [15:0] p1_btn={3'd0,pad[8],pad[9],1'b0,2'b00,((pad_in[14] || p2_coin) && diagnostics!=2),((pad_in[15] || p2_start) && diagnostics!=2),(pad_in[5] | both_missiles),pad_in[4],pad[0],pad[1],pad[2],pad[3]};
tile_store tiles(.clk(clk_sys),.load(ioctl_wr && ioctl_addr>=27'h5a0040 && ioctl_addr<27'h5d0040),.dest(ioctl_addr-27'h5a0040),.din(ioctl_dout),.busy(store_busy),.rst(por_rst),.playing(!reset),.*);
wire DDRAM_BUSY,DDRAM_DOUT_READY,DDRAM_RD,DDRAM_WE;
wire [7:0] DDRAM_BURSTCNT,DDRAM_BE;
wire [28:0] DDRAM_ADDR;
wire [63:0] DDRAM_DOUT,DDRAM_DIN;
wire [5:0] ps_a;
wire [31:0] ps_dq_o;
wire        ps_dq_oe, ps_adv_n, ps_ce_n, ps_oe_n, ps_we_n, ps_cre, ps_clk_en;
wire  [1:0] ps_ub_n, ps_lb_n;

fs_psram fs
(
    .clk ( clk_ram ), .init ( ~pll_core_locked ),
    .ddr_busy ( DDRAM_BUSY ), .ddr_burstcnt ( DDRAM_BURSTCNT ), .ddr_addr ( DDRAM_ADDR ), .ddr_dout ( DDRAM_DOUT ),
    .ddr_dout_ready ( DDRAM_DOUT_READY ), .ddr_rd ( DDRAM_RD ), .ddr_din ( DDRAM_DIN ), .ddr_be ( DDRAM_BE ), .ddr_we ( DDRAM_WE ),
    .ps_a ( ps_a ), .ps_dq_o ( ps_dq_o ), .ps_dq_oe ( ps_dq_oe ), .ps_dq_i ( {cram1_dq, cram0_dq} ),
    .ps_adv_n ( ps_adv_n ), .ps_ce_n ( ps_ce_n ), .ps_oe_n ( ps_oe_n ), .ps_we_n ( ps_we_n ), .ps_cre ( ps_cre ),
    .ps_ub_n ( ps_ub_n ), .ps_lb_n ( ps_lb_n ), .ps_clk_en ( ps_clk_en )
);

altddio_out
#(
    .extend_oe_disable ( "OFF" ), .intended_device_family ( "Cyclone V" ), .invert_output ( "OFF" ),
    .lpm_hint ( "UNUSED" ), .lpm_type ( "altddio_out" ), .oe_reg ( "UNREGISTERED" ), .power_up_high ( "OFF" ),
    .width ( 2 )
)
cramclk_ddr
(
    .datain_h ( 2'b00 ), .datain_l ( {2{ps_clk_en}} ), .outclock ( clk_ram ), .dataout ( {cram1_clk, cram0_clk} ),
    .aclr ( 1'b0 ), .aset ( 1'b0 ), .oe ( 1'b1 ), .outclocken ( 1'b1 ), .sclr ( 1'b0 ), .sset ( 1'b0 )
);

assign cram0_a     = ps_a;                  assign cram1_a     = ps_a;
assign cram0_dq    = ps_dq_oe ? ps_dq_o[15:0]  : 16'hZZZZ;
assign cram1_dq    = ps_dq_oe ? ps_dq_o[31:16] : 16'hZZZZ;
assign cram0_adv_n = ps_adv_n;              assign cram1_adv_n = ps_adv_n;
assign cram0_cre   = ps_cre;                assign cram1_cre   = ps_cre;
assign cram0_ce0_n = ps_ce_n;               assign cram1_ce0_n = ps_ce_n;
assign cram0_ce1_n = 1'b1;                  assign cram1_ce1_n = 1'b1;
assign cram0_oe_n  = ps_oe_n;               assign cram1_oe_n  = ps_oe_n;
assign cram0_we_n  = ps_we_n;               assign cram1_we_n  = ps_we_n;
assign cram0_ub_n  = ps_ub_n[0];            assign cram1_ub_n  = ps_ub_n[1];
assign cram0_lb_n  = ps_lb_n[0];            assign cram1_lb_n  = ps_lb_n[1];

wire        sw_req, sw_ack;
wire [24:1] sw_addr;
wire [15:0] sw_din;
wire  [1:0] sw_be;

wire        tile_wr; wire [17:0] tile_waddr; wire [7:0] tile_wdata;
wire        key_wr;  wire [12:0] key_waddr;  wire [7:0] key_wdata;

xb_rom_loader loader (
    .clk(clk_sys), .rst(~pll_locked),
    .mem_ready(sdram_ready_sys),
    .ioctl_download(ioctl_download), .ioctl_index(ioctl_index[7:0]),
    .ioctl_wr(ioctl_wr), .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout),
    .ioctl_wait(ioctl_wait),
    .board_desc(board_desc),
    .sdr_wr_req(sw_req), .sdr_wr_addr(sw_addr), .sdr_wr_din(sw_din),
    .sdr_wr_be(sw_be), .sdr_wr_ack(sw_ack),
    .tile_wr(tile_wr), .tile_waddr(tile_waddr), .tile_wdata(tile_wdata),
    .key_wr(key_wr), .key_waddr(key_waddr), .key_wdata(key_wdata),
    .rom_loaded(rom_loaded)
);

/////////////////////////////////   SDRAM   ///////////////////////////////////
wire        p0_req, p0_ack, p1_req, p1_ack, p2_req, p2_ack, p3_req, p3_ack;
wire        p4_req, p4_ack, p5_req, p5_ack, p6_req, p6_ack, p7_req, p7_ack, p3_urgent, p4_urgent;
wire [24:3] p0_addr, p1_addr, p3_addr, p5_addr;
wire [24:4] p2_addr, p4_addr, p7_addr;
wire [24:1] p6_addr;
wire [63:0] p0_dout, p1_dout, p3_dout, p5_dout;
wire[127:0] p2_dout, p4_dout, p7_dout;
wire [15:0] p6_dout;

sdram sdram (
    .clk(clk_ram), .init(~pll_locked), .ready(sdram_ready),
    .SDRAM_DQ(dram_dq), .SDRAM_A(dram_a), .SDRAM_BA(dram_ba),
    .SDRAM_DQML(dram_dqm[0]), .SDRAM_DQMH(dram_dqm[1]),
    .SDRAM_nCS(), .SDRAM_nCAS(dram_cas_n),
    .SDRAM_nRAS(dram_ras_n), .SDRAM_nWE(dram_we_n), .SDRAM_CKE(dram_cke),
    .wr_req(sw_req), .wr_addr(sw_addr), .wr_din(sw_din), .wr_be(sw_be), .wr_ack(sw_ack),
    .p0_req(p0_req), .p0_addr(p0_addr), .p0_dout(p0_dout), .p0_ack(p0_ack),
    .p1_req(p1_req), .p1_addr(p1_addr), .p1_dout(p1_dout), .p1_ack(p1_ack),
    .p2_req(p2_req), .p2_addr(p2_addr), .p2_dout(p2_dout), .p2_ack(p2_ack),
    .p3_req(p3_req), .p3_addr(p3_addr), .p3_dout(p3_dout), .p3_ack(p3_ack), .p3_urgent(p3_urgent),
    .p4_req(p4_req), .p4_addr(p4_addr), .p4_dout(p4_dout), .p4_ack(p4_ack), .p4_urgent(p4_urgent),
    .p5_req(p5_req), .p5_addr(p5_addr), .p5_dout(p5_dout), .p5_ack(p5_ack),
    .p6_req(p6_req), .p6_addr(p6_addr), .p6_dout(p6_dout), .p6_ack(p6_ack),
    .p7_req(p7_req), .p7_addr(p7_addr), .p7_dout(p7_dout), .p7_ack(p7_ack)
);
// Per-game defaults for the nine verified game headers. Keep the front sound board.
board_desc_t cfg;
reg [7:0] dips;
wire [1:0] diff_std=level==1 ? 2'd2 : level==2 ? 2'd3 : level==3 ? 2'd1 : 2'd0;
wire [1:0] diff_alt={diff_std[0],diff_std[1]};
always_comb begin
 cfg=board_desc;
 cfg.has_snd2=1'b0;
 cfg.sprite_banks=8'd8;
 cfg.pcm_bankmask=8'h70;
 cfg.ana_mode=board_desc.game_id==8'd8 ? 3'd5 : board_desc.ana_mode;
 case(board_desc.game_id)
  8'd1:dips=8'hc9;
  8'd2:dips=8'hfd;
  8'd3:dips=8'h7f;
  8'd4,8'd5:dips=8'hf9;
  8'd6:dips=8'hfe;
  8'd7:dips=8'hbf;
  8'd8:dips=8'h9c;
  default:dips=8'hdd;
 endcase
 // Encode only switches defined for this game's cabinet.
 if (level!=0) begin
   case(board_desc.game_id)
     0,1,6:dips[7:6]=diff_std;
     2,4,5:dips[7:6]=diff_alt;
     7:dips[5:4]=diff_std;
     8:dips[4:3]=diff_std;
     default: ;
   endcase
 end
 if (demo!=0) case(board_desc.game_id)
    1:dips[2]=demo==2;
    2,4,5:dips[1]=demo==2;
    6:dips[4]=demo==1;
    7,8:dips[6]=demo==2;
    default: ;
 endcase
 if (cont!=0) case(board_desc.game_id)
    0,1,8:dips[5]=cont==2;
    2:dips[5]=cont==1;
    4,5:dips[2]=cont==2;
    default: ;
 endcase
 case(board_desc.game_id)
    0:case(lives)
       2:dips[4:3]=2'd2;
       5:dips[4:3]=2'd1;
       6:dips[4:3]=2'd0;
       default: ;
    endcase
    1:if(lives==1) dips[4]=1;
    2:case(lives)
       2:dips[4:3]=2'd2;
       3:dips[4:3]=2'd0;
       4:dips[4:3]=2'd1;
       default: ;
    endcase
    default: ;
 endcase
end
reg [7:0] dip_sync=8'hdd;
always @(posedge clk_sys) dip_sync<=dips;
// Stick axes of the core: the pad's, or the GunCon position in lightgun mode. Registered so the
// sticks do not add a long combinational path through the core's crosshair logic. The gun
// cursor gets a dead zone: a stick resting a little off centre would make it creep.
function automatic [7:0] rest(input [7:0] v);
 rest = ($signed(v) > -8'sd12 && $signed(v) < 8'sd12) ? 8'd0 : v;
endfunction
wire analog2_on = gun_pads && controls!=0 && joy2_b!=0;
wire [7:0] ax2 = analog2_on ? rest(joy2_b[7:0]  ^ 8'h80) : 8'd0;
wire [7:0] ay2 = analog2_on ? rest(joy2_b[15:8] ^ 8'h80) : 8'd0;
reg signed [7:0] core_stick_x=0, core_stick_y=0, core_stick2_x=0, core_stick2_y=0;
reg p2_seen=0;   // player 2 has touched a control: show its crosshair
reg gun_on_q=0;  // with a light gun in use only a button of a second controller counts
always @(posedge clk_sys) begin
 core_stick_x  <= gun_active  ? $signed(held1_x    ^ 8'h80) : $signed(gun_pads ? rest(ax) : ax);
 core_stick_y  <= gun_active  ? $signed(held1_y    ^ 8'h80) : $signed(gun_pads ? rest(ay) : ay);
 core_stick2_x <= gun2_active ? $signed(held2_x    ^ 8'h80) : $signed(ax2);
 core_stick2_y <= gun2_active ? $signed(held2_y    ^ 8'h80) : $signed(ay2);
 gun_on_q <= gun_active;
 if (reset || (gun_active && !gun_on_q)) p2_seen<=0;
 else if (gun_pads && (p2_fire || p2_bomb || (!gun_active && (pad2[3:0]!=0 || ax2!=0 || ay2!=0)))) p2_seen<=1;
end
wire signed [7:0] aimx=pad[2] ? -8'sd100 : pad[3] ? 8'sd100 : 8'd0;
wire signed [7:0] aimy=pad[0] ? -8'sd100 : pad[1] ? 8'sd100 : 8'd0;
wire        nv_download, nv_wr;
wire [14:0] nv_addr;
wire [15:0] nv_din, nv_dout;
pocket_nvram nvram(
    .clk_74a(clk_74a), .bridge_rd(bridge_rd), .bridge_addr(bridge_addr), .hit(nv_hit), .rd_data(nv_rd_data),
    .clk_sys(clk_sys), .ioctl_download(ioctl_download), .ioctl_index(ioctl_index), .ioctl_wr(ioctl_wr),
    .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout),
    .nv_download(nv_download), .nv_wr(nv_wr), .nv_addr(nv_addr), .nv_din(nv_din), .nv_dout(nv_dout));
xb_core core (
    .clk_sys(clk_sys), .clk_ram(clk_ram), .reset(reset), .pause(pause), .hires(1'b0),.rear_en(1'b0),
    .board_desc(cfg),.tile_row(tile_row),.row_data(row_data),.row_wait(row_wait),
    .tile_wr(tile_wr), .tile_waddr(tile_waddr), .tile_wdata(tile_wdata),
    .key_wr(key_wr), .key_waddr(key_waddr), .key_wdata(key_wdata),
    .DDRAM_BUSY(DDRAM_BUSY), .DDRAM_BURSTCNT(DDRAM_BURSTCNT), .DDRAM_ADDR(DDRAM_ADDR),
    .DDRAM_DOUT(DDRAM_DOUT), .DDRAM_DOUT_READY(DDRAM_DOUT_READY), .DDRAM_RD(DDRAM_RD),
    .DDRAM_DIN(DDRAM_DIN), .DDRAM_BE(DDRAM_BE), .DDRAM_WE(DDRAM_WE),
    .p0_req(p0_req), .p0_addr(p0_addr), .p0_dout(p0_dout), .p0_ack(p0_ack),
    .p1_req(p1_req), .p1_addr(p1_addr), .p1_dout(p1_dout), .p1_ack(p1_ack),
    .p2_req(p2_req), .p2_addr(p2_addr), .p2_dout(p2_dout), .p2_ack(p2_ack),
    .p3_req(p3_req), .p3_addr(p3_addr), .p3_dout(p3_dout), .p3_ack(p3_ack), .p3_urgent(p3_urgent),
    .p4_req(p4_req), .p4_addr(p4_addr), .p4_dout(p4_dout), .p4_ack(p4_ack), .p4_urgent(p4_urgent),
    .p5_req(p5_req), .p5_addr(p5_addr), .p5_dout(p5_dout), .p5_ack(p5_ack),
    .p6_req(p6_req), .p6_addr(p6_addr), .p6_dout(p6_dout), .p6_ack(p6_ack),
    .p7_req(p7_req), .p7_addr(p7_addr), .p7_dout(p7_dout), .p7_ack(p7_ack),
    .p1_buttons(p1_btn), .p2_buttons(p2_btn),.aim1_x(aimx),.aim1_y(aimy),.aim2_x('0),.aim2_y('0),
    .stick2_x(core_stick2_x),.stick2_y(core_stick2_y),.gun_mode(!gun_active),.gun_mode2(!gun2_active),.speed1(cursor_speed),.speed2(cursor_speed),.xhair_en(cross_on),.xhair2_en(gun2_active || p2_seen),.gun_screen(gun_screen),.shot_x(corner ? 8'sd0 : shot_x),.shot_y(corner ? 8'sd0 : shot_y),
    .stick_x(core_stick_x),.stick_y(core_stick_y),.throttle(at_y ^ 8'h80),.stick_mode(mode),
    .ana_curve(curve),.ana_range(span),.dpad_ramp(ramp_on),.stick_recenter(center_on),.ana_cal(calibrate),
    .dsw_a(freeplay ? 8'h00 : 8'hff),.dsw_b(dip_sync),.service(diagnostics==2 && pad_in[14]),.test(diagnostics==1 || (diagnostics==2 && pad_in[15])),.coin1(p1_btn[7]),.coin2('0),
    .nv_download(nv_download),.nv_upload('0),.nv_wr(nv_wr),.nv_rd('0),.nv_addr(nv_addr),.nv_din(nv_din),.nv_dout(nv_dout),
    .hs_addr('0),.hs_din('0),.hs_write('0),.hs_rd('0),.hs_wr('0),
    .r(r),.g(g),.b(b),.ce_vid(ce_pix),.hs(hs),.vs(vs),.hb(hb),.vb(vb),.audio_l(aud_l),.audio_r(aud_r));
reg [28:0] pause_ticks=0;
always @(posedge clk_sys) begin
 if (reset || !pause || !auto_dim) pause_ticks<=0;
 else if (pause_ticks<29'd500000000) pause_ticks<=pause_ticks+1'b1;
end
wire [23:0] pocket_rgb;
video_out u_vout (
    .scan(crt),.dim(pause_ticks==29'd500000000),
    .clk_sys ( clk_sys ), .clk_vid ( clk_vid ), .board_reset ( reset ),
    .vid_r ( r ), .vid_g ( g ), .vid_b ( b ),
    .vid_hs ( hs ), .vid_vs ( vs ), .vid_hb ( hb ), .vid_vb ( vb ),
    .video_rgb ( pocket_rgb ), .video_de ( video_de ), .video_hs ( video_hs ), .video_vs ( video_vs ),
    .video_skip ( video_skip ),
    .scaler_slot ( {1'b0,aspect} )
);
assign video_rgb_clock    = clk_vid;
assign video_rgb_clock_90 = clk_vid_90;

audio_out u_aout (
    .clk_sys ( clk_sys ), .clk_74a ( clk_74a ),
    .ym_l ( aud_l ), .ym_r ( aud_r ),
    .c140_l ( 16'd0 ), .c140_r ( 16'd0 ),
    .audio_mclk ( audio_mclk ), .audio_lrck ( audio_lrck ), .audio_dac ( audio_dac )
);

// ---------------------------------------------------------------- Analogizer
// Native 320x224 raster (15.625 kHz / 59.64 Hz) tapped from the core outputs. One
// register stage keeps the palette/crosshair logic off the layer's input paths;
// pixel enable, syncs, blanks and colour are delayed together.
// "Pause + Dim" also dims the analog output (CRT burn-in).
wire ana_dim = pause_ticks==29'd500000000;
reg        ana_ce=0, ana_hs=0, ana_vs=0, ana_hb=1, ana_vb=1;
reg [23:0] ana_rgb=0;
always @(posedge clk_sys) begin
    ana_ce <= ce_pix;
    if (ce_pix) begin
        ana_rgb <= ana_dim ? {1'b0,r[7:1], 1'b0,g[7:1], 1'b0,b[7:1]} : {r,g,b};
        ana_hs <= hs; ana_vs <= vs; ana_hb <= hb; ana_vb <= vb;
    end
end

// The sticks are read as analog axes when "Stick Input" is Analog or Analog+D-Pad,
// except by the digital-joystick cabinet (Last Survivor).
wire stick_analog = controls!=0 && !board_desc.mux_inputs;

wire ana_pocket_blank;
assign video_rgb = (ana_pocket_blank && video_de) ? 24'd0 : pocket_rgb;

analogizer_layer #(
    .MASTER_CLK_FREQ  ( 50_000_000 ),                 // clk_sys
    .LINE_LENGTH      ( 320 ),
    .NTSC_PHASE_INC   ( 40'd78715036989 ),            // 3.579545 MHz * 2^40 / 50 MHz
    .PAL_PHASE_INC    ( 40'd97496307375 ),            // 4.433619 MHz * 2^40 / 50 MHz
    .COLORBURST_RANGE ( {7'd42, 10'd208, 10'd250} )
) analogizer (
    .clk_74a ( clk_74a ), .reset_n ( reset_n ), .pll_locked ( pll_core_locked ),
    .bridge_endian_little ( bridge_endian_little ), .bridge_addr ( bridge_addr ),
    .bridge_rd ( bridge_rd ), .bridge_wr ( bridge_wr ), .bridge_wr_data ( bridge_wr_data ),
    .bridge_rd_hit ( ana_bridge_hit ), .bridge_rd_data ( ana_bridge_rd_data ),
    // core_bridge_cmd already accepts every data slot: the router is not used
    .slot_req ( 1'b0 ), .slot_id ( 16'd0 ), .core_slot_req (), .core_slot_ack ( 1'b1 ), .core_slot_ok ( 1'b1 ),
    .slot_ack (), .slot_ok (),
    // player 2 only plays Line of Fire
    .cont1_key_in ( cont1_key ), .cont2_key_in ( cont2_key ), .cont1_key_out ( cont1_key_mix ), .cont2_key_out ( cont2_key_mix ),
    .cont1_joy_in ( cont1_joy ), .cont2_joy_in ( cont2_joy ), .cont1_joy_out ( cont1_joy_mix ), .cont2_joy_out ( cont2_joy_mix ),
    .stick_analog ( stick_analog ), .snac_p3_key (), .snac_p4_key (),

    .clk_vid ( clk_sys ), .ce_pix ( ana_ce ),
    .r ( ana_rgb[23:16] ), .g ( ana_rgb[15:8] ), .b ( ana_rgb[7:0] ),
    .hs ( ana_hs ), .vs ( ana_vs ), .hblank ( ana_hb ), .vblank ( ana_vb ),
    .pocket_blank_screen ( ana_pocket_blank ),

    .gun_game ( board_desc.gun_inputs ), .gun_active ( gun_active ), .gun_cal_btn ( pad[6] ), .gun_adj_btn ( {pad[8], pad[3:0]} ),
    .gun_aim_x ( gun_aim_x ), .gun_aim_y ( gun_aim_y ),
    .gun_fire ( gun_fire ), .gun_bomb ( gun_bomb ), .gun_coin ( gun_coin ),
    .gun_two ( gun2_active ), .gun_aim2_x ( gun2_aim_x ), .gun_aim2_y ( gun2_aim_y ),
    .gun_fire2 ( gun2_fire ), .gun_bomb2 ( gun2_bomb ),
    .gun_sync_low ( gun_sync_low ),

    .cart_tran_bank2 ( cart_tran_bank2 ), .cart_tran_bank2_dir ( cart_tran_bank2_dir ),
    .cart_tran_bank3 ( cart_tran_bank3 ), .cart_tran_bank3_dir ( cart_tran_bank3_dir ),
    .cart_tran_bank1 ( cart_tran_bank1 ), .cart_tran_bank1_dir ( cart_tran_bank1_dir ),
    .cart_tran_bank0 ( cart_tran_bank0 ), .cart_tran_bank0_dir ( cart_tran_bank0_dir ),
    .cart_tran_pin30 ( cart_tran_pin30 ), .cart_tran_pin30_dir ( cart_tran_pin30_dir ),
    .cart_pin30_pwroff_reset ( cart_pin30_pwroff_reset ),
    .cart_tran_pin31 ( cart_tran_pin31 ), .cart_tran_pin31_dir ( cart_tran_pin31_dir )
);

endmodule
`default_nettype wire
