# Spartan-3E Starter Kit — Arkanoid

![Spartan-3E Starter Kit Board](docs/board.jpg)

Arkanoid (Breakout) clone for the Xilinx Spartan-3E Starter Kit (XC3S500E-FG320-4).

Pure VHDL, no CPU, no sprites — all game logic and rendering in hardware using fixed-point arithmetic and procedural pixel generation.

## Controls

- **Rotary encoder** — move paddle left/right
- **BTN_SOUTH** — launch ball / start game
- **BTN_NORTH** — pause
- **BTN_EAST** — reset

## Display

- **VGA** — 640×480 @ 60 Hz, 3-bit color (8 colors)
- **LCD** — score and level
- **LEDs** — lives remaining

## Requirements

- Xilinx ISE 14.7 (WebPack edition, free license)
- xc3sprog (JTAG programmer)
- Linux / WSL

## Setup

```bash
source /opt/Xilinx/14.7/ISE_DS/settings64.sh
```

## Build

```bash
make        # synthesize → bitstream
make clean  # remove build artifacts
```

## Program

```bash
sudo xc3sprog -c xpc -p 0 build/top.bit
```

### USB cable setup (WSL)

The cable often needs firmware loaded after power-cycle:

1. `lsusb | grep Xilinx` — if `03fd:000d`, firmware not loaded
2. `sudo fxload -t fx2 -I /opt/Xilinx/14.7/ISE_DS/ISE/bin/lin64/xusbdfwu.hex -D /dev/bus/usb/<bus>/<dev>`
3. Cable re-enumerates as `03fd:0008` — re-bind and re-attach from Admin PowerShell:
   ```powershell
   usbipd list
   usbipd bind --busid <BUSID>
   usbipd attach --wsl --busid <BUSID>
   ```
4. Verify: `lsusb | grep Xilinx` should show `03fd:0008`
5. Then program with `xc3sprog`

## Project Structure

```
src/
  top.vhd                    — top-level entity
  infrastructure/            — debounce, rotary decoder, LCD controller
  game/                      — ball, paddle, bricks, collision logic
  vga/                       — VGA timing + pixel renderer
constraints/
  top.ucf                    — pin assignments (clock, VGA, rotary, buttons, LEDs, LCD)
build/
  top.xst, top.prj           — synthesis scripts
```

## Documentation

- [VGA Display](docs/vga.md)
- [Switches, Buttons & LEDs](docs/switches-buttons-leds.md)
- [Character LCD](docs/lcd.md)
- [Clock Sources](docs/clock-sources.md)
