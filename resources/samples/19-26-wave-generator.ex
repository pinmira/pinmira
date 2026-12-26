name: «Dalga_Ureteci¦Wave_Generator»
title: «Dalga üreteci: sinüs, üçgen, testere, kare¦Wave generator: sine, triangle, sawtooth, square»
cat: analog
boards: uno, leonardo, esp32, samd
parts: «1 kΩ direnç ve 100 nF kondansatör (yalnız Uno ve Leonardo için), istersen osiloskop¦1 kΩ resistor and 100 nF capacitor (Uno and Leonardo only), an oscilloscope if you have one»
wiring: «Uno, Leonardo: pin 9 → 1 kΩ → ÇIKIŞ, ÇIKIŞ → 100 nF → GND. ESP32: çıkış pin 25. SAMD: çıkış A0. Çıkışa hoparlör bağlama; bir yükselteç girişine ya da ölçü aletine bağla.¦Uno, Leonardo: pin 9 → 1 kΩ → OUTPUT, OUTPUT → 100 nF → GND. ESP32: the output is pin 25. SAMD: the output is A0. Do not connect a loudspeaker; use the input of an amplifier or a measuring instrument.»
about: «Bir dönem 256 basamaklık bir tabloda durur. Büyük bir sayaç her adımda frekansla orantılı ilerler; üst sekiz biti tablodaki yeri söyler. Böylece frekans saniyede bir devrin çok altına kadar ayarlanır, şekil değişse de hesap aynıdır. ESP32 ve SAMD21'de gerçek analog çıkış (DAC) vardır; Uno 62,5 kHz'lik PWM üretir, direnç ile kondansatör onu gerilime çevirir.¦One period is stored in a table of 256 steps. In every step a large counter moves on in proportion to the frequency, and its upper eight bits tell the place in the table. So the frequency can be set to a tiny fraction of a cycle per second, and the sum stays the same for every shape. An ESP32 and a SAMD21 have a true analog output (DAC); an Uno makes a PWM of 62.5 kHz, which the resistor and capacitor turn into a voltage.»
try: «Monitörden sekil ve frekans gönder: s 440, u 100, t 50, k 1000. Uno'da çıkışı A0'a bağla ve “ÇİZ” satırını aç: t 5 dalgasını grafikte gör. Kondansatörü çıkar: PWM'in kendisi kalır.¦Send a shape and a frequency from the monitor: s 440, t 100, w 50, q 1000. On an Uno connect the output to A0 and switch on the “DRAW” line: you see the wave of w 5 in the plotter. Take out the capacitor and only the PWM is left.»
---
const bool «CIZ¦DRAW» = false;  // «true: çıkış A0'dan ölçülüp grafiğe yazılır (Uno, Leonardo)¦true: the output is measured on A0 and sent to the plotter (Uno, Leonardo)»

byte «tablo¦table»[256];
volatile uint32_t «adim¦step» = 0;  // «Her örnekte sayacın ilerlemesi¦How far the counter moves with every sample»

void «doldur¦fill»(char «sekil¦shape») {
  for (int i = 0; i < 256; i++) {
    switch («sekil¦shape») {
      case '«u¦t»': «tablo¦table»[i] = i < 128 ? 2 * i : 511 - 2 * i; break;  // «üçgen¦triangle»
      case '«t¦w»': «tablo¦table»[i] = i; break;                            // «testere¦sawtooth»
      case '«k¦q»': «tablo¦table»[i] = i < 128 ? 255 : 0; break;            // «kare¦square»
      default: «tablo¦table»[i] = 127.5 + 127.5 * sin(i * TWO_PI / 256) + 0.5;  // «sinüs¦sine»
    }
  }
}

#ifdef __AVR__
// «Timer1: 8 bitlik hızlı PWM, bölme yok. 16 MHz / 256 = saniyede 62.500 tur; her tur bir örnek.¦Timer1: fast PWM with 8 bits, no division. 16 MHz / 256 = 62,500 rounds a second; each round is one sample.»
const float «ORNEK_HIZI¦SAMPLE_RATE» = F_CPU / 256.0;

void «cikisBaslat¦startOutput»() {
  pinMode(9, OUTPUT);
  TCCR1A = _BV(COM1A1) | _BV(WGM10);
  TCCR1B = _BV(WGM12) | _BV(CS10);
  TIMSK1 = _BV(TOIE1);
}

ISR(TIMER1_OVF_vect) {
  static uint32_t «sayac¦counter» = 0;
  «sayac¦counter» += «adim¦step»;
  OCR1A = «tablo¦table»[«sayac¦counter» >> 24];
}

void «cikisSur¦feedOutput»() {}  // «İşi kesme yapar.¦The interrupt does the work.»
#else
// «DAC'lı kartlarda örneği loop() yollar; sayaç geçen mikrosaniye kadar ilerler.¦On boards with a DAC loop() sends the samples; the counter moves on by the microseconds that have passed.»
const float «ORNEK_HIZI¦SAMPLE_RATE» = 1e6;

void «cikisBaslat¦startOutput»() {
#ifndef ESP32
  analogWriteResolution(8);
#endif
}

void «cikisSur¦feedOutput»() {
  static uint32_t «sayac¦counter» = 0, «son¦last» = micros();
  uint32_t «simdi¦now» = micros();
  «sayac¦counter» += («simdi¦now» - «son¦last») * «adim¦step»;
  «son¦last» = «simdi¦now»;
#ifndef ESP32
  analogWrite(A0, «tablo¦table»[«sayac¦counter» >> 24]);
#elif SOC_DAC_SUPPORTED
  dacWrite(25, «tablo¦table»[«sayac¦counter» >> 24]);
#else
  analogWrite(4, «tablo¦table»[«sayac¦counter» >> 24]);  // «DAC'ı olmayan S3 ve C3: pin 4'te yalnız PWM¦S3 and C3 have no DAC: only PWM, on pin 4»
#endif
}
#endif

void «ayarla¦setWave»(char «sekil¦shape», float hz) {
  «doldur¦fill»(«sekil¦shape»);
  uint32_t a = hz * (4294967296.0 / «ORNEK_HIZI¦SAMPLE_RATE»);
  noInterrupts();  // «Dört baytlık sayı yarım yazılmışken kesme gelmesin.¦No interrupt while only part of the four bytes is written.»
  «adim¦step» = a;
  interrupts();
  Serial.print(«sekil¦shape»);
  Serial.print(' ');
  Serial.print(hz);
  Serial.println(" Hz");
}

void setup() {
  Serial.begin(115200);
  «cikisBaslat¦startOutput»();
  «ayarla¦setWave»('s', 440);
}

void loop() {
  static char s[16];
  static byte n = 0;
  «cikisSur¦feedOutput»();
  if (Serial.available()) {
    char c = Serial.read();
    if (c != '\n' && n < sizeof(s) - 1) {
      s[n++] = c;
    } else {
      s[n] = 0;
      n = 0;
      float hz = atof(s + 1);
      if (strchr("«sutk¦stwq»", s[0]) && s[0] && hz > 0 && hz <= 5000) «ayarla¦setWave»(s[0], hz);
      else Serial.println("«ornek: s 440 (s sinus, u ucgen, t testere, k kare)¦example: s 440 (s sine, t triangle, w sawtooth, q square)»");
    }
  }
#ifdef __AVR__
  static unsigned long «son¦last» = 0;
  if («CIZ¦DRAW» && millis() - «son¦last» >= 5) {
    «son¦last» = millis();
    Serial.println(analogRead(A0));
  }
#endif
}
