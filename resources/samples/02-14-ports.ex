name: «Dogrudan_Port¦Direct_Port_Access»
title: «Pini doğrudan porttan değiştir¦Switch a pin through its port»
cat: digital
boards: uno
about: «digitalWrite pini tabloda arar, PWM'i kapatır ve kesmelere karşı korunur; bu 50 çevrimden uzun sürer. Porta doğrudan yazmak tek komuttur ama kod yalnız bu çipte çalışır.¦digitalWrite looks the pin up in a table, switches PWM off and guards against interrupts, which takes more than 50 cycles. Writing to the port is a single instruction, but the code only fits this chip.»
try: «Başka işleri de ölç: digitalWrite(9, HIGH) yerine analogRead(A0) ya da micros() yaz.¦Measure other things too: write analogRead(A0) or micros() instead of digitalWrite(9, HIGH).»
---
const byte LED = 13;  // «Uno'da 13. pin, B portunun 5. bitidir.¦On an Uno, pin 13 is bit 5 of port B.»
const byte «BIT¦LED_BIT» = _BV(5);
unsigned int «bos¦empty» = 0;  // «Ölçümün kendi süresi¦Time of the measuring itself»

// «Fonksiyon değil makro: çağırma süresi ölçüme karışmaz.¦A macro, not a function: no time for a call gets into the result.»
#define «OLC¦MEASURE»(«sonuc¦result», «is¦work») \
  do { \
    noInterrupts(); \
    unsigned int t = TCNT1; \
    «is¦work»; \
    «sonuc¦result» = TCNT1 - t - «bos¦empty»; \
    interrupts(); \
  } while (0)

void «yaz¦show»(const char *«ad¦name», unsigned int «cevrim¦cycles») {
  Serial.print(«ad¦name»);
  Serial.print(": ");
  Serial.print(«cevrim¦cycles»);
  Serial.print(" «cevrim¦cycles», ");
  Serial.print(«cevrim¦cycles» * 62.5, 1);  // «16 MHz: bir çevrim 62,5 ns¦16 MHz: one cycle is 62.5 ns»
  Serial.println(" ns");
}

void setup() {
  Serial.begin(115200);
  pinMode(LED, OUTPUT);
  pinMode(9, OUTPUT);
  TCCR1A = 0;  // «Zamanlayıcı 1 her çevrimde bir sayar.¦Timer 1 counts every cycle.»
  TCCR1B = _BV(CS10);

  unsigned int n;
  «OLC¦MEASURE»(«bos¦empty», );
  «OLC¦MEASURE»(n, digitalWrite(LED, HIGH));
  «yaz¦show»("digitalWrite(13)", n);
  «OLC¦MEASURE»(n, digitalWrite(9, HIGH));  // «9 bir PWM pini: zamanlayıcıyı da kapatır.¦9 is a PWM pin: its timer is switched off as well.»
  «yaz¦show»("digitalWrite(9) ", n);
  «OLC¦MEASURE»(n, PORTB |= «BIT¦LED_BIT»);  // «Söndürmek için: PORTB &= ~BIT¦To switch it off: PORTB &= ~LED_BIT»
  «yaz¦show»("PORTB |= bit    ", n);
  «OLC¦MEASURE»(n, PINB = «BIT¦LED_BIT»);  // «PIN'e 1 yazmak çıkışı ters çevirir.¦Writing a 1 to PIN flips the output.»
  «yaz¦show»("PINB = bit      ", n);
}

void loop() {}
