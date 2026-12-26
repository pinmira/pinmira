name: «Darbe_Protokolu¦Pulse_Protocol»
title: «Tek kabloda kendi protokolün¦Your own protocol on a single wire»
cat: bus
parts: «Bir kablo¦One wire»
wiring: «Pin 4 → pin 2¦Pin 4 → pin 2»
about: «Kısa darbe 0, uzun darbe 1, çok uzun darbe “başlıyorum” demektir; DHT algılayıcıları ve kumandalar da böyle konuşur. Gönderen bekleyerek sayar, alan ise kesmede darbelerin süresini ölçer. Her bayt bir de tersiyle gönderilir, böylece bozulma fark edilir.¦A short pulse is 0, a long one is 1 and a very long one means “I am starting”; DHT sensors and remote controls talk like this. The sender counts by waiting, the receiver measures the pulses in an interrupt. Every byte is sent a second time inverted, so damage is noticed.»
try: «Program çalışırken kabloyu çıkar. Simülatörde kablo yoktur: GONDER değerini de 2 yap, pin kendi yazdığını okur.¦Pull the wire out while it runs. The simulator has no wire: set SEND to 2 as well and the pin reads what it writes.»
---
#ifndef IRAM_ATTR
#define IRAM_ATTR  // «Yalnız ESP kartlarında gerekir: kesme işlevi RAM'de durur.¦Only needed on ESP boards: keeps the interrupt function in RAM.»
#endif

const int «GONDER¦SEND» = 4, «AL¦RECEIVE» = 2;
// «Hat boşken 1'dir; darbeler 0 seviyesindedir. Süreler µs.¦The idle line is 1; pulses are at level 0. Times in µs.»
const unsigned int «SIFIR¦ZERO» = 300, «BIR¦ONE» = 900, «BASLA¦START» = 2400, «ARA¦GAP» = 300;

volatile unsigned int «gelen¦incoming» = 0, «tamam¦complete» = 0;
volatile byte «bitSayisi¦bitCount» = 255;  // «255: başlangıç bekleniyor¦255: waiting for a start»
volatile bool «yeni¦fresh» = false;

void IRAM_ATTR «kenar¦edge»() {
  static unsigned long «dustu¦fell» = 0;
  unsigned long t = micros();
  if (digitalRead(«AL¦RECEIVE») == LOW) {
    «dustu¦fell» = t;
    return;
  }
  unsigned long «sure¦width» = t - «dustu¦fell»;
  if («sure¦width» > («BIR¦ONE» + «BASLA¦START») / 2) {
    «bitSayisi¦bitCount» = 0;
  } else if («bitSayisi¦bitCount» < 16) {
    // «Sınır tam ortadadır; süre dörtte bir oranında şaşsa bile bit doğru okunur.¦The limit is in the middle, so a bit is still read right when the time is off by a quarter.»
    «gelen¦incoming» = «gelen¦incoming» << 1 | («sure¦width» > («SIFIR¦ZERO» + «BIR¦ONE») / 2);
    «bitSayisi¦bitCount» = «bitSayisi¦bitCount» + 1;
    if («bitSayisi¦bitCount» == 16) {
      «tamam¦complete» = «gelen¦incoming»;
      «yeni¦fresh» = true;
      «bitSayisi¦bitCount» = 255;
    }
  }
}

void «darbe¦pulse»(unsigned int «sure¦width») {
  digitalWrite(«GONDER¦SEND», LOW);
  delayMicroseconds(«sure¦width»);
  digitalWrite(«GONDER¦SEND», HIGH);
  delayMicroseconds(«ARA¦GAP»);
}

void «gonder¦send»(byte «veri¦data») {
  unsigned int «sozcuk¦word16» = «veri¦data» << 8 | (byte)~«veri¦data»;
  «darbe¦pulse»(«BASLA¦START»);
  for (int i = 15; i >= 0; i--) «darbe¦pulse»(«sozcuk¦word16» >> i & 1 ? «BIR¦ONE» : «SIFIR¦ZERO»);
}

bool «al¦receive»(byte &«veri¦data») {
  if (!«yeni¦fresh») return false;
  noInterrupts();
  unsigned int s = «tamam¦complete»;
  «yeni¦fresh» = false;
  interrupts();
  «veri¦data» = s >> 8;
  return (byte)~s == «veri¦data»;
}

void setup() {
  Serial.begin(115200);
  pinMode(«AL¦RECEIVE», INPUT_PULLUP);
  digitalWrite(«GONDER¦SEND», HIGH);
  pinMode(«GONDER¦SEND», OUTPUT);
  attachInterrupt(digitalPinToInterrupt(«AL¦RECEIVE»), «kenar¦edge», CHANGE);
}

void loop() {
  static byte «sayi¦number» = 0;
  byte «okunan¦result»;
  «gonder¦send»(++«sayi¦number»);
  if («al¦receive»(«okunan¦result»)) {
    Serial.print("«gitti¦sent» ");
    Serial.print(«sayi¦number»);
    Serial.print(", «geldi¦received» ");
    Serial.println(«okunan¦result»);
  } else {
    Serial.println("«sinyal yok ya da bozuk: pin 4 ile 2 arasinda kablo var mi?¦no signal or damaged: is there a wire from pin 4 to pin 2?»");
  }
  delay(500);
}
