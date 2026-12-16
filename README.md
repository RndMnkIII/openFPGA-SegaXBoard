![EmDav Sega X Board](banner.svg)

# EmDav Sega X Board v0.1.2

[![Analogizer](https://img.shields.io/badge/ANALOGIZER-Setup_guide-d97706?style=for-the-badge)](Analogizer.md)

**Using an Analogizer? Read the [Analogizer guide](Analogizer.md):** video outputs, SNAC controllers and the GunCon.

Open **Arcade Multi > Sega X Board** for the nine-game collection or choose any game directly under **Arcade**. Enable platform grouping on your Pocket to see both categories.

[Download the Pocket release](https://github.com/emdavfpga-code/openFPGA-SegaXBoard/releases/tag/v0.1.2)

This EmDav port builds on [rossops' MiSTer core](https://github.com/rossops/Arcade-SegaXBoard_MiSTer). All ten launchers use the same FPGA bitstream as v0.1.0. The standalone launchers still need on-device testing.

## Install

1. Extract **EmDav-Sega-X-Board-v0.1.2.zip** on your computer. The package contains no game ROMs or keys.
2. **Already have packed images?** Keep them in `Assets/segaxmulti/common/` for the collection. Copy each image to its individual folder below for direct launch. Create missing folders if necessary. Skip to step 4.
3. **Starting with game ZIPs?** Put your own archives in a folder called `roms` inside the extracted package. Keep them zipped. From the extracted directory run `py -3 tools/build_roms.py roms` on Windows or `python3 tools/build_roms.py roms` on macOS or Linux with Python 3.10 or later. The offline builder checks the images and populates both menus. Use `--game aburner2` to build only After Burner II. Use `--out FOLDER` for a single custom output folder instead.
4. Merge **Assets**, **Cores** and **Platforms** into the microSD root. Keep existing unrelated folders. Safely eject the card, open **openFPGA** and select an installed game.

## Game files

| Game | Suggested input | Pocket image | Arcade folder |
|---|---|---|---|
| A.B. Cop (World) | `abcop.zip` | `abcop.rom` | `Assets/sxabcop/common/` |
| After Burner (Ver 1.31) | `aburner.zip` | `aburner131.rom` | `Assets/sxaburner131/common/` |
| After Burner II | `aburner2.zip` | `aburner2.rom` | `Assets/sxaburner2/common/` |
| GP Rider (World) | `gprider.zip` | `gpriders.rom` | `Assets/sxgpriders/common/` |
| Last Survivor | `lastsurv.zip` | `lastsurv.rom` | `Assets/sxlastsurv/common/` |
| Line of Fire (World) | `loffire.zip` | `loffire.rom` | `Assets/sxloffire/common/` |
| Racing Hero | `rachero.zip` | `rachero.rom` | `Assets/sxrachero/common/` |
| Super Monaco GP (World, Rev B) | `smgp.zip` | `smgp.rom` | `Assets/sxsmgp/common/` |
| Thunder Blade (upright) | `thndrbld.zip` | `thndrbld.rom` | `Assets/sxthndrbld/common/` |

The builder identifies chips by byte count and CRC32. Some sets need shared files from another archive. Put matching parent and clone archives together. See `tools/games.json` for chip names, CRCs and the final SHA-256 for each image. Renaming a ZIP to .rom will not work.

## Controls

| Pocket | Function |
|---|---|
| Select / Start | Insert credit / start |
| D-pad | Move, steer or aim |
| A / B | Game actions |
| R / L | Speed up or gas / slow down or brake |
| X / Y | Unassigned (Line of Fire uses them, see below) |

Press the Analogue button and open **Core Settings**. Service Mode defaults to Off. To operate the cabinet switches, select **Enter Test**, resume, then choose **Navigate**. In Navigate only, Select sends Service and Start sends Test. Return to Off for gameplay.

## Line of Fire controls

The cabinet has two mounted guns, each with a trigger (**Vulcan**) and a **MISSILE** button (grenade launcher), and no Start button. The core takes two players.

| Function | Pocket / Dock pad | PlayStation pad | N64 pad | GunCon |
|---|---|---|---|---|
| Aim | D-pad, docked stick | D-pad, left stick | D-pad, stick | Point the gun |
| Vulcan | A, R | ○, R1, R2 | Z, A, R, C-right | Trigger |
| Missile | B, L | ×, L1 | B, L | A (left side) |
| Both MISSILE buttons | Y | □ | C-up | – |
| Insert coin | Select | Select | C-down | – |
| Start (a service input) | Start | Start | Start | B (right side) |
| Calibrate a GunCon (hold, shoot the centre) | X | △ (pad next to the gun) | – | – |

- **Both MISSILE buttons** presses the two players' at once, which is how the game's GUN ADJUSTMENT screen is left.
- **Stick aim** needs Core Settings → **Stick Input** = Analog or Analog + D-Pad. With D-Pad, the default, the stick moves the crosshair like the D-pad does.
- **Player 2** plays with a second SNAC pad (assignment SNAC P1/P2 → P1/P2), a second controller on the Dock, or a second GunCon, with the same buttons. The game is set to a single coin chute, so both players insert coins into the same counter. Player 2's crosshair is yellow.

**Light gun** ([Analogizer](Analogizer.md) with a PlayStation SNAC type, a 15 kHz CRT and the gun sync cable): player 1's GunCon goes in SNAC **port 2**. In port 1 there can be a normal PlayStation pad, used only for Select, Start, △ and □, or a second GunCon for player 2. While a gun is in use, the Pocket's D-pad, A, B, L and R do not play for player 1. With one gun, player 2 can only use a controller on the Dock.

![Line of Fire: GunCon and Analogue Pocket controls](docs/loffire-controls.png)

![Line of Fire: PlayStation and N64 pad controls](docs/loffire-pads.png)

In **Service Mode = Navigate**, Select sends Service and Start (also the gun's B) sends Test.

## Analogizer

This branch adds [Analogizer](https://github.com/RndMnkIII/Analogizer/wiki) support: analog video (RGBS, RGsB, YPbPr, Y/C and 31 kHz) and SNAC controllers, including analog sticks and a GunCon light gun for Line of Fire. It builds and meets timing, but is not tested on hardware yet. Remove any game cartridge before using it. Analogizer by [RndMnkIII](https://x.com/RndMnkIII).

The full instructions are in the **[Analogizer guide](Analogizer.md)**.

### GunCon (Line of Fire)

Line of Fire takes one or two GunCons. Ports and buttons are in [Line of Fire controls](#line-of-fire-controls); wiring and calibration are in [Analogizer.md](Analogizer.md#guncon-light-gun-line-of-fire).

## Core Settings

- **Video and pause** — Arcade 4:3, square pixels or fill, scanlines at three strengths, and optional dimming after ten seconds paused.
- **Controls** — D-pad, docked analog or both. Adjust response, range and inversion. AB denotes After Burner. Choose ramp or snap with centering or hold. Release the stick before enabling AB Analog Zero.
- **Line of Fire** — Cursor speed and crosshair visibility. X and Y never open diagnostics.
- **Cabinet options** — Free Play, Difficulty, Demo Sounds, Allow Continue and Flight Game Lives. Settings are shared across games. Unsupported choices retain the original cabinet defaults. Some changes require a game reset.

## Scope

Single player except Line of Fire, which takes two. Native 320 × 224 video and front stereo output. No rear board audio, 640 × 448 sprite mode, external lightgun (other than the GunCon through [Analogizer](Analogizer.md#guncon-light-gun-line-of-fire)). The game's backup memory (settings and scores) is saved when you quit the core from the Pocket menu; saving is not yet tested on hardware. Last Survivor aims with movement. Super Monaco GP uses its default difficulty. Report any issues with the game revision, controller and settings.

## Pocket screenshots

| | |
|---|---|
| ![After Burner (Ver 1.31)](screenshots/aburner131.png) | ![After Burner II](screenshots/aburner2.png) |
| ![A.B. Cop (World)](screenshots/abcop.png) | ![GP Rider (World)](screenshots/gpriders.png) |
| ![Last Survivor](screenshots/lastsurv.png) | ![Racing Hero](screenshots/rachero.png) |
| ![Super Monaco GP (World, Rev B)](screenshots/smgp.png) | ![Thunder Blade (upright)](screenshots/thndrbld.png) |

## Build and credits

Quartus Prime Lite 23.1 targeting 5CEBA4F23C8. The released bitstream uses 14,325 of 18,480 ALMs and 217 of 308 memory blocks. Worst constrained setup and hold slack across four timing corners are +0.376 ns and +0.032 ns. These figures do not validate external asynchronous SRAM timing.

In the source package, run `quartus_sh --flow compile ap_core` from `fpga`, then run `python3 build_bitstream.py` from the source root. Run ./Package.ps1 with PowerShell 7 on Windows to generate the collection and all nine standalone launchers under dist/. Quartus generates a timestamp during compilation, so rebuilds may differ. See [CREDITS.md](CREDITS.md) for attribution and [LICENSE](LICENSE) for GPLv3.

Released bitstream SHA-256

`f353d2c80a24db4cb976ab6ea8af5edfdcd7d3e2c271cd7acfd55773aef9f97e`

