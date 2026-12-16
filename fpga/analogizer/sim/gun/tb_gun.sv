// GunCon end to end: the core's video timing (xb_video_timing), the real SNAC module with
// the PSX pad reader and guncon_sio, analogizer_guncon, a light gun model on port 1 that
// only sees the sync line and the beam, and a second device (gun or pad) on port 2.
// Usage: sh run.sh
`timescale 1ns/1ps
module tb_gun;
    reg clk = 0, rst = 1;
    always #10 clk = ~clk;                       // 50 MHz clk_sys

    // ------------------------------------------------ raster, registered as in the core
    wire       ce_pix, ce_out, hblank, vblank, hsync, vsync;
    wire [8:0] hcnt, vcnt;
    xb_video_timing vt (
        .clk(clk), .reset(rst), .ce_pix(ce_pix), .hcnt(hcnt), .vcnt(vcnt),
        .hblank(hblank), .vblank(vblank), .hsync(hsync), .vsync(vsync),
        .v0(), .line_start(), .vbl_irq(), .latch_pulse(), .hires(1'b0), .ce_out(ce_out),
        .ohcnt(), .oline(), .ohblank(), .ohsync()
    );
    reg       c_hs = 0, c_vs = 0, c_hb = 1, c_vb = 1;       // xb_core outputs
    reg       a_hs = 0, a_vs = 0, a_hb = 1, a_vb = 1;       // core_top video tap
    reg [8:0] c_x = 0, c_y = 0, a_x = 0, a_y = 0;
    always @(posedge clk) begin
        if (ce_out) begin c_hs <= hsync; c_hb <= hblank; c_x <= hcnt; end
        c_vs <= vsync; c_vb <= vblank; c_y <= vcnt;
        if (ce_pix) begin
            a_hs <= c_hs; a_vs <= c_vs; a_hb <= c_hb; a_vb <= c_vb; a_x <= c_x; a_y <= c_y;
        end
    end

    // ------------------------------------------------ DUTs
    reg         allow = 1;
    wire        ena, poll_tgl, done_tgl, ok, seen, sync_low;
    wire [15:0] gbtn, gx, gy, p1, p2;
    wire [31:0] p1j;
    reg         cal_btn = 0;
    reg  [4:0]  adj_btn = 0;            // {L, right, left, down, up}
    wire [7:0]  aim_x, aim_y;
    wire        fire, bomb, coin;

    wire        upd1, upd2, ok2, two, fire2, bomb2;
    wire [15:0] gbtn2, gx2, gy2;
    wire [7:0]  aim2_x, aim2_y;

    analogizer_guncon dut (
        .clk(clk), .rst(rst), .allow(allow), .id_seen(seen),
        .ena(ena), .poll_tgl(poll_tgl), .done_tgl(done_tgl), .upd1(upd1), .ok(ok), .buttons(gbtn), .x(gx), .y(gy),
        .upd2(upd2), .ok2(ok2), .buttons2(gbtn2), .x2(gx2), .y2(gy2),
        .two(two), .aim2_x(aim2_x), .aim2_y(aim2_y), .fire2(fire2), .bomb2(bomb2),
        .cal_btn(cal_btn), .adj_btn(adj_btn),
        .hs(a_hs), .vs(a_vs), .vblank(a_vb),
        .aim_x(aim_x), .aim_y(aim_y), .fire(fire), .bomb(bomb), .coin(coin),
        .sync_low(sync_low)
    );

    // cartridge pins (configuration B): CLK pin30, CMD pin31, ATT bank1, DAT/ACK bank0
    wire [7:6] bk1;
    wire       p30, p31, dat, ack_n;
    wire [7:4] bk0_in = {dat, ack_n, 2'b11};

    openFPGA_Pocket_Analogizer_SNAC #(.MASTER_CLK_FREQ(50_000_000)) snac (
        .i_clk(clk), .i_rst(rst), .conf_AB(1'b1), .game_cont_type(5'h11),
        .i_n64_stick_dirs(1'b0),
        .i_VIB_SW1(2'b00), .i_VIB_DAT1(8'h00), .i_VIB_SW2(2'b00), .i_VIB_DAT2(8'h00),
        .p1_btn_state(p1), .p1_joy_state(p1j), .p2_btn_state(p2), .p2_joy_state(),
        .p3_btn_state(), .p4_btn_state(), .busy(),
        .CART_BK0_OUT(), .CART_BK0_IN(bk0_in), .CART_BK0_DIR(),
        .CART_BK1_OUT_P76(bk1), .CART_PIN30_OUT(p30), .CART_PIN30_IN(1'b1),
        .CART_PIN30_DIR(), .CART_PIN31_OUT(p31), .CART_PIN31_IN(1'b1), .CART_PIN31_DIR(),
        .DBG_TX(), .o_stb(), .o_ps2_code_new(), .o_ps2_code(),
        .o_mouse_valid(), .o_mouse_btn(), .o_mouse_dx(), .o_mouse_dy(), .o_mouse_dz(),
        .o_mouse_ready(),
        .i_gun_ena(ena), .i_gun_poll_tgl(poll_tgl), .o_gun_seen(seen), .o_gun_done_tgl(done_tgl),
        .o_gun_ok(ok), .o_gun_btn(gbtn), .o_gun_x(gx), .o_gun_y(gy),
        .o_gun_upd1(upd1), .o_gun_upd2(upd2), .o_gun_ok2(ok2), .o_gun_btn2(gbtn2), .o_gun_x2(gx2), .o_gun_y2(gy2)
    );

    // ------------------------------------------------ gun
    wire link = !sync_low;                       // open drain + pull-up
    int  tx = 160, ty = 112;                     // pixel the gun points at
    wire beam = !a_hb && !a_vb && (int'(a_x) == tx) && (int'(a_y) == ty);
    int  tx2 = 80, ty2 = 50;                     // pixel a second gun points at
    wire beam2 = !a_hb && !a_vb && (int'(a_x) == tx2) && (int'(a_y) == ty2);
    // two devices on the shared lines (pulled up, driven low by the selected one). Both can
    // be moved between ports: port 1 = ATT1 (bk1[6]), port 2 = ATT2 (bk1[7]).
    int  gun_port = 1, aux_port = 2;
    wire dat_g, ack_g, dat_p, ack_p;
    assign dat   = dat_g & dat_p;
    assign ack_n = ack_g & ack_p;
    guncon_model gun (
        .csync_n(link), .beam(beam), .beam_level(8'hFF),
        .sck(p30), .cmd(p31), .att_n(gun_port == 2 ? bk1[7] : bk1[6]),
        .dat(dat_g), .ack_n(ack_g)
    );
    guncon_model joy (                           // a second gun, or with another ID a pad
        .csync_n(link), .beam(beam2), .beam_level(8'hFF),
        .sck(p30), .cmd(p31), .att_n(aux_port == 2 ? bk1[7] : bk1[6]),
        .dat(dat_p), .ack_n(ack_p)
    );

    // the sync line must never carry pulses shorter than a horizontal sync
    int glitches = 0;
    realtime t_edge = 0;
    always @(link) begin
        if (allow && t_edge > 0 && $realtime - t_edge < 3000.0) glitches++;
        t_edge = $realtime;
    end

    // ------------------------------------------------ helpers
    int checks = 0, errors = 0;
    task automatic check(input bit cond, input string what);
        checks++;
        if (!cond) begin
            errors++;
            $display("FAIL: %s (ena=%b ok=%b aim=%0d,%0d raw=%0d,%0d)", what, ena, ok, aim_x, aim_y, gx, gy);
        end
    endtask
    task automatic frames(input int n); repeat (n) @(posedge a_vb); #2_000_000; endtask
    function automatic bit near_(input int a, input int b, input int tol);
        return (a - b <= tol) && (b - a <= tol);
    endfunction
    task automatic point(input int x, input int y, input string what);
        tx = x; ty = y; frames(3);
        check(near_(int'(aim_x), x * 4 / 5, 2) && near_(int'(aim_y), y * 8 / 7, 2),
              $sformatf("%s: pixel %0d,%0d", what, x, y));
    endtask

    int fires = 0, fires2 = 0;
    always @(posedge fire) fires++;
    always @(posedge fire2) fires2++;

    // with two guns every read must be over when the vertical sync starts
    bit watch_vs = 0;
    int in_vsync = 0;
    always @(posedge a_vs) if (watch_vs && bk1 != 2'b11) in_vsync++;

    task automatic point2(input int x, input int y, input string what);
        tx2 = x; ty2 = y; frames(5);
        check(near_(int'(aim2_x), x * 4 / 5, 2) && near_(int'(aim2_y), y * 8 / 7, 2),
              $sformatf("%s: pixel %0d,%0d got %0d,%0d", what, x, y, aim2_x, aim2_y));
    endtask

    localparam shortint unsigned SELECT = 16'h0001, START = 16'h0008,
                                 TRIANGLE = 16'h1000, CIRCLE = 16'h2000, CROSS = 16'h4000, SQUARE = 16'h8000;

    // calibration with a gun that has its own offset, holding the console button
    task automatic calibrate(input string what);
        int n;
        gun.opt_x = 30; gun.opt_y = 7;
        tx = 160; ty = 112; frames(3);
        check(!near_(int'(aim_x), 128, 8), {what, ": offset visible before calibrating"});
        n = fires;
        cal_btn = 1;
        frames(2); gun.trigger = 1; frames(3);
        check(aim_x == 8'd128 && aim_y == 8'd128, {what, ": the shot sets the centre"});
        // the calibrate button is released first, with the trigger still held
        cal_btn = 0; frames(3);
        check(fires == n && !fire, {what, ": the calibration shot is not fired in the game"});
        gun.trigger = 0; frames(3);
        point(40, 30, {what, ", calibrated"});
        point(280, 190, {what, ", calibrated"});
        gun.trigger = 1; frames(3); check(fire, {what, ": the next pull fires"});
        gun.trigger = 0; frames(3);
        // back to a gun without offset, calibrated again
        gun.opt_x = 0; gun.opt_y = 0; tx = 160; ty = 112; frames(3);
        cal_btn = 1; frames(2); gun.trigger = 1; frames(3); gun.trigger = 0; cal_btn = 0; frames(3);
    endtask

    int hx, hy, n0, n1;
    // range: n presses of a direction with X held (and L to shrink)
    task automatic press(input int bit_n, input int n, input bit shrink);
        adj_btn[4] = shrink;
        repeat (n) begin adj_btn[bit_n] = 1; frames(1); adj_btn[bit_n] = 0; frames(1); end
        adj_btn = 0;
    endtask
    function automatic int stretched(input int v, input int steps);
        int d; d = v - 128;
        v = 128 + ((d * (64 + steps)) >>> 6);
        return v < 0 ? 0 : v > 255 ? 255 : v;
    endfunction
    task automatic range_test();
        int rx, ry, lx, ly, x0;
        tx = 280; ty = 190; frames(4); rx = aim_x; ry = aim_y;
        tx = 40;  ty = 30;  frames(4); lx = aim_x; ly = aim_y;
        press(3, 4, 0); tx = 280; ty = 190; frames(4);
        check(aim_x == rx && aim_y == ry, "D-pad without X changes nothing");
        cal_btn = 1; press(3, 8, 0); frames(2);
        check(near_(int'(aim_x), stretched(rx, 8), 1) && aim_y == ry, $sformatf("X + right stretches the right side (%0d -> %0d)", rx, aim_x));
        tx = 40; ty = 30; frames(4);
        check(near_(int'(aim_x), lx, 1) && near_(int'(aim_y), ly, 1), "the left side and the top stay");
        press(2, 4, 0); press(0, 4, 0); press(1, 6, 0); frames(2);
        check(near_(int'(aim_x), stretched(lx, 4), 1) && near_(int'(aim_y), stretched(ly, 4), 1), "X + left and X + up stretch those sides");
        tx = 280; ty = 190; frames(4);
        check(near_(int'(aim_y), stretched(ry, 6), 1), "X + down stretches the bottom");
        x0 = aim_x;
        press(3, 8, 1); press(2, 4, 1); press(0, 4, 1); press(1, 6, 1); frames(2);
        check(near_(int'(aim_x), rx, 1) && near_(int'(aim_y), ry, 1) && x0 > rx, "with L held the D-pad shrinks: back to nominal");
        press(3, 60, 0); frames(2); check(near_(int'(aim_x), stretched(rx, 32), 1), "right side stops at +32 steps");
        press(3, 32, 1);
        cal_btn = 0; frames(2);
    endtask

    initial begin
        joy.plugged = 0;
        repeat (100) @(posedge clk); rst = 0;

        // ---------------- one player: a gun on port 1 and nothing else
        frames(4);
        check(ena && ok, "gun detected on port 1");
        check(!two && !ok2, "nothing on port 2");
        point(160, 112, "centre");
        point(2, 2, "top left");
        point(317, 2, "top right");
        point(2, 221, "bottom left");
        point(317, 221, "bottom right");
        point(100, 60, "mid");
        check(p1 == 16'h0 && p1j == 32'h80808080, "no SNAC word while the gun is in use");

        // without light the position stays
        hx = int'(aim_x); hy = int'(aim_y);
        gun.aiming = 0; tx = 250; ty = 150; frames(4);
        check(int'(aim_x) == hx && int'(aim_y) == hy, "no light keeps the position");
        gun.aiming = 1; frames(3);

        // gun buttons
        gun.trigger = 1; frames(3); check(fire && !bomb && !coin, "trigger = fire");
        gun.trigger = 0; gun.btn_a = 1; frames(3); check(bomb && !fire && !coin, "A = missile");
        gun.trigger = 1; frames(3); check(bomb && fire, "trigger and A together: vulcan and missile");
        gun.trigger = 0; gun.btn_a = 0; gun.btn_b = 1; frames(3); check(coin && !fire && !bomb, "B = coin");
        gun.btn_b = 0; frames(3); check(!coin && !bomb && !fire, "released");

        // gun A is the missile button: holding it does not calibrate
        gun.btn_a = 1; frames(2); gun.trigger = 1; frames(3);
        check(fire && bomb && !(aim_x == 8'd128 && aim_y == 8'd128), "gun A + trigger fires, no calibration");
        gun.btn_a = 0; gun.trigger = 0; frames(3);
        calibrate("console button");
        range_test();

        // a pad left in port 2 is ignored
        joy.dev_id = 8'h41; joy.plugged = 1; joy.extra = SELECT | START | SQUARE | CROSS | CIRCLE | TRIANGLE;
        frames(6);
        check(ena && ok && !two && !ok2, "digital pad on port 2: not a gun");
        check(!coin && !fire && !bomb && !fire2 && !bomb2, "digital pad on port 2: ignored");
        point(200, 100, "with a digital pad on port 2");
        joy.dev_id = 8'h73; frames(6);
        check(ena && ok && !two && !coin, "analog pad on port 2: ignored");
        point(120, 80, "with an analog pad on port 2");

        // gun unplugged: the pins go back to the pad reader, and the port 2 pad is a pad
        joy.dev_id = 8'h41; joy.extra = 0; gun.plugged = 0; frames(75);
        check(!ena && !fire, "unplugged: pins given back");
        joy.extra = SELECT; frames(20); check(!ena, "stays with the pad reader");
        check(p2 != 16'h0, "port 2 pad reaches the pad word");
        joy.extra = 0; joy.plugged = 0;

        // a digital pad on port 1 is a pad, not a gun
        gun.plugged = 1; gun.dev_id = 8'h41; gun.trigger = 1; frames(40);
        check(!ena, "digital pad on port 1: no gun");
        check(p1 != 16'h0, "digital pad on port 1: seen as a pad");
        gun.trigger = 0; gun.plugged = 0; gun.dev_id = 8'h63; frames(3);

        // a gun on port 2 alone is not used: player 1's goes in port 1
        joy.dev_id = 8'h63; joy.plugged = 1; joy.trigger = 1; frames(40);
        check(!ena && !fire && !fire2, "gun on port 2 alone: not used as a gun");
        check(p2 != 16'h0, "gun on port 2 alone: seen as a pad");
        joy.trigger = 0;

        // ---------------- two players: the second gun was already there when gun 1 arrives
        gun.plugged = 1; frames(40);
        check(ena && ok && two && ok2, "two guns detected");
        watch_vs = 1;
        n0 = gun.polls; n1 = joy.polls; frames(20);
        check(near_(gun.polls - n0, 10, 1) && near_(joy.polls - n1, 10, 1),
              $sformatf("guns read on alternate frames: %0d and %0d in 20", gun.polls - n0, joy.polls - n1));
        point(60, 40, "two guns, player 1");
        point2(250, 180, "two guns, player 2");
        point(300, 200, "two guns, player 1");
        check(near_(int'(aim2_x), 200, 2) && near_(int'(aim2_y), 205, 2), "player 2 does not move with player 1");
        gun.trigger = 1; frames(5); check(fire && !fire2, "gun 1 trigger fires player 1 only");
        gun.trigger = 0; joy.trigger = 1; frames(5); check(fire2 && !fire, "gun 2 trigger fires player 2 only");
        joy.trigger = 0; joy.btn_a = 1; frames(5); check(bomb2 && !bomb && !fire2, "gun 2 A = player 2 missile");
        joy.btn_a = 0; joy.btn_b = 1; frames(5); check(coin && !bomb2 && !fire2, "gun 2 B = coin");
        joy.btn_b = 0; gun.btn_a = 1; frames(5); check(bomb && !bomb2 && !coin, "gun 1 A = player 1 missile");
        gun.btn_a = 0; frames(5); check(!fire && !fire2 && !bomb && !bomb2 && !coin, "both released");
        // each gun keeps its own calibration
        joy.opt_x = 30; joy.opt_y = 7; tx = 40; ty = 30; tx2 = 160; ty2 = 112; frames(5);
        check(!near_(int'(aim2_x), 128, 8), "gun 2 offset visible before calibrating");
        cal_btn = 1; frames(3); n0 = fires2; joy.trigger = 1; frames(5);
        check(aim2_x == 8'd128 && aim2_y == 8'd128, "the shot sets the centre of gun 2");
        cal_btn = 0; frames(5); check(fires2 == n0 && !fire2, "gun 2 calibration shot is not fired");
        joy.trigger = 0; frames(5);
        point2(40, 30, "gun 2 calibrated");
        point(280, 190, "gun 1 keeps its own calibration");
        check(in_vsync == 0, $sformatf("reads running into the vertical sync: %0d", in_vsync));
        watch_vs = 0;

        // second gun unplugged, then plugged again
        joy.plugged = 0; frames(12);
        check(ena && ok && !two && !fire2 && !bomb2, "gun 2 unplugged: player 1 goes on");
        point(100, 100, "after gun 2 left");
        joy.opt_x = 0; joy.opt_y = 0; joy.plugged = 1; frames(8);
        check(two, "gun 2 plugged again");

        // player 1's gun unplugged with two guns: the pins go back to the pad reader
        gun.plugged = 0; frames(150);
        check(!ena && !fire && !fire2 && !two, "gun 1 unplugged: pins given back");
        gun.plugged = 1; joy.plugged = 0; frames(40);
        check(ena && ok && !two, "gun 1 back, alone");

        // not a gun game / not PSX: everything off
        allow = 0; joy.dev_id = 8'h41; joy.plugged = 1; frames(3);
        check(!ena && !sync_low && !fire && !coin, "not allowed: off, sync line released");

        check(glitches == 0, $sformatf("sync line glitches: %0d", glitches));
        check(gun.errors == 0 && gun.polls > 50, $sformatf("gun model errors %0d, polls %0d", gun.errors, gun.polls));
        check(joy.errors == 0 && joy.polls > 50, $sformatf("port 2 model errors %0d, polls %0d", joy.errors, joy.polls));
        if (errors == 0) $display("PASS gun (%0d checks)", checks);
        else             $display("FAIL gun: %0d of %0d", errors, checks);
        $finish;
    end
endmodule
