Unofficial **Analogizer** build of the Sega X Board core for Analogue Pocket, based on v0.1.2 of EmDav's port.

## What it adds

- Analog video on the Analogizer adapter: RGBS, RGsB, YPbPr, Y/C and 31 kHz scandoubler.
- SNAC controllers: DB15, NES, SNES, PC Engine, PlayStation and N64, with analog sticks.
- Line of Fire: one or two GunCon / G-Con 45 light guns on a 15 kHz CRT, a second player, a gamepad layout and aim
  set-up from the Pocket.
- The game's backup RAM is saved to the SD card (also without an Analogizer).

Full guide: [Analogizer.md](https://github.com/RndMnkIII/openFPGA-SegaXBoard/blob/analogizer/Analogizer.md)

## Install

Unzip onto the root of the SD card. It uses the same core IDs as the official package, so it replaces it. No ROMs are
included: build them as the README describes. **Remove any game cartridge from the Pocket before using this build.**

## Status

Pre-release. It meets timing in GitHub Actions. Early hardware testing was done with one GunCon on a CRT; the latest
aim set-up controls, two guns and most SNAC types have not been tried on hardware.

Source code: this tag (GPL-3.0-or-later).
