# Changes

## 0.1.0

First public version.

- Build, upload, board and library manager on arduino-cli 1.6.1
- Serial monitor and plotter that work at the same time
- Flash and RAM by owner, versions pinned per project
- Completion, live errors and board checks with clangd 23.1.0
- Simulator for Uno, Nano, Mega 2560 and Raspberry Pi Pico, with unit tests and debugging
- Debugging on boards through OpenOCD or any GDB server, with conditions, watched variables, memory and peripheral registers
- From the pin map to the code, battery life, MicroPython packages
- MicroPython: projects, check while typing, run, write to the board, files on the board, installation, simulated Pico
- Course with 165 lessons, a command reference with 550 entries, more than 300 examples for all board families, with explanations, in Turkish and English
- Reads, backs up and restores the program on a board, and brings its source back where that is possible
- Interface and guide in Spanish and German (drafts); other languages can be added as one file
- Explains compiler messages, finds missing libraries and packages of the community
- Every board package on offer was installed and built with; many older ones only work because the app mends them (see `src/main/loose.ts`)
- STM8 and PIC32 boards
- High-contrast colours, wires and a lasting EEPROM in the simulator
- Synchronising with a cloud folder, several windows, own shortcuts, firmware for WiFi modules
- Git panel, two files side by side, replace in all files
- User guide in the app, starter examples, sizes that follow the window
- Build settings of downloaded projects are used only after you agree

Tried on a real Arduino Nano: upload, serial port, reading and restoring. Tried on a real STM32 Blue Pill with an
ST-Link V2: upload, debugging, reading and restoring. Not tried on real boards yet: all other boards and writing the
data folder.
