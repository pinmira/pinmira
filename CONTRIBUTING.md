# Contributing

Reports about real boards help most: most of the testing so far runs on simulated chips.

## Set up

```sh
npm install
npm run tools      # arduino-cli and clangd, once
npm run dev
```

## Checks

| Command | What it does |
|---|---|
| `npm run typecheck` | TypeScript, without output |
| `npm test` | Unit tests. Tests that need compiled programs or toolchains are skipped unless the variables below are set |
| `node test/e2e/run.mjs <folder>` | Drives the built app like a user and saves screenshots |
| `node test/e2e/more.mjs <folder>` | Second walkthrough: languages, themes, libraries, Pico debugging |
| `node test/e2e/features.mjs <folder>` | Git, two editors, replace, automatic saving, drag and drop, library updates |
| `node test/e2e/examples.mjs` | Builds all examples in both languages and runs those for the Uno in the simulator |
| `node test/e2e/reliability.mjs <folder>` | Harmful project, killed helper programs, files changed behind the app's back, minutes of serial data |
| `node test/e2e/guide.mjs <folder>` | The user guide in a browser; `guide-shots.mjs` makes its pictures again |
| `node test/e2e/sizes.mjs <folder>` | Every page at window sizes from 900×560 to 4K |

The walkthroughs need `npm run build` first and `PINMIRA_E2E`, a folder whose `data` holds installed
board packages (`arduino:avr`, `rp2040:rp2040`). Each test file names its own variables at the top.

## Rules

- Texts for the user live in `src/renderer/src/i18n.ts`, in Turkish and English. Add both.
- Examples live in `resources/samples`, one file for both languages: `«Türkçe¦English»`. Every one names its parts,
  wiring and something to try.
- `src/shared` must not import from Electron, Node or React.
- The window can only reach the system through the calls listed in `src/shared/api.ts`.
- No new dependency without a reason in the pull request. Its licence must fit AGPL-3.0.
- Never use the Arduino name or logo for the app itself.

By contributing you agree that your work is published under AGPL-3.0-or-later.
