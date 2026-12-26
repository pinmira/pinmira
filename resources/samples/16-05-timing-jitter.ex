name: «Sure_ve_Sapma¦Time_and_Jitter»
title: «Bir iş ne kadar sürüyor, ne kadar oynuyor?¦How long does a job take, and how much does it vary?»
cat: pico
boards: pico
about: «Çipin çevrim sayacı süreyi nanosaniyelerle ölçer. Ortalama tek başına yanıltır: motor, ses ve haberleşme işlerinde önemli olan en uzun süre ile en kısa sürenin farkıdır (sapma). Farkı çoğu zaman araya giren kesmeler açar.¦The cycle counter of the chip measures time in nanoseconds. The mean alone is misleading: for motors, sound and communication, what matters is the gap between the longest and the shortest time, the jitter. Interrupts that cut in are the usual cause.»
try: «Monitörden k gönder: ölçüm kesmeler kapalıyken yapılır ve sapma küçülür. Sonra listeye kendi işlevini ekle.¦Send k from the monitor: it then measures with interrupts off and the jitter shrinks. Then add a function of your own to the list.»
---
const int «TEKRAR¦ROUNDS» = 1000;
volatile float «sonuc¦result»;  // «volatile: derleyici hesabı gereksiz görüp silmesin.¦volatile keeps the compiler from dropping the calculation as useless.»

void «bos¦nothing»() {}
void «pinYaz¦writePin»() {
  digitalWrite(LED_BUILTIN, HIGH);
}
void «analogOku¦readAnalog»() {
  «sonuc¦result» = analogRead(A0);
}
void «karekok¦squareRoot»() {
  «sonuc¦result» = sqrtf(«sonuc¦result» + 2);
}
void «onMikro¦tenMicros»() {
  delayMicroseconds(10);
}

struct «Is¦Job» {
  const char *«ad¦name»;
  void (*«yap¦run»)();
};
const «Is¦Job» «ISLER¦JOBS»[] = {{"digitalWrite", «pinYaz¦writePin»}, {"analogRead", «analogOku¦readAnalog»}, {"sqrtf", «karekok¦squareRoot»}, {"delayMicroseconds(10)", «onMikro¦tenMicros»}};

void «olc¦measure»(void (*«yap¦run»)(), bool «kesmesiz¦quiet», uint32_t &«enAz¦shortest», uint32_t &«enCok¦longest», uint64_t &«toplam¦sum») {
  «enAz¦shortest» = UINT32_MAX;
  «enCok¦longest» = 0;
  «toplam¦sum» = 0;
  for (int i = 0; i < «TEKRAR¦ROUNDS»; i++) {
    if («kesmesiz¦quiet») noInterrupts();  // «Her tur için ayrı: uzun süre kapalı kalırsa USB kopar.¦Once per round: USB would drop out if they stayed off for long.»
    uint32_t «bas¦start» = rp2040.getCycleCount();
    «yap¦run»();
    uint32_t «sure¦cycles» = rp2040.getCycleCount() - «bas¦start»;
    if («kesmesiz¦quiet») interrupts();
    «enAz¦shortest» = min(«enAz¦shortest», «sure¦cycles»);
    «enCok¦longest» = max(«enCok¦longest», «sure¦cycles»);
    «toplam¦sum» += «sure¦cycles»;
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  static bool «kesmesiz¦quiet» = false;
  while (Serial.available())
    if (Serial.read() == 'k') «kesmesiz¦quiet» = !«kesmesiz¦quiet»;

  const float ns = 1e9f / rp2040.f_cpu();
  uint32_t «enAz¦shortest», «enCok¦longest», «bosluk¦overhead»;
  uint64_t «toplam¦sum»;
  «olc¦measure»(«bos¦nothing», true, «bosluk¦overhead», «enCok¦longest», «toplam¦sum»);  // «Ölçmenin kendisi de zaman alır; her sonuçtan düşülür.¦Measuring takes time as well; it is taken off every result.»

  Serial.println(«kesmesiz¦quiet» ? "«ns, kesmeler kapali¦ns, interrupts off»" : "«ns, kesmeler acik¦ns, interrupts on»");
  Serial.printf("%-22s %9s %9s %9s %9s\n", "", "«en az¦shortest»", "«ortalama¦mean»", "«en cok¦longest»", "«sapma¦jitter»");
  for (const «Is¦Job» &«is¦job» : «ISLER¦JOBS») {
    «olc¦measure»(«is¦job».«yap¦run», «kesmesiz¦quiet», «enAz¦shortest», «enCok¦longest», «toplam¦sum»);
    Serial.printf("%-22s %9.0f %9.0f %9.0f %9.0f\n", «is¦job».«ad¦name», («enAz¦shortest» - «bosluk¦overhead») * ns, («toplam¦sum» / «TEKRAR¦ROUNDS» - «bosluk¦overhead») * ns,
                  («enCok¦longest» - «bosluk¦overhead») * ns, («enCok¦longest» - «enAz¦shortest») * ns);
  }
  Serial.println();
  delay(3000);
}
