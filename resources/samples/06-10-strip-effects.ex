name: «Serit_Efektleri¦Strip_Effects»
title: «Düğmeyle değişen şerit efektleri¦Strip effects, changed by a button»
cat: display
boards: avr
lib: Adafruit NeoPixel
parts: «16 LED'li WS2812B şerit, 330 Ω direnç, 1000 µF kondansatör, 5 V besleme, düğme¦WS2812B strip with 16 LEDs, 330 Ω resistor, 1000 µF capacitor, 5 V supply, button»
wiring: «Pin 6 → 330 Ω → DIN. Şeridin 5V ucu → ayrı 5 V besleme, kondansatör bu beslemenin + ile - ucu arasında. Şeridin, beslemenin ve kartın GND'leri birleşik. Pin 2 → düğme → GND¦Pin 6 → 330 Ω → DIN. 5V of the strip → separate 5 V supply, with the capacitor between its + and -. Connect the GND of strip, supply and board. Pin 2 → button → GND»
about: «Her efekt, “t. karede i. LED ne renk?” sorusuna cevap veren küçük bir fonksiyondur ve kendisi hiç beklemez. Bu yüzden düğme her an çalışır ve yeni bir efekt eklemek tek satırdır.¦Every effect is a small function that answers one question: which colour has LED i in frame t? It never waits. So the button always works, and a new effect is one more line.»
try: «Kendi efektini yaz: fonksiyonu ekle ve adını EFEKT listesine koy.¦Write an effect of your own: add the function and put its name into the EFFECT list.»
---
#include <Adafruit_NeoPixel.h>

const int N = 16, «DUGME¦BUTTON» = 2;
Adafruit_NeoPixel «serit¦strip»(N, 6, NEO_GRB + NEO_KHZ800);

// «Dönen ışık: başı parlak, kuyruğu her LED'de yarıya iner.¦A light that runs round: bright head, and a tail that halves with every LED.»
uint32_t «kuyruklu¦comet»(int i, unsigned int t) {
  int «uzak¦distance» = (t / 3 % N - i + N) % N;
  return «uzak¦distance» < 6 ? «serit¦strip».Color(200 >> «uzak¦distance», 0, 60 >> «uzak¦distance») : 0;
}

// «Hepsi birlikte aydınlanır ve kararır.¦All of them get brighter and darker together.»
uint32_t «nefes¦breathe»(int, unsigned int t) {
  int v = t * 2 % 256;
  return «serit¦strip».Color(0, 0, v < 128 ? v : 255 - v);
}

// «Üç LED'de bir yanar ve bir adım kayar.¦Every third LED is on, and the pattern moves by one.»
uint32_t «yuruyen¦chase»(int i, unsigned int t) {
  return (i + t / 6) % 3 == 0 ? «serit¦strip».Color(80, 50, 0) : 0;
}

typedef uint32_t (*«Efekt¦Effect»)(int, unsigned int);
const «Efekt¦Effect» «EFEKT¦EFFECT»[] = {«kuyruklu¦comet», «nefes¦breathe», «yuruyen¦chase»};
const int «EFEKT_SAYISI¦EFFECTS» = sizeof(«EFEKT¦EFFECT») / sizeof(«EFEKT¦EFFECT»[0]);

int «secili¦selected» = 0;
unsigned int «kare¦frame» = 0;
unsigned long «sonKare¦lastFrame» = 0;
bool «basiliydi¦wasPressed» = false;

void setup() {
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
  «serit¦strip».begin();
}

void loop() {
  if (millis() - «sonKare¦lastFrame» < 20) return;  // «Saniyede 50 kare. Burada başka işler yapabilirsin.¦50 frames a second. There is time for other work here.»
  «sonKare¦lastFrame» = millis();

  // «Düğmeye de 20 ms'de bir bakılır; sıçrama bu arada biter.¦The button is also read every 20 ms; its bounce is over by then.»
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«basiliydi¦wasPressed») {
    «secili¦selected» = («secili¦selected» + 1) % «EFEKT_SAYISI¦EFFECTS»;
    «kare¦frame» = 0;
    Serial.print("«efekt¦effect» ");
    Serial.println(«secili¦selected» + 1);
  }
  «basiliydi¦wasPressed» = «basili¦pressed»;

  for (int i = 0; i < N; i++) «serit¦strip».setPixelColor(i, «EFEKT¦EFFECT»[«secili¦selected»](i, «kare¦frame»));
  «serit¦strip».show();
  «kare¦frame»++;
}
