# Analogizer support — Sega X Board

Analog video and original-controller (SNAC) support for this Pocket port through the
[Analogizer](https://github.com/RndMnkIII/Analogizer/wiki) adapter, by
[RndMnkIII](https://x.com/RndMnkIII). The adapter itself (setup, revisions, configuration) is documented in the
[Analogizer wiki](https://github.com/RndMnkIII/Analogizer/wiki).

This is a change to the Pocket wrapper. In the Sega X Board logic (`fpga/rtl/`) one expression changes: the
crosshair option also applies in lightgun mode.

**Status: compiles and meets timing in GitHub Actions; not yet tested on hardware, GunCon included.** See [Verification](#verification).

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
- **Line of Fire**: the stick or D-pad moves the gun cursor. For a light gun see [GunCon](#guncon-light-gun-line-of-fire).

## GunCon light gun (Line of Fire)

A G-Con45 / NPC-103 on SNAC aims in Line of Fire. You need:

- The gun in **port 2** of the SNAC PlayStation adapter (adapter configuration B), and a PlayStation SNAC type
  (`0x10` to `0x13`) in `analogizer.bin`.
- The gun sync cable on the Pocket **link port**, wired as for the Analogizer PlayStation core and Analogizer
  Toolbox: SO as an open-drain composite sync, with the pull-up on the adapter.
- A **15 kHz CRT** on RGBS, RGsB, YPbPr or Y/C. The gun cannot read the Pocket screen or the 31 kHz modes.
- Optional: a normal PlayStation pad in **port 1** (digital, DualShock or analog joystick) for the controls that
  are not the gun's.

There is no menu option: when the device in port 2 identifies itself as a GunCon, the core switches to gun mode.
A gun in port 1 is not used as a gun. After about one second without an answer from port 2 the core goes back to
reading normal pads. Without a gun, everything works as described above.

### Controls in gun mode

| Function | GunCon (port 2) | Pad (port 1) | Pocket |
|---|---|---|---|
| Aim | Point the gun | – | – |
| Fire | Trigger | – | – |
| Bomb | B | – | – |
| Insert credit | A, short press | Select | Select |
| Start | A, held half a second (inserts a credit first) | Start | Start |
| Calibrate: hold it and pull the trigger | A | Triangle | X |
| Service / Test (Service Mode = **Navigate**) | A short / held | Select / Start | Select / Start |

- Aim, fire and bomb are the gun's only: A, B, the D-pad and the sticks of the pad and the Pocket do not play.
- The gun and the pad in port 1 play as player 1, whatever the SNAC assignment.
- **Calibrate** once after loading the core: hold the calibration button, aim at the centre of the screen and pull
  the trigger. That shot is not fired in the game. With the pad or the Pocket button no credit is added. It is not
  saved. With **Line of Fire Crosshair** on, the white cross shows where the core reads the gun and the yellow one
  marks the centre. Cursor speed does not apply to the gun.
- The gun only reports a position when the point it aims at is bright enough. In dark scenes the last position
  is kept; more CRT brightness helps.

## Install

The standalone launchers and the collection share the bitstream. Copy the packaged `Cores`, `Assets` and
`Platforms` folders as described in the [README](README.md), then put `analogizer.bin` in
`Assets/analogizer/common/`.

## Source changes

| File | Change |
|---|---|
| `fpga/analogizer/` (new) | Analogizer layer: wrapper (`analogizer_layer.sv`), GunCon (`analogizer_guncon.sv`, `rtl/guncon_sio.sv`), openFPGA_Pocket_Analogizer v1.4 RTL, `.qip`, `.sdc` and Verilator benches (`sim/`) |
| `fpga/core/core_top.sv` | Cartridge port driven by the layer, video tap, SNAC merge into controller words and sticks, settings read-back, Pocket blanking, GunCon buttons, aim and link-port sync |
| `fpga/rtl/xb_core.sv` | The crosshair option also applies in lightgun mode (used by the GunCon) |
| `fpga/ap_core.qsf` | Adds `analogizer/analogizer.qip` |
| `Cores/EmDav.SegaXMulti/core.json` | Platform id `analogizer`, `cartridge_adapter` 0 |
| `Cores/EmDav.SegaXMulti/data.json` | Data slot 10, `analogizer.bin` at `0xF7000000` |
| `Package.ps1` | Standalone launchers keep the Analogizer slot and platform id |

The layer comes from the author's BAZSET Analogizer branch (module names changed), with these additions made for
this core: analog stick merge and N64 scaling in the wrapper, an input that stops the N64 stick from also setting
the D-pad, and centred sticks for a digital PlayStation pad selected as an analog type.

The GunCon path follows the light gun test of the author's Analogizer Toolbox and drives the sync line the same
way. `guncon_sio.sv` comes from the Toolbox with these changes: the gun is fixed to port 2 (the Toolbox tries both
ports), a normal pad in port 1 is read right after it, and the transfer length follows the device ID. New here:
detection by the pad reader (port 2 only), the conversion to this game's gun range and the button mapping.

## Build

Built by `.github/workflows/analogizer-build.yml` (Quartus Prime Lite 23.1std.1; artifacts only, no release) on 2026-12-16, GunCon (port 2) and port 1 pad included:

| | Released v0.1.2 | With Analogizer |
|---|---|---|
| ALMs (of 18,480) | 14,325 | 16,181 (88 %) |
| M10K blocks (of 308) | 217 | 230 (75 %) |
| Worst setup slack (with Analogizer: slow corners) | +0.376 ns | +0.267 ns |

No setup, hold, recovery, removal or pulse-width slack is negative. The same note as upstream applies: these figures do
not validate external asynchronous SRAM timing. The workflow artifacts are the reversed bitstream, the Quartus
reports and the package made by `Package.ps1`.

## Verification

- `fpga/analogizer/sim/n64/run.sh` and `run_snac.sh`: N64 Joybus engine and its connection to the SNAC module.
- `fpga/analogizer/sim/layer/run.sh`: controller and stick merge in the wrapper, and when the GunCon is allowed.
- `fpga/analogizer/sim/gun/run.sh`: the SNAC module with the PSX pad reader and `guncon_sio.sv`, the core's video
  timing, a light gun model on port 2 and a pad on port 1: detection, aim at the corners and centre, gun and pad
  buttons, calibration from each of the three buttons, digital, analog and missing pad, unplugging the gun, a
  digital pad on port 2 and a gun on port 1. The models are idealisations, not measurements.
- Verilator lint of `core_top.sv` with the game modules and two Analogizer files replaced by port-only stubs.

To check on hardware: video on each output, each SNAC type, stick feel per game, `analogizer.bin` loading from the
collection (instance JSON) as well as from the standalone launchers, and the Pocket screen blanking. For the
GunCon: detection on port 2, the pad in port 1, aim and calibration on a CRT, and how it copes with the game's
dark scenes.

## Licence

GPL-3.0-or-later, like the core. Component notices are kept in each file.
