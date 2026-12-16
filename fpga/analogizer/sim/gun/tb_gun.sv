// GunCon end to end: the core's video timing (xb_video_timing), the real SNAC module with
// the PSX pad reader and guncon_sio, analogizer_guncon and a light gun model that only sees
// the sync line and the beam. Usage: sh run.sh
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
    wire [15:0] gbtn, gx, gy, p1;
    wire [31:0] p1j;
    wire [7:0]  aim_x, aim_y;
    wire        fire, bomb, coin, start;

    analogizer_guncon dut (
        .clk(clk), .rst(rst), .allow(allow), .id_seen(seen),
        .ena(ena), .poll_tgl(poll_tgl), .done_tgl(done_tgl), .ok(ok), .buttons(gbtn), .x(gx), .y(gy),
        .hs(a_hs), .vs(a_vs), .vblank(a_vb),
        .aim_x(aim_x), .aim_y(aim_y), .fire(fire), .bomb(bomb), .coin(coin), .start(start),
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
        .p1_btn_state(p1), .p1_joy_state(p1j), .p2_btn_state(), .p2_joy_state(),
        .p3_btn_state(), .p4_btn_state(), .busy(),
        .CART_BK0_OUT(), .CART_BK0_IN(bk0_in), .CART_BK0_DIR(),
        .CART_BK1_OUT_P76(bk1), .CART_PIN30_OUT(p30), .CART_PIN30_IN(1'b1),
        .CART_PIN30_DIR(), .CART_PIN31_OUT(p31), .CART_PIN31_IN(1'b1), .CART_PIN31_DIR(),
        .DBG_TX(), .o_stb(), .o_ps2_code_new(), .o_ps2_code(),
        .o_mouse_valid(), .o_mouse_btn(), .o_mouse_dx(), .o_mouse_dy(), .o_mouse_dz(),
        .o_mouse_ready(),
        .i_gun_ena(ena), .i_gun_poll_tgl(poll_tgl), .o_gun_seen(seen), .o_gun_done_tgl(done_tgl),
        .o_gun_ok(ok), .o_gun_btn(gbtn), .o_gun_x(gx), .o_gun_y(gy)
    );

    // ------------------------------------------------ gun
    wire link = !sync_low;                       // open drain + pull-up
    int  tx = 160, ty = 112;                     // pixel the gun points at
    wire beam = !a_hb && !a_vb && (int'(a_x) == tx) && (int'(a_y) == ty);
    int  port2 = 0;
    guncon_model gun (
        .csync_n(link), .beam(beam), .beam_level(8'hFF),
        .sck(p30), .cmd(p31), .att_n(port2 != 0 ? bk1[7] : bk1[6]),
        .dat(dat), .ack_n(ack_n)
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

    // coin / start timing, in polls
    int coin_polls = 0, first_start = -1, polls_a = 0, fires = 0;
    reg done_q = 0;
    always @(posedge clk) begin
        done_q <= done_tgl;
        if (done_q != done_tgl && gun.btn_a) begin
            repeat (2) @(posedge clk);
            polls_a++;
            if (coin) coin_polls++;
            if (start && first_start < 0) first_start = polls_a;
        end
    end
    always @(posedge fire) fires++;

    int hx, hy, n;
    initial begin
        repeat (100) @(posedge clk); rst = 0;

        frames(4);
        check(ena, "gun detected");
        point(160, 112, "centre");
        point(2, 2, "top left");
        point(317, 2, "top right");
        point(2, 221, "bottom left");
        point(317, 221, "bottom right");
        point(100, 60, "mid");
        check(p1 == 16'h0 && p1j == 32'h80808080, "no SNAC pad while the gun is in use");

        // without light the position stays
        hx = int'(aim_x); hy = int'(aim_y);
        gun.aiming = 0; tx = 250; ty = 150; frames(4);
        check(int'(aim_x) == hx && int'(aim_y) == hy, "no light keeps the position");
        gun.aiming = 1; frames(3);

        // buttons
        gun.trigger = 1; frames(3); check(fire && !bomb && !coin && !start, "trigger = fire");
        gun.trigger = 0; gun.btn_b = 1; frames(3); check(bomb && !fire && !coin, "B = bomb");
        gun.btn_b = 0; frames(3); check(!bomb && !fire, "released");
        gun.btn_a = 1; frames(45);
        check(coin_polls == 6, $sformatf("A: coin for 6 polls, got %0d", coin_polls));
        check(first_start == 31, $sformatf("A: start on poll 31, got %0d", first_start));
        check(start && !coin, "A held: start");
        gun.btn_a = 0; frames(3); check(!start && !coin, "A released");

        // calibration: a gun with its own offset, shot at the centre with A held
        gun.opt_x = 30; gun.opt_y = 7;
        tx = 160; ty = 112; frames(3);
        check(!near_(int'(aim_x), 128, 8), "offset visible before calibrating");
        n = fires;
        gun.btn_a = 1; frames(2); gun.trigger = 1; frames(3);
        check(aim_x == 8'd128 && aim_y == 8'd128, "calibration shot sets the centre");
        check(fires == n, "the calibration shot is not fired in the game");
        gun.trigger = 0; gun.btn_a = 0; frames(3);
        point(40, 30, "calibrated");
        point(280, 190, "calibrated");

        // unplugged: back to the pad reader, and no false detection
        gun.plugged = 0; frames(75);
        check(!ena && !fire && !coin, "unplugged: port given back");
        frames(20); check(!ena, "stays with the pad reader");

        // a digital pad on the port is a pad, not a gun
        gun.plugged = 1; gun.dev_id = 8'h41; gun.trigger = 1; frames(40);
        check(!ena, "digital pad: no gun");
        check(p1 != 16'h0, "digital pad: its buttons reach the pad word");
        gun.trigger = 0; gun.dev_id = 8'h63;

        // gun on the second port
        gun.plugged = 0; frames(3); port2 = 1; gun.plugged = 1; frames(40);
        check(ena && ok, "gun on port 2");
        point(200, 100, "port 2");

        // not a gun game / not PSX: everything off
        allow = 0; frames(3);
        check(!ena && !sync_low && !fire, "not allowed: off, sync line released");

        check(glitches == 0, $sformatf("sync line glitches: %0d", glitches));
        check(gun.errors == 0 && gun.polls > 50, $sformatf("model errors %0d, polls %0d", gun.errors, gun.polls));
        if (errors == 0) $display("PASS gun (%0d checks)", checks);
        else             $display("FAIL gun: %0d of %0d", errors, checks);
        $finish;
    end
endmodule
