<img src="build/icon.png" width="96" alt="">

# Pinmira

An open-source desktop IDE for microcontroller boards. It has its own interface and uses
[arduino-cli](https://github.com/arduino/arduino-cli) as its engine, so any board that has a
package for that engine can be used.

> Early version. Building, simulation, tests and debugging of simulated chips are tested
> automatically. Uploading, reading a board and restoring it have been tried on a real Arduino Nano
> and on an STM32 Blue Pill with an ST-Link V2; the serial port on the Nano, hardware debugging on the
> Blue Pill. Other boards have **not been tried on real hardware yet**.

```mermaid
flowchart LR
  B[Board] --> C[Build] --> U[Upload] --> W[Watch]
  C --> M[Flash / RAM by owner]
  C --> S[Simulator] --> T[Unit tests]
  S --> D[Debugger]
  U --> D
```

![Simulator with live plot](docs/simulator.png)

## What it does

| Area | Features |
|---|---|
| Serial | Monitor with timestamps, hex view and logging; plotter with zoom, X-Y view, statistics and CSV export. Both read the same stream, so they work at the same time. Other programs can read along over TCP |
| Files on the board | Packs the `data` folder of a project as LittleFS and writes it to ESP8266, ESP32 and RP2040/RP2350 boards |
| Memory | Flash and RAM per project file, library and core, with the change since the last build |
| Reproducible builds | Pins board package and library versions per project in `sketch.yaml`, along with extra compiler flags, and keeps your comments in that file |
| Code intelligence | Completion, live errors, clang-tidy, rename and references through clangd, directly on `.ino` files |
| Board checks | Finds typical mistakes: `delay()` in an interrupt, shared variables without `volatile`, `millis()` overflow |
| Simulator | Runs programs for Uno, Nano, Mega 2560 and Raspberry Pi Pico in real time, with pins, analog inputs, wires between pins, serial and an EEPROM that keeps its content |
| Unit tests | Runs tests in the simulator, no board needed. Reads its own small test header, AUnit and Unity output |
| Debugging | Breakpoints with conditions, stop when a variable changes, stepping, changing values, call stack, memory and the registers of all peripherals by name and bit: in the simulator, on boards whose package supports OpenOCD, or through any GDB server |
| Files | Two files side by side, search and replace in the whole project, automatic saving, folders by drag and drop |
| MicroPython | Projects in Python beside C++: checked while you type by the compiler of MicroPython itself, run on the board without storing, written to the board (only changed files), files on the board listed, copied and deleted, packages of the official index added to the project, selected lines run on their own, MicroPython installed on 114 boards from the app (222 in the list), and everything also on a simulated Pico without a board |
| Learn | A course of 165 lessons in 14 parts, from “what is a board” to control, RTOS, network security, production and MicroPython. Every lesson has a text for beginners, drawings, a program that runs in the lesson, questions, an in-depth part and its sources |
| Command reference | About 550 entries for C++ and MicroPython with values, example and the usual mistake; also shown when the mouse rests on a command, and with Ctrl+F1 |
| Examples | More than 300 own examples for Arduino, ESP32, ESP8266, Pico, STM32, SAMD, nRF52 and other families, in C++ and MicroPython, with wiring and things to try, plus those of board packages and libraries, always opened as a copy. Warns when the wiring would put 5 V on a 3.3 V board |
| Read a board | Reads, backs up and restores the program on a board. Brings the source back when the app uploaded it or when it was stored on the board, and copies the files of MicroPython and CircuitPython boards. The way (USB, UF2 drive, serial loader, probe) follows from the chip |
| Errors | Explains the usual compiler and Python messages in plain words and finds the library for a missing header |
| Boards | Finds 430 more boards in 114 packages of the community and shows whose package it is before adding it. Every package on offer was installed and built with; those that no longer work with today's engine are mended by the app |
| Cloud | Keeps a project the same as its copy in OneDrive, Google Drive, Dropbox, a network folder or on a USB stick, and asks when both sides changed |
| Windows and keys | Several windows, each with its own project and port; shortcuts can be changed |
| Git | Changed files, comparison with the last commit, commit, discard, history, pull and push |
| Safety | Asks before it uses build settings of a downloaded project that could start other programs; keeps the letters of old files that are not UTF-8; never overwrites a file another program changed |
| Pin map | Functions of every pin, which pins the project uses and where two uses may collide; a click writes the name and the set-up line of a pin into the code |
| Battery life | How long a battery lasts for a board that works and sleeps, and what empties it |
| Languages | Turkish and English; Spanish and German as drafts. A language is one file and can be added without touching the code ([how](resources/languages/README.txt)). Lessons, examples and the reference are in Turkish and English |
| Interface | Light, dark and high-contrast colours. Follows the size of the window, from small laptops to 4K screens, or a size you choose (Ctrl +, Ctrl -, Ctrl 0) |

| Debugger in the simulator | Flash by owner |
|---|---|
| ![Debugger](docs/debugger.png) | ![Flash use](docs/memory.png) |

No other IDE has to be installed: the engine and the code
checker come with the app, and board packages are downloaded when you pick a board. If Arduino IDE
is installed, both share the same board packages, libraries and projects.

A [user guide](resources/guide/en.html) with pictures comes with the app (F1). What the app protects against is
described in [SECURITY.md](SECURITY.md).

## Known limits

- The simulator covers the ATmega168, 328P, 1280 and 2560 and the first core of the RP2040. Pico W and other chips are not simulated.
- The first Pico simulation needs an internet connection, because the start-up code of the chip is downloaded from Raspberry Pi.
- MicroPython was tried on the simulated Pico, not on real boards yet. Network, Bluetooth and the second core are not simulated.
- STM32 boards need STM32CubeProgrammer for the default upload method. It is not included.
- Reading a board was tried on a Nano and, through an ST-Link V2, on an STM32 Blue Pill, restoring included. For other families the commands were checked against the tools, not on hardware; protected chips and boards such as Teensy cannot be read.
- Windows is the only platform that has been tried so far.

## Build from source

You need Node.js 22 or newer. `npm run tools` downloads arduino-cli and clangd from their release
pages and checks them against the checksums in `scripts/tools.mjs`.

```sh
npm install
npm run tools      # arduino-cli and clangd, once
npm run dev        # start with live reload
npm run typecheck
npm test
npm run dist       # package for this computer
```

## Layout

```
src/main       engine, serial port, debugger, clangd, files (Node side)
src/preload    the only bridge between the two sides
src/renderer   user interface (React, Monaco)
src/shared     types, pin logic, simulator, board checks
resources      engine binary, gRPC definitions, test header
test           unit tests; test/e2e drives the built app
```

## Licence

[AGPL-3.0-or-later](LICENSE). See [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt) for the parts made by others.

Arduino is a trademark of Arduino SA. This project is independent and is not affiliated with
or endorsed by Arduino.
