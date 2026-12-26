# Security

Please report a weakness privately through "Report a vulnerability" on the Security tab of the
repository, not in a public issue.

## What the app protects against

| Risk | What the app does |
|---|---|
| A downloaded project runs programs through its build settings | Compiler flags and option files that can start programs, libraries with their own linker options, and package addresses you have not added yourself are used only after you agree. A later change asks again |
| A downloaded Git repository runs programs through its settings or hooks | They are listed and need your agreement before Git is started. Programs in the project folder are never run in place of Git |
| A web page controls the board through the shared serial port | The port listens on this computer only, on a random number, and refuses HTTP |
| A manipulated package list | Lists are loaded over HTTPS only. The engine checks every download against the checksum in the list |
| A damaged or manipulated MicroPython package | Only the official index, over HTTPS. Every file is compared with the checksum in the index and must stay inside the `lib` folder of the project; nothing is written when one of them is wrong |
| The window is taken over by content | No remote content, strict content security policy, sandbox and context isolation. The window can only make the calls in `src/shared/api.ts` and only change files inside opened projects |
| The program file is misused | It cannot run other scripts, ignores debugging switches and starts only from its own unchanged archive |

## What stays your decision

- Board packages contain compilers from their makers. Installing one means trusting its maker.
- The installer is not signed yet. Compare its SHA-256 value with the one on the release page.

## Data

The app sends no usage data. It connects to the package lists, to the download servers of the packages
you install, to the publisher of the RP2040 start-up code when you simulate a Pico for the first time,
to micropython.org when you open the list of packages, add one or install MicroPython, to the publisher of esptool
when MicroPython is installed on an ESP board, to the publisher of xPack OpenOCD
(https://github.com/xpack-dev-tools/openocd-xpack) when a chip is read or written through a debug probe for the
first time and no installed package brings OpenOCD,
to GitHub once a day to look for a new version (this can be switched off in the settings) and when you press
"Check for updates", and to your own remote when you press Pull or Push. Package lists
are refreshed once a day. Crash notes stay in `crash.log` on your computer.
