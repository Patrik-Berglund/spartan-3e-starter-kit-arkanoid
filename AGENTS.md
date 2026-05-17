# AGENTS.md

## Project

Arkanoid (Breakout) clone running on the Spartan-3E Starter Kit. Pure VHDL, no sprites — all rendering is procedural (rectangles, circles via coordinate comparison). Fixed-point arithmetic for ball physics.

## Board

Xilinx Spartan-3E Starter Kit (XC3S500E-FG320-4).

## Peripherals Used

- **VGA** — 640×480 @ 60 Hz, 3-bit color (8 colors), DB15
- **Rotary encoder** — paddle control (left/right)
- **Push buttons** — launch ball, pause, reset
- **LEDs** — lives remaining
- **Character LCD** — score and level display

## Toolchain

- Xilinx ISE 14.7 (CLI tools: xst, ngdbuild, map, par, bitgen)
- Source environment: `source /opt/Xilinx/14.7/ISE_DS/settings64.sh`
- Programmer: `xc3sprog` (not iMPACT — it has libusb issues on WSL)
- Language: VHDL-93 (the ISE 14.7 default — do NOT use `-vhdl2008`)
- No GUI tools — CLI only

## Build

```bash
source /opt/Xilinx/14.7/ISE_DS/settings64.sh
make
```

Flow: xst → ngdbuild → map → par → bitgen

## Program

```bash
sudo xc3sprog -c xpc -p 0 build/top.bit
```

### USB cable setup (WSL)

The cable often needs firmware loaded after power-cycle. Full sequence:

1. `lsusb | grep Xilinx` — if `03fd:000d`, firmware not loaded
2. `sudo fxload -t fx2 -I /opt/Xilinx/14.7/ISE_DS/ISE/bin/lin64/xusbdfwu.hex -D /dev/bus/usb/<bus>/<dev>`
3. Cable re-enumerates as `03fd:0008` — must re-bind and re-attach from Admin PowerShell:
   ```
   usbipd bind --busid <BUSID>
   usbipd attach --wsl --busid <BUSID>
   ```
4. Verify: `lsusb | grep Xilinx` should show `03fd:0008`
5. Then program with `xc3sprog`

## Architecture

- `src/top.vhd` — top-level: instantiates VGA, game logic, input, LCD
- `src/infrastructure/` — debounce, rotary decoder, LCD controller
- `src/game/` — game logic (ball, paddle, bricks, collisions)
- `src/vga/` — VGA timing + pixel renderer
- `constraints/top.ucf` — pin assignments
- `build/top.xst`, `build/top.prj` — synthesis scripts

## Design Approach

- **Fixed-point** — 10.6 format (10 integer bits for 0–639, 6 fractional for sub-pixel). All positions and velocities use this.
- **No sprites** — objects rendered procedurally by comparing current pixel coordinates against object bounds.
- **Single clock domain** — 50 MHz system clock, 25 MHz pixel clock enable (toggle).
- **Brick storage** — bit array in block RAM or registers (depends on grid size).

## Conventions

- All source in `src/`, constraints in `constraints/`, build scripts in `build/`
- Top-level entity is always named `top`
- UCF format for constraints (not XDC)
- Commit and push after every meaningful change — don't batch up work

## XST / VHDL-93 Gotchas

These cause synthesis errors in ISE 14.7 XST:

1. **No `-vhdl2008` option** — XST doesn't recognize it. Remove from .xst file.
2. **No `character'val()`** — use `to_unsigned(48 + x, 8)` instead.
3. **No division/modulo by non-power-of-2** — not synthesizable. Use shifts or lookup tables.
4. **No conditional expressions in port maps** — VHDL-2008 only. Use intermediate signals.
5. **No hex literals in aggregates** — `(others => x"20")` is invalid.
6. **`mkdir -p build/xst/tmp` required** — XST needs this directory. Makefile handles it.

## Design Gotchas

1. **Rotary encoder direction** — `rot_dir <= not b_deb` gives CW=increment on this board.
2. **Always debounce buttons** — physical buttons bounce ~2 ms. Debounce AND edge-detect.
3. **LCD init is timing-critical** — HD44780 power-on sequence must be followed exactly.
4. **VGA timing is strict** — wrong sync pulse widths = no display. Use the standard 640×480@60Hz timings.
