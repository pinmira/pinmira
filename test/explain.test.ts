import { expect, it } from 'vitest';
import { useLanguage } from '../src/shared/lang';
import { explain, near } from '../src/shared/explain';
it('explains what the compiler says', () => {
  const tr = (m: string) => { useLanguage('tr'); return explain(m); }, en = (m: string) => { useLanguage('en'); return explain(m); };
  expect(tr('fatal error: DHT.h: No such file or directory')).toMatchObject({ header: 'DHT.h' }); expect(tr("'Adafruit_SSD1306.h' file not found")).toMatchObject({ header: 'Adafruit_SSD1306.h' }); expect(tr("'Keyboard' was not declared in this scope")).toMatchObject({ include: 'Keyboard.h' });
  expect(tr("'digitalwrite' was not declared in this scope")?.text).toContain('digitalWrite'); expect(tr("'pinMdoe' was not declared in this scope")?.text).toContain('pinMode'); expect(tr("use of undeclared identifier 'sicaklik'")?.text).toContain('sicaklik'); expect(tr("'Lamba' does not name a type")?.header).toBeUndefined();
  expect(explain("expected ';' before ')' token")!.text).toMatch(/for/); expect(explain("redeclaration of 'int x'")!.text).toContain('int x');
  expect(explain("undefined reference to `Serial'")?.include).toBe('Adafruit_TinyUSB.h');
  for (const m of ["'else' without a previous 'if'", "stray '\\305' in program", "expected ';' before 'delay'", "expected '}' at end of input", "undefined reference to `loop'", "undefined reference to `Motor::dur()'", "multiple definition of `sayac'", "invalid conversion from 'const char*' to 'char' [-fpermissive]", "too few arguments to function 'void digitalWrite(uint8_t, uint8_t)'", 'lvalue required as left operand of assignment', "overflow in conversion from 'long int' to 'int' changes value", "stray '\\342' in program", 'text section exceeds available space in board', "a function-definition is not allowed here before '{' token", "'class Servo' has no member named 'atach'"]) { expect(tr(m)?.text, m).toBeTruthy(); expect(en(m)?.text, m).toBeTruthy(); }
  expect(tr('something nobody has seen')).toBeUndefined(); expect(tr("expected ‘;’ before ‘}’ token")?.text).toContain('Noktalı');
  expect([near('delay', 'dealy'), near('delay', 'dela'), near('delay', 'relay'), near('loop', 'lop'), near('delay', 'display'), near('tone', 'one')]).toEqual([true, true, true, false, false, false]);
});
