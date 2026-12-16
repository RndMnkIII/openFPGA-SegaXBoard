# EmDav Sega X Board v0.1.2

EmDav adapted [rossops' Sega X Board for MiSTer](https://github.com/rossops/Arcade-SegaXBoard_MiSTer) to Analogue Pocket on 2026-12-14. Changes include the Pocket framework integration, ROM transfer, memory interfaces, native sprite buffer, sprite address calculation, FM timing, input mapping and core settings. The game manifests derive from the upstream board definitions.

The core is distributed under GPLv3. See LICENSE and individual file headers. The ROM bridge uses the MIT license in LICENSE-bridge.txt. Analogue's APF and Intel/Altera components retain their original notices. The CPU microcode tables are components of fx68k. Game software is excluded. Screenshots illustrate gameplay and remain subject to the respective rights holders' rights.

## Analogizer support

Added on 2026-12-15 by RndMnkIII (Javier): the [Analogizer](https://github.com/RndMnkIII/Analogizer/wiki) adapter layer in `fpga/analogizer/`, which includes openFPGA_Pocket_Analogizer and the third-party video and controller modules named in its file headers. See [Analogizer.md](Analogizer.md). The GunCon support added on 2026-12-16 uses `guncon_sio.sv` from RndMnkIII's Analogizer Toolbox, modified here to read the gun on port 2 and a pad or a second gun on port 1.

## Upstream acknowledgments

The Sega custom chips, the board glue, the loader and the tooling in this
repository were written for this core from the references below. Several
pieces are other people's work, vendored under their own licences (pinned
commits in `docs/references.md`):

- **MAME** (mamedev.org) — the behavioural reference for the whole board:
  `segaxbd.cpp` and the 16-bit Sega device family (`segaic16`, `sega16sp`,
  `segaic16_road`, `segaic16_m`), `segapcm.cpp`, `cxd1095.cpp`, and
  `fd1094.cpp` by Nicola Salmoria, Andreas Naive and Charles MacDonald.
  Every custom chip model in `verif/models/` is a port of the MAME code,
  and MAME 0.289 produced the golden frames, traces and audio the RTL is
  checked against. GPL-2.0+ / BSD-3.
- **Charles MacDonald** — "Sega X-Board hardware notes" (2004), the
  real-hardware description of the sprite sequencing, memory map and I/O
  used where MAME simplifies (`docs/xboard_macdonald.txt`, via jtcores).
- **Jose Tejada (jotego)** — the YM2151 (`jt51`) and the FD1094 decryptor
  and control block from jtcores (`cores/s16`), GPL-3.
- **Jorge Cwik (ijor)** — `fx68k`, the cycle-accurate 68000 used for both
  CPUs, GPL-3.
- **Daniel Wallner, MikeJ, Sorgelig** — the T80 Z80 core, BSD-style.
- **Guy Hutchison** — `tv80`, the Verilog Z80 used by the Verilator
  simulations in place of the VHDL T80, MIT-style.
- **Alexey Melnikov (Sorgelig) and the MiSTer project** — the MiSTer
  framework (`sys/`), the MRA/ROM loading conventions, the audio filter
  and the DE10-Nano platform this runs on.
- **Meathax** — the Sega System 32 MiSTer core
  (https://github.com/meathax/s32), GPL-3: the repository layout follows
  it, and the SDRAM controller (`rtl/mem/sdram.sv`) and the DDR3 sprite
  framebuffer interface (`rtl/mem/xb_fb_if.sv`) are forks of its
  `sdram.sv` and `s32_fb_if.sv`; the `sys/` framework copy and the T80
  came from it as well.
- **Tools**: Verilator, Icarus Verilog, cocotb, capstone, numpy and Pillow
  for the verification flow; Quartus Prime 17.0 Lite for the FPGA build.

The core itself is GPL-3. Commercial ROMs are not included.
