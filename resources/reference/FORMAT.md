# Format of the command reference

One file per group, `<two digits>-<group>.ref`, UTF-8, LF. Both languages side by side: `«Türkçe¦English»`, as in lessons.

```
group: «Sayısal giriş çıkış¦Digital input and output»
---
# digitalWrite
«Bir çıkış pinini yüksek (HIGH) ya da alçak (LOW) yapar.¦Sets an output pin high (HIGH) or low (LOW).»
use: digitalWrite(pin, value)
param: pin = «pin numarası¦number of the pin»
param: value = «HIGH ya da LOW¦HIGH or LOW»
gives: «…¦…»                      what it returns; left out when nothing
code:
void setup() { … }
void loop() { … }
:end
trap: «…¦…»                       the usual mistake, one or two sentences; may be repeated
boards: «…¦…»                     only when boards differ
see: pinMode digitalRead          other entries, separated by spaces
lesson: 01-02-output              lesson that explains it, when there is one
```

- The first line below the name says in one sentence what it does, for a beginner. Order of the lines as above; `code` is needed except for
  punctuation and very small entries, is a whole sketch of at most 15 lines, builds for the Uno without warnings and shows a result over Serial or on a pin.
- Names of entries are exactly what is typed in code: `Serial.print`, `analogRead`, `for`, `&&`, `#define`, `String.substring`.
- Letters outside ASCII are not used in code.

A file with `lang: python` in its head is about MicroPython. Entries are named `print`, `Pin`, `Pin.value`, `time.sleep_ms`; the code runs
on the simulated Pico.
