# Analogizer support — Sega X Board

Analog video and original-controller (SNAC) support for this Pocket port through the
[Analogizer](https://github.com/RndMnkIII/Analogizer/wiki) adapter, by
[RndMnkIII](https://x.com/RndMnkIII). The adapter itself (setup, revisions, configuration) is documented in the
[Analogizer wiki](https://github.com/RndMnkIII/Analogizer/wiki).

This is a change to the Pocket wrapper only. The Sega X Board logic in `fpga/rtl/` is not modified.

**Status: compiles and meets timing in GitHub Actions; not yet tested on hardware.** See [Verification](#verification).

## Before you use it

- **Remove any game cartridge from the Pocket.** This build powers the cartridge port and drives it for the
  Analogizer (`cartridge_adapter: 0`), even when `analogizer.bin` is absent.
- Settings are read from `Assets/analogizer/common/analogizer.bin` (created with the Analogizer Configurator).
  Without the file the defaults apply: RGBS output and no SNAC controller.

## Video

The core's native raster is 320 × 224 at a 6.25 MHz pixel rate: **15.625 kHz horizontal, 59.64 Hz vertical**.

| Output | Notes |
|---|---|
| RGBS, RGsB, YPbPr | 15 kHz, native timing |
| Y/C (S-Video / composite), NTSC and PAL | Subcarrier generated from the 50 MHz system clock |
| Scandoubler (31 kHz) | No filter, scanlines 25 / 50 / 75 %, or HQ2x |

- The Core Settings **Scanlines** and aspect options act on the Pocket/Dock image only. Scanlines on the analog
  output come from the Analogizer scandoubler modes.
- **Pause + Dim** also dims the analog output (CRT burn-in).
- The Pocket screen can be blanked from the Analogizer configuration.
- The analog output is released while the core is loading ROM files, so a CRT loses sync until the game starts.

## SNAC controllers

DB15, NES, SNES, PC Engine (2 and 6 button, multitap), PlayStation (digital and analog, 125 and 250 kHz) and
N64 (type `0x15`, on the N64 SNAC board). The core is single player: use an assignment that feeds SNAC P1 to
Pocket P1. A SNAC pad assigned to a player replaces the Pocket controls for that player.

| Pocket key | Function in this core | N64 pad |
|---|---|---|
| Select | Insert credit | Z |
| Start | Start | Start |
| D-pad | Move, steer or aim | D-pad (and stick, see below) |
| A, B | Game actions | A, B |
| R | Speed up / gas | R |
| L | Slow down / brake | L |

X, Y, C buttons, L2 and R2 are not used by this core.

### Analog sticks (PlayStation analog and N64)

These games were built around a flight stick, a wheel or a gun, so the SNAC sticks reach the core as analog axes.
The **Core Settings → Stick Input** option decides how they are used, as for a docked controller:

| Stick Input | SNAC stick | SNAC D-pad |
|---|---|---|
| D-Pad (default) | Acts as the D-pad (digital) | D-pad |
| Analog | Analog axis | No steering (same as a docked controller) |
| Analog + D-Pad | Analog axis | D-pad |

- **For proportional control choose Analog or Analog + D-Pad.** Response, range, inversion and AB Analog Zero
  apply to the SNAC stick too.
- PlayStation analog types (`0x12`, `0x13`): left stick steers or aims; right stick Y is the throttle, gas
  (up) and brake (down). A digital pad used with these types reads as a centred stick.
- N64: the single stick is scaled up (×1.625) because it only travels to about ±80. Use R and L for speed or
  pedals.
- **Digital pads** (DB15, NES, SNES, PC Engine): leave Stick Input on **D-Pad**.
- **Last Survivor** uses a digital joystick: the stick always acts as the D-pad.
- **Line of Fire**: the stick or D-pad moves the gun cursor. SNAC light guns are not supported.

## Install

The standalone launchers and the collection share the bitstream. Copy the packaged `Cores`, `Assets` and
`Platforms` folders as described in the [README](README.md), then put `analogizer.bin` in
`Assets/analogizer/common/`.

## Source changes

| File | Change |
|---|---|
| `fpga/analogizer/` (new) | Analogizer layer: wrapper (`analogizer_layer.sv`), openFPGA_Pocket_Analogizer v1.4 RTL, `.qip`, `.sdc` and Verilator benches (`sim/`) |
| `fpga/core/core_top.sv` | Cartridge port driven by the layer, video tap, SNAC merge into controller words and sticks, settings read-back, Pocket blanking |
| `fpga/ap_core.qsf` | Adds `analogizer/analogizer.qip` |
| `Cores/EmDav.SegaXMulti/core.json` | Platform id `analogizer`, `cartridge_adapter` 0 |
| `Cores/EmDav.SegaXMulti/data.json` | Data slot 10, `analogizer.bin` at `0xF7000000` |
| `Package.ps1` | Standalone launchers keep the Analogizer slot and platform id |

The layer comes from the author's BAZSET Analogizer branch (module names changed), with these additions made for
this core: analog stick merge and N64 scaling in the wrapper, an input that stops the N64 stick from also setting
the D-pad, and centred sticks for a digital PlayStation pad selected as an analog type.

## Build

Built by `.github/workflows/analogizer-build.yml` (Quartus Prime Lite 23.1std.1; artifacts only, no release) on 2026-12-15:

| | Released v0.1.2 | With Analogizer |
|---|---|---|
| ALMs (of 18,480) | 14,325 | 15,979 (86 %) |
| M10K blocks (of 308) | 217 | 230 (75 %) |
| Worst setup slack (with Analogizer: slow corners) | +0.376 ns | +0.267 ns |

No setup, hold, recovery, removal or pulse-width slack is negative. The same note as upstream applies: these figures do
not validate external asynchronous SRAM timing. The workflow artifacts are the reversed bitstream, the Quartus
reports and the package made by `Package.ps1`.

## Verification

- `fpga/analogizer/sim/n64/run.sh` and `run_snac.sh`: N64 Joybus engine and its connection to the SNAC module.
- `fpga/analogizer/sim/layer/run.sh`: controller and stick merge in the wrapper.
- Verilator lint of `core_top.sv` with the game modules and two Analogizer files replaced by port-only stubs.

To check on hardware: video on each output, each SNAC type, stick feel per game, `analogizer.bin` loading from the
collection (instance JSON) as well as from the standalone launchers, and the Pocket screen blanking.

## Licence

GPL-3.0-or-later, like the core. Component notices are kept in each file.
