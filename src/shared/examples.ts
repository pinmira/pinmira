// The built-in examples. One file holds both languages: «Türkçe¦English». The part before "---"
// describes the example, then come its files.
export interface Example { id: string; /** MicroPython instead of C++. */ python?: boolean; name: string; title: string; cat: string; boards: string[]; lib: string; parts: string; wiring: string; about: string; try: string; files: { name: string; text: string }[] }
export const CATEGORIES = ['basics', 'digital', 'analog', 'serial', 'sensors', 'display', 'motors', 'math', 'games', 'projects', 'bus', 'memory', 'design', 'network', 'pico', 'families', 'python'] as const;
const LABEL = { tr: { about: '', parts: 'Gerekenler: ', wiring: 'Bağlantı: ', try: 'Dene: ' }, en: { about: '', parts: 'You need: ', wiring: 'Wiring: ', try: 'Try it: ' } };

const wrap = (text: string, width = 96) => text.split(' ').reduce<string[]>((l, w) => { if (l.length && (l.at(-1)! + ' ' + w).length <= width) l[l.length - 1] += ' ' + w; else l.push(w); return l; }, []);
export function parseExample(id: string, source: string, lang: 'tr' | 'en'): Example {
  const text = source.replace(/\r\n/g, '\n').replace(/«([^¦»]*)¦([^»]*)»/g, (_m, tr: string, en: string) => (lang === 'tr' ? tr : en));
  if (/[«»¦]/.test(text)) throw new Error(`${id}: broken translation mark`);
  const parts = text.split(/^---(.*)\n/m), head = Object.fromEntries(parts[0].split('\n').filter(Boolean).map((l) => { const i = l.indexOf(':'); return [l.slice(0, i), l.slice(i + 1).trim()]; }));
  const e: Example = { id, name: head.name, title: head.title, cat: head.cat, boards: (head.boards ?? '').split(',').map((b) => b.trim()).filter(Boolean), lib: head.lib ?? '', parts: head.parts ?? '', wiring: head.wiring ?? '', about: head.about ?? '', try: head.try ?? '', files: [] };
  const py = head.lang === 'python', sign = py ? '#' : '//'; if (py) e.python = true;
  for (let i = 1; i < parts.length; i += 2) e.files.push({ name: parts[i].trim() || (py ? 'main.py' : `${e.name}.ino`), text: parts[i + 1] });
  const note = (['about', 'parts', 'wiring', 'try'] as const).filter((k) => e[k]).flatMap((k) => wrap(LABEL[lang][k] + e[k])).map((l) => `${sign} ${l}`).join('\n');
  e.files[0].text = `${sign} ${e.title}\n${sign}\n${note}\n\n${e.files[0].text}`;
  return e;
}
/** For searching: PID, pid and Pıd are the same, whatever language the computer uses. */
export const fold = (s: string) => s.toLowerCase().replace(/\u0307/g, '').replace(/ı/g, 'i');
/** Pins of most boards today work with 3.3 V; only the classic AVR boards and the UNO R4 use 5 V. */
export function volts(fqbn: string, p: Record<string, string> | undefined): 5 | 3.3 | undefined {
  const arch = fqbn.split(':')[1]; if (!arch) return undefined;
  return (arch === 'avr' && parseInt(p?.['build.f_cpu'] ?? '16000000') > 8e6) || arch === 'megaavr' || arch === 'renesas_uno' ? 5 : 3.3;
}
/** The wiring of this example would put 5 V on a pin of a 3.3 V board. */
export const tooHigh = (e: Pick<Example, 'wiring'>, fqbn: string, p: Record<string, string> | undefined) => volts(fqbn, p) === 3.3 && /\b5V\b/.test(e.wiring);
const HIGH = { tr: 'DİKKAT: Seçili kartın pinleri 3,3 V ile çalışır, 5 V onları bozabilir. Pine giden her ucu 5V yerine 3,3V\'a bağla. 5 V isteyen bir modülün çıkışını gerilim bölücüyle düşür (Öğren, ders 3-5).', en: 'CAREFUL: The pins of the selected board work with 3.3 V, and 5 V can damage them. Connect everything that leads to a pin to 3.3V instead of 5V. Bring the output of a module that needs 5 V down with a voltage divider (Learn, lesson 3-5).' };
/** Fits an example to the selected board: warning about 5 V, a name for the LED and the range of analogRead where the board has others. */
export function adapt(e: Example, lang: 'tr' | 'en', o: { high?: boolean; noLed?: boolean; fineAdc?: boolean; tinyUsb?: boolean; /** The LED of the board is on pin 2. */ led2?: boolean }): Example {
  if (e.python) return e;
  const files = e.files.map((f, i) => {
    let t = f.text;
    if (o.fineAdc && /\banalogRead\s*\(/.test(t) && /\b102[34]\b/.test(e.files.map((x) => x.text).join('\n')) && !/analogReadResolution/.test(t)) t = t.replace(/void setup\(\) \{(\r?\n)/, (m, nl: string) => `${m}  analogReadResolution(10);  // ${lang === 'tr' ? 'Bu kart 0-4095 olcer; ornek 0-1023 bekliyor.' : 'This board measures 0-4095; the example expects 0-1023.'}${nl}`);
    if (i) return { ...f, text: t };
    if (o.led2 && pinTaken(e, 2)) t = otherLed(e, t, lang); else if (o.noLed) t = withLed(t, lang);
    // On boards of Adafruit with an nRF52840, Serial lives in this library.
    if (o.tinyUsb && /\bSerial\b/.test(e.files.map((x) => x.text).join('\n')) && !/Adafruit_TinyUSB/.test(t)) t = '#ifdef USE_TINYUSB\n#include <Adafruit_TinyUSB.h>\n#endif\n\n' + t;
    if (o.high) t = wrap(HIGH[lang]).map((l) => '// ' + l).join('\n') + '\n//\n' + t;
    return { ...f, text: t };
  });
  return { ...e, files };
}
const pinTaken = (e: Example, pin: number) => new RegExp(`\\bpins?\\b[\\d\\s,ve–-]*\\b${pin}\\b`, 'i').test(e.wiring.replace(/(\d+)\s*[-–]\s*(\d+)/g, (_m, a: string, b: string) => Array.from({ length: Math.max(0, Math.min(20, Number(b) - Number(a) + 1)) }, (_x, i) => Number(a) + i).join(', ')));
/** On ESP boards the LED sits on pin 2, where many examples have their button. The LED moves to a free pin. */
function otherLed(e: Example, text: string, lang: string): string {
  if (!/\bLED_BUILTIN\b/.test(e.files.map((x) => x.text).join('\n'))) return text;
  const pin = [4, 5, 14, 13, 12].find((p) => !pinTaken(e, p)) ?? 4;
  return `// ${lang === 'tr' ? `DİKKAT: Bu kartın ışığı pin 2'dedir, ama bu örnek pin 2'yi başka işe kullanır. Pin ${pin} → 220 Ω direnç → LED → GND bağla.` : `CAREFUL: The light of this board is on pin 2, which this example uses for something else. Connect pin ${pin} → 220 Ω resistor → LED → GND.`}\n#undef LED_BUILTIN\n#define LED_BUILTIN ${pin}\n\n${text}`;
}
/** Some boards, such as the ESP32 Dev Module, have no name for their LED. The lines do nothing on all others. */
export const withLed = (text: string, lang: string) => (!/\bLED_BUILTIN\b/.test(text) || /#define LED_BUILTIN/.test(text) ? text : `#ifndef LED_BUILTIN\n#define LED_BUILTIN 2  // ${lang === 'tr' ? 'Bu kartta LED pininin adi yok; LED baska pindeyse degistir.' : 'This board has no name for the LED pin; change it if the LED is elsewhere.'}\n#endif\n\n${text}`);
/** Whether an example is made for the selected board. A name is an architecture (stm32, samd, megaavr, renesas_uno, nrf52, ch32v ...), a vendor (teensy) or one chip. */
export function fits(boards: string[], fqbn: string, p: Record<string, string> | undefined): boolean {
  if (!boards.length || !fqbn) return true;
  const mcu = (p?.['build.mcu'] ?? '').toLowerCase(), chip = (p?.['build.chip'] ?? '').toLowerCase(), [vendor, arch = ''] = fqbn.split(':');
  const chips: Record<string, () => boolean> = {
    uno: () => /^atmega(168|328)p?b?$/.test(mcu), mega: () => /^atmega(1280|2560)$/.test(mcu), leonardo: () => mcu === 'atmega32u4',
    // Teensy boards call themselves "avr" too, but have other chips.
    avr: () => arch === 'avr' && (!mcu || /^(at|lgt)/.test(mcu)), teensy: () => vendor === 'teensy',
    // SAMD51 boards have the same architecture name but other registers.
    samd21: () => arch === 'samd' && (!mcu || mcu === 'cortex-m0plus'),
    pico: () => arch === 'rp2040', pico2: () => arch === 'rp2040' && chip.startsWith('rp2350'),
    esp32s3: () => mcu === 'esp32s3', esp32c3: () => mcu === 'esp32c3',
  };
  return boards.some((b) => chips[b]?.() ?? b === arch);
}
