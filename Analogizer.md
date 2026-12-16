# Analogizer support — Sega X Board

Analog video and original-controller (SNAC) support for this Pocket port through the
[Analogizer](https://github.com/RndMnkIII/Analogizer/wiki) adapter, by
[RndMnkIII](https://x.com/RndMnkIII). The adapter itself (setup, revisions, configuration) is documented in the
[Analogizer wiki](https://github.com/RndMnkIII/Analogizer/wiki).

**Line of Fire:** [light guns, one or two players](#line-of-fire-with-light-guns) · [gamepads](#line-of-fire-with-gamepads)

This is mostly a change to the Pocket wrapper. The changes in the Sega X Board logic (`fpga/rtl/xb_core.sv`) are all
for the light guns: the crosshair option also applies in lightgun mode, player 2's gun mode and crosshair are chosen
apart from player 1's, the shots can be offset, and there is a light screen to set up the aim.

**Status: meets timing in GitHub Actions. Early hardware testing with one GunCon on a CRT; the latest aim set-up controls, two guns and the other checks in [Verification](#verification) are untested.**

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
N64 (type `0x15`, on the N64 SNAC board). A SNAC pad assigned to a player replaces the Pocket controls for that
player. Line of Fire is the only two-player game here (assignment SNAC P1/P2 → P1/P2); for the others use an
assignment that feeds SNAC P1 to Pocket P1.

| Pocket key | Function in this core | N64 pad |
|---|---|---|
| Select | Insert credit | Z |
| Start | Start | Start |
| D-pad | Move, steer or aim | D-pad (and stick, see below) |
| A, B | Game actions | A, B |
| R | Speed up / gas | R |
| L | Slow down / brake | L |

X, Y, C buttons, L2 and R2 are not used, except in [Line of Fire](#line-of-fire-with-gamepads).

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
- **Line of Fire**: the stick or D-pad moves the gun cursor. For light guns see [Line of Fire with light guns](#line-of-fire-with-light-guns).

## Line of Fire with light guns

**One player: GunCon in port 1. Two players: a second GunCon in port 2.** No gamepad is needed and there is nothing
to set in the menus: the core notices the guns by itself.

![How to connect one or two light guns](docs/loffire-gun-setup.png)

### What you need

- The PlayStation SNAC adapter (configuration B) and a PlayStation SNAC type (`0x10` to `0x13`) in
  `analogizer.bin`.
- One or two G-Con45 / NPC-103 guns.
- A **15 kHz CRT** (RGBS, RGsB, YPbPr or Y/C). A gun cannot read the Pocket screen or the 31 kHz modes.
- The gun sync cable on the Pocket **link port**, the same as for the Analogizer PlayStation core and Analogizer
  Toolbox.

### Playing

1. Connect the guns as in the drawing. With two guns, both video plugs need the sync signal.
2. Start Line of Fire. The core switches to gun mode when the gun in port 1 answers.
3. Calibrate each gun: hold **X** on the Pocket, aim at the centre of the screen and pull the trigger.
4. Press **B** on the gun (or **Select** on the Pocket) to insert a coin.

### Setting up the aim

The white crosshair (yellow for player 2) is what the core gives the game. Work in this order:

1. **Light screen:** **X + Y** swaps the game's picture for a light one with a frame, a centre mark and the
   crosshairs (red: player 1, blue: player 2), so the gun always sees light. **X + Y** again goes back. The game goes on
   behind it.
2. **Centre:** hold **X**, aim at the centre mark and pull the trigger.
3. **Edges:** if the crosshair falls short of where you aim on one side, hold **X** and press the **D-pad** towards
   that side, once per step. With **L** held as well the side shrinks. The centre does not move.
4. **The game's own adjustment:** this is what turns the crosshair's position into the place where the shots land,
   and it is kept in the backup save. If the shots land well away from the crosshair, record it again: in test mode
   open **GUN ADJUSTMENT** and pull the trigger to start; hold **L + Up + Left** on the Pocket (the crosshair jumps to
   that corner) and pull the trigger; hold **L + Down + Right** and pull the trigger; leave with **Y**.
5. **What is left:** if the shots still land away from the crosshair, hold **R** and press the **D-pad** the way the
   shots have to move.

### Buttons

![Buttons on the light gun and on the Pocket](docs/loffire-controls.png)

| Action | Gun (both players) | Pocket |
|---|---|---|
| Aim | Point at the screen | – |
| Vulcan | Trigger | – |
| Missile | A (left side) | – |
| Insert coin | B (right side) | Select |
| Start (a service input) | – | Start |
| Calibrate the centre | Trigger, while X is held | X |
| Stretch / shrink one side | – | X + D-pad / X + L + D-pad |
| Move the shots | – | R + D-pad |
| Hold the gun at an edge | – | L + D-pad |
| Light screen on / off | – | X + Y |
| Both players' MISSILE buttons | – | Y |

In **Service Mode = Navigate**, Select (or a gun's B) sends Service and Start sends Test.

### Good to know

- The calibration shot is not fired in the game. Centre, edges and shot offset are kept until you quit the core (each
  gun has its own centre; edges and offset are shared). The crosshair needs **Line of Fire Crosshair** on. The game's
  own GUN ADJUSTMENT is saved in backup memory.
- With one gun the yellow crosshair only appears once a second controller on the Dock presses a button.
- In dark scenes the gun sees no light and the last position is kept. More CRT brightness helps.
- While a gun is in use no SNAC pad is read. With one gun, player 2 can use a controller on the Dock.
- A gun in port 2 alone is not used: player 1's gun goes in port 1.
- With two guns each one is read every other frame (30 times a second).

## Line of Fire with gamepads

Without a gun, a pad moves a crosshair. For two pads use the SNAC assignment **P1/P2**. For proportional aim with the
stick, set **Core Settings → Stick Input** to Analog + D-Pad.

![PlayStation and N64 pad buttons](docs/loffire-pads.png)

| Action | PlayStation pad | N64 pad |
|---|---|---|
| Aim | D-pad, left stick | D-pad, stick |
| Vulcan | ○, R1, R2 | Z, A, R, C-right |
| Missile | ×, L1 | B, L |
| Both players' MISSILE buttons | □ | C-up |
| Insert coin | Select | C-down |
| Start (a service input) | Start | Start |

## Install

The standalone launchers and the collection share the bitstream. Copy the packaged `Cores`, `Assets` and
`Platforms` folders as described in the [README](README.md), then put `analogizer.bin` in
`Assets/analogizer/common/`.

## Source changes

| File | Change |
|---|---|
| `fpga/analogizer/` (new) | Analogizer layer: wrapper (`analogizer_layer.sv`), GunCon (`analogizer_guncon.sv`, `rtl/guncon_sio.sv`), openFPGA_Pocket_Analogizer v1.4 RTL, `.qip`, `.sdc` and Verilator benches (`sim/`) |
| `fpga/core/core_top.sv` | Cartridge port driven by the layer, video tap, SNAC merge into controller words and sticks, settings read-back, Pocket blanking, GunCon buttons, aim and link-port sync; Line of Fire player 2 and button layout |
| `fpga/core/pocket_nvram.sv` (new) | Saves the game's backup RAM to the SD card (also without an Analogizer) |
| `fpga/rtl/xb_core.sv` | The crosshair option also applies in lightgun mode; gun mode and crosshair of player 2 apart from player 1's; shot offset and light setup screen for the guns |
| `fpga/rtl/mem/sdram.sv` | Synthesis attribute so that the `SDRAM_BA` register sits at its pin (timing) |
| `fpga/ap_core.qsf` | Adds `analogizer/analogizer.qip` |
| `Cores/EmDav.SegaXMulti/core.json` | Platform id `analogizer`, `cartridge_adapter` 0 |
| `Cores/EmDav.SegaXMulti/data.json` | Data slot 10, `analogizer.bin` at `0xF7000000`; data slot 2, backup RAM at `0x40000000` |
| `Package.ps1` | Standalone launchers keep the Analogizer and backup RAM slots and the platform id |

The layer comes from the author's BAZSET Analogizer branch (module names changed), with these additions made for
this core: analog stick merge and N64 scaling in the wrapper, an input that stops the N64 stick from also setting
the D-pad, and centred sticks for a digital PlayStation pad selected as an analog type.

The GunCon path follows the light gun test of the author's Analogizer Toolbox and drives the sync line the same
way (SO of the link port as an open-drain composite sync, with the pull-up on the adapter). `guncon_sio.sv` comes
from the Toolbox with these changes: player 1's gun is on port 1 and player 2's on port 2 (the Toolbox looks for one
gun on either port), two guns are read on alternate frames, and the transfer length follows the device ID. New here:
detection by the pad reader (port 1), the conversion to this game's gun range and the button mapping.

## Build

Built by `.github/workflows/analogizer-build.yml` (Quartus Prime Lite 23.1std.1; artifacts only, no release) on 2026-12-16, two players, two GunCons and the backup RAM save included:

| | Released v0.1.2 | With Analogizer |
|---|---|---|
| ALMs (of 18,480) | 14,325 | 16,610 (90 %) |
| M10K blocks (of 308) | 217 | 230 (75 %) |
| Worst setup slack (with Analogizer: slow corners) | +0.376 ns | +0.373 ns |

No setup, hold, recovery, removal or pulse-width slack is negative. The same note as upstream applies: these figures do
not validate external asynchronous SRAM timing. The workflow artifacts are the reversed bitstream, the Quartus
reports and the package made by `Package.ps1`.

## Verification

- `fpga/analogizer/sim/n64/run.sh` and `run_snac.sh`: N64 Joybus engine and its connection to the SNAC module.
- `fpga/analogizer/sim/layer/run.sh`: controller and stick merge in the wrapper, and when the GunCon is allowed.
- `fpga/analogizer/sim/gun/run.sh`: the SNAC module with the PSX pad reader and `guncon_sio.sv`, the core's video
  timing and light gun models on both ports: detection, aim at the corners and centre, buttons, calibration, pads left
  in port 2 ignored, two guns (alternate reads, separate aim, buttons and calibration, no read running into the
  vertical sync), unplugging either gun, a digital pad on port 1 and a gun on port 2 alone. The models are
  idealisations, not measurements.
- Verilator lint of `core_top.sv` with the game modules and two Analogizer files replaced by port-only stubs. The
  backup RAM save has no bench.

To check on hardware: video on each output, each SNAC type, stick feel per game, `analogizer.bin` loading from the
collection (instance JSON) as well as from the standalone launchers, and the Pocket screen blanking. For the
GunCon: detection on port 1, aim and calibration on a CRT, how it copes with the game's dark scenes, and two guns
sharing the sync line. Also: player 2 with pads, and that the backup RAM is saved on
quit and loaded back.

## Licence

GPL-3.0-or-later, like the core. Component notices are kept in each file.
