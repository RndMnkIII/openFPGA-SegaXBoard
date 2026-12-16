#!/bin/sh
# Verilator 5 bench of the GunCon path (SNAC module, guncon_sio, analogizer_guncon and a gun
# models) on the core's video timing. Usage: sh run.sh   (builds in a temporary directory, or in $GUN_SIM_OUT)
set -e
here=$(cd "$(dirname "$0")" && pwd)
a="$here/../.."
out=${GUN_SIM_OUT:-$(mktemp -d)}
mkdir -p "$out"
cat > "$out/ps2_stub.v" <<'EOS'
module ps2_keyboard #(parameter clk_freq=50000000, parameter debounce_counter_size=8)(input clk, input ps2_clk, input ps2_data, output ps2_code_new, output [7:0] ps2_code);
assign ps2_code_new = 1'b0; assign ps2_code = 8'h00;
endmodule
EOS
awk '/^\(\* altera_attribute/ {p=1} p {print}' "$a/analogizer_layer.sv" > "$out/analogizer_synch.sv"
verilator --binary --timing -O3 --x-assign fast --x-initial fast -Wno-fatal -Wno-WIDTH -Wno-UNUSED -Wno-PINCONNECTEMPTY \
    -Wno-DECLFILENAME -Wno-CASEINCOMPLETE -Wno-UNDRIVEN -Wno-UNOPTFLAT -Wno-MULTIDRIVEN -Wno-SYNCASYNCNET \
    -Wno-TIMESCALEMOD -Wno-PINMISSING -Wno-BLKANDNBLK -Wno-LATCH -Wno-INITIALDLY -Wno-COMBDLY -Wno-CASEOVERLAP \
    --top-module tb_gun --Mdir "$out/obj" \
    "$a/../rtl/xb_pkg.sv" "$a/../rtl/video/xb_video_timing.sv" "$out/ps2_stub.v" "$out/analogizer_synch.sv" \
    "$a/rtl/analogizer_n64.sv" "$a/rtl/openFPGA_Pocket_Analogizer_SNAC.sv" "$a/rtl/serlatch_gc.v" "$a/rtl/pcengine_gc.v" \
    "$a/rtl/pcengine_game_controller_multitap.v" "$a/rtl/dualshock_controller.v" "$a/rtl/clock_divider_fract.v" \
    "$a/rtl/analogizer_psx.sv" "$a/rtl/guncon_sio.sv" "$a/analogizer_guncon.sv" \
    "$here/guncon_model.sv" "$here/tb_gun.sv" > "$out/build.log" 2>&1 || { grep -m30 -i error "$out/build.log"; exit 1; }
"$out/obj/Vtb_gun" | tee "$out/run.log" | grep -E "PASS|FAIL" || true
grep -q "^PASS" "$out/run.log"
