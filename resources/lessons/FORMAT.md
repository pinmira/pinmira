# Format of a lesson

One file per lesson, `<track number>-<number>-<short-name>.les`, UTF-8, LF. Both languages stand side by side:
`«Türkçe¦English»` (marks cannot be nested; text inside may run over several lines).

```
track: start                      one of TRACKS in src/shared/lessons.ts
title: «İlk programın¦Your first program»
goal: «…¦…»                       one sentence: what the reader can do afterwards
minutes: 6
words: «Pin¦Pin» = «…¦…»; …       new words of this lesson, separated by ";" (optional)
---
```

Below the head:

| Block | Written as |
|---|---|
| Heading, paragraph, lists, table | `## Text`, plain text, `- item`, `1. item`, `\| a \| b \|` (first row is the head) |
| In text | `**bold**`, `` `code` ``, `[text](lesson:01-02-output)` for another lesson |
| Code to look at | three backticks alone on a line, code, three backticks |
| Code to run | `:::run D2 A0` … `:::` — an editor with a Run button; the names after it become a button or a slider |
| MicroPython to run | `:::py GP14 A0` … `:::` — the same for MicroPython on a simulated Pico; `A0` is GP26 |
| Drawing | `:::svg` … `:::` — one `<svg viewBox="…">`; use `var(--ink)`, `--dim`, `--line`, `--accent`, `--good`, `--bad`, `--live`, `--side`, `--on` as colours, 15 px text |
| Formula | `:::math` … `:::`, plain text with ² ₀ × √ Σ, one formula per line |
| In depth | `:::deep Title` … `:::end` — closed at first; may hold all other blocks |
| Sources | `:::sources` … `:::`, lines like `- Publisher, *Title*, number, chapter <https://…>` |
| Boxes | `:::note`, `:::warn`, `:::task` … `:::` |
| Question | `:::quiz Question?` then `- [x] right => why` and `- [ ] wrong => why`, then `:::` |

A lesson has three floors. **The text itself** is for everybody, a ten-year-old included: a comparison from daily life,
short sentences, no formula. **`:::deep`** (one to three per lesson) is for engineers and universities: how it works
in the chip, formulas with a worked number, timing, limits, error, trade-offs. **`:::sources`** (exactly one, at the
end) names data sheets, standards or papers, with number and chapter. Every number in a lesson comes from one of them or
from a calculation that is shown. A source that was not opened is not listed.

- Start from zero: name a thing before using it, one idea per lesson, short sentences. No new word without explanation.
- Every lesson has at least one drawing, one `:::run` (unless it is only about electronics or another board family), one
  `:::task` and two or three questions whose wrong answers are real misunderstandings, each with a reason.
- Code to run is for the Uno, prints something or moves a pin within three seconds, and builds without warnings. Names in
  code and printed texts have no Turkish letters.
- Turkish uses "sen" and reads like Turkish, not like a translation.
