# Format of an example

One file per example, `<group>-<number>-<short-name>.ex`, UTF-8, LF. Everything that differs between the
languages is written as `«Türkçe¦English»`: texts, comments and names in the code.

```
name: «Yanip_Sonen_LED¦Blink»          folder and .ino name: A-Z a-z 0-9 _, at most 40 characters, unique
title: «Yanıp sönen LED¦Blinking LED»
cat: basics                            one of CATEGORIES in src/shared/examples.ts
boards: avr                            leave out = every board; else a list of the words that fits() in src/shared/examples.ts knows
lib: Servo                             library names as in the library manager, separated by commas; leave out if none
parts: «LED, 220 Ω direnç¦LED, 220 Ω resistor»
wiring: «Pin 9 → direnç → LED → GND¦Pin 9 → resistor → LED → GND»    needed when there are parts
about: «…¦…»                           one to three short sentences: what it does and why it is done this way
try: «…¦…»                             one small change or test that shows something
---
code of the .ino file
--- other.h
code of another file, if needed; a program for the computer goes into pc/, such as `---«pc/konus.py¦pc/talk.py»`
```

- Do not repeat title, parts or wiring in the code; they are put on top of it as a comment.
- Turkish uses "sen" and correct Turkish letters in texts and comments. Names in code and texts in "quotes" that are
  printed to the serial port have no Turkish letters.
- Must build without warnings (`--warnings all`) for its boards, and must not repeat an idea of another example.
- Check: `PINMIRA_E2E=<folder> node test/e2e/examples.mjs <part of the id>` and `npx vitest run test/examples.test.ts`.
