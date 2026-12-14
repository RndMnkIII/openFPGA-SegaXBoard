![EmDav Sega X Board](banner.svg)

# EmDav Sega X Board v0.1.1

Nine arcade games for Analogue Pocket, built on [rossops' MiSTer X Board core](https://github.com/rossops/Arcade-SegaXBoard_MiSTer). Choose **openFPGA → Arcade Multi → Sega X Board**.

[Download the Pocket release](https://github.com/emdavfpga-code/openFPGA-SegaXBoard/releases/tag/v0.1.1)

v0.1.1 adds the EmDav platform card. The FPGA bitstream and all nine launchers are unchanged.

## Install

1. Extract **EmDav-Sega-X-Board-v0.1.1.zip** on your computer. The package includes nine launchers and no commercial ROMs or game keys.
2. If you already have the matching combined images, keep them in `Assets/segaxmulti/common`. Otherwise, place your own game ZIP files in a folder called `roms` inside the extracted package. Leave each game zipped.
3. From the extracted folder, run `py -3 tools/build_roms.py roms` on Windows or `python3 tools/build_roms.py roms` on macOS or Linux with Python 3.10 or later. Add `--game aburner2` to build only After Burner II. The script runs offline and writes verified images into `Assets/segaxmulti/common`. It skips incomplete sets and preserves differing existing images.
4. Merge **Assets**, **Cores** and **Platforms** into the root of the Pocket microSD. Keep existing unrelated folders. Safely eject the card and choose a game for which you built an image.

## Game files

| Game | Suggested input | Pocket image |
|---|---|---|
| A.B. Cop (World) | `abcop.zip` | `abcop.rom` |
| After Burner (Ver 1.31) | `aburner.zip` | `aburner131.rom` |
| After Burner II | `aburner2.zip` | `aburner2.rom` |
| GP Rider (World) | `gprider.zip` | `gpriders.rom` |
| Last Survivor | `lastsurv.zip` | `lastsurv.rom` |
| Line of Fire (World) | `loffire.zip` | `loffire.rom` |
| Racing Hero | `rachero.zip` | `rachero.rom` |
| Super Monaco GP (World, Rev B) | `smgp.zip` | `smgp.rom` |
| Thunder Blade (upright) | `thndrbld.zip` | `thndrbld.rom` |

The builder identifies chips by byte count and CRC32. Some sets need shared files from another archive. Put matching parent and clone archives together. See `tools/games.json` for chip names, CRCs and the final SHA-256 for each image. Renaming a ZIP to .rom will not work.

## Controls

| Pocket | Function |
|---|---|
| Select / Start | Insert credit / start |
| D-pad | Move, steer or aim |
| A / B | Game actions |
| R / L | Speed up or gas / slow down or brake |
| X / Y | Unassigned |

Press the Analogue button and open **Core Settings**. Service Mode defaults to Off. To operate the cabinet switches, select **Enter Test**, resume, then choose **Navigate**. In Navigate only, Select sends Service and Start sends Test. Return to Off for gameplay.

## Core Settings

- **Video and pause** — Arcade 4:3, square pixels or fill, scanlines at three strengths, and optional dimming after ten seconds paused.
- **Controls** — D-pad, docked analog or both. Adjust response, range and inversion. AB denotes After Burner. Choose ramp or snap with centering or hold. Release the stick before enabling AB Analog Zero.
- **Line of Fire** — Cursor speed and crosshair visibility. X and Y never open diagnostics.
- **Cabinet options** — Free Play, Difficulty, Demo Sounds, Allow Continue and Flight Game Lives. Settings are shared across games. Unsupported choices retain the original cabinet defaults. Some changes require a game reset.

## Scope

Single player, native 320 × 224 video and front stereo output. No rear board audio, 640 × 448 sprite mode, external lightgun or persistent scores. Last Survivor aims with movement. Super Monaco GP uses its default difficulty. Report any issues with the game revision, controller and settings.

## Pocket screenshots

| | |
|---|---|
| ![After Burner (Ver 1.31)](screenshots/aburner131.png) | ![After Burner II](screenshots/aburner2.png) |
| ![A.B. Cop (World)](screenshots/abcop.png) | ![GP Rider (World)](screenshots/gpriders.png) |
| ![Last Survivor](screenshots/lastsurv.png) | ![Racing Hero](screenshots/rachero.png) |
| ![Super Monaco GP (World, Rev B)](screenshots/smgp.png) | ![Thunder Blade (upright)](screenshots/thndrbld.png) |

## Build and credits

Quartus Prime Lite 23.1 targeting 5CEBA4F23C8. The released bitstream uses 14,325 of 18,480 ALMs and 217 of 308 memory blocks. Worst constrained setup and hold slack across four timing corners are +0.376 ns and +0.032 ns. These figures do not validate external asynchronous SRAM timing.

In the source package, run `quartus_sh --flow compile ap_core` from `fpga`, then run `python3 build_bitstream.py` from the source root. Quartus generates a timestamp during compilation, so rebuilds may differ. See [CREDITS.md](CREDITS.md) for attribution and [LICENSE](LICENSE) for GPLv3.

Released bitstream SHA-256

`f353d2c80a24db4cb976ab6ea8af5edfdcd7d3e2c271cd7acfd55773aef9f97e`
