name: «CH32V_Cep_Sayaci¦CH32V_Tally_Counter»
title: «CH32V: Pille yaşayan ve sayıyı unutmayan cep sayacı¦CH32V: Tally counter that lives on a battery and never forgets»
cat: families
boards: ch32v
parts: «Düğme, LED, 330 Ω direnç¦Push button, LED, 330 Ω resistor»
wiring: «PA1 → düğme → GND, PA2 → 330 Ω → LED → GND¦PA1 → button → GND, PA2 → 330 Ω → LED → GND»
about: «Kapıdan girenleri saymak için bir düğme yeter. On saniye basılmazsa program sayıyı Flash'a adıyla yazar (FlashStore) ve STOP kipine geçer; düğme çipi uyandırır ve sayım kaldığı yerden sürer. Her basışta yazmak Flash'ı yıpratırdı. CH32V103, V203, V303, V307 ve L103 içindir; V003'te bu kitaplıklar çalışmaz.¦A single button is enough to count people at a door. After ten seconds without a press the program writes the number to Flash under a name (FlashStore) and goes into STOP mode; the button wakes the chip and counting goes on. Writing at every press would wear the Flash out. For CH32V103, V203, V303, V307 and L103; these libraries do not work on a V003.»
try: «Birkaç kez bas, “uyuyor” yazısını bekle, pili çıkar tak: sayı yerindedir. Düğmeyi iki saniye basılı tutarsan sıfırlanır. Uyuyan karta yükleme başlamazsa önce düğmeye bas.¦Press a few times, wait for “sleeping”, take the battery out and put it back: the number is still there. Hold the button for two seconds to reset it. If an upload to the sleeping board does not start, press the button first.»
---
#include <FlashStore.h>
#include <LowPower.h>

const uint32_t «DUGME¦BUTTON» = PA1, LED = PA2;
const uint32_t «BOS_SURE¦IDLE» = 10000;  // ms
FlashStore «depo¦store»;
int «sayi¦count» = 0;

void «uyandir¦wakeUp»() {}  // «Kesmenin işi yalnız çipi uyandırmaktır.¦The interrupt only has to wake the chip.»

void «goster¦show»() {
  Serial.print("«sayi¦count» ");
  Serial.println(«sayi¦count»);
}

void setup() {
  Serial.begin(115200);
  pinMode(LED, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  if (!«depo¦store».begin("«sayac¦tally»")) Serial.println("«Flash okunamadi¦could not read the Flash»");
  «sayi¦count» = «depo¦store».get("n", 0);  // «0: henüz kayıt yoksa¦0: if there is no record yet»
  LowPower.begin();
  LowPower.attachInterruptWakeup(«DUGME¦BUTTON», «uyandir¦wakeUp», FALLING);
  «goster¦show»();
}

// «Basış süresi, ms. 0: basılmadı ya da titremeydi¦Length of the press in ms. 0: no press, or just bounce»
uint32_t «basisSuresi¦pressLength»() {
  if (digitalRead(«DUGME¦BUTTON») == HIGH) return 0;
  uint32_t t = millis();
  while (digitalRead(«DUGME¦BUTTON») == LOW) digitalWrite(LED, HIGH);
  digitalWrite(LED, LOW);
  t = millis() - t;
  delay(20);
  return t < 15 ? 0 : t;
}

void loop() {
  static uint32_t «sonBasis¦lastPress» = millis();
  uint32_t «sure¦length» = «basisSuresi¦pressLength»();
  if («sure¦length») {
    «sayi¦count» = «sure¦length» >= 2000 ? 0 : «sayi¦count» + 1;
    «sonBasis¦lastPress» = millis();
    «goster¦show»();
  }
  if (millis() - «sonBasis¦lastPress» < «BOS_SURE¦IDLE») return;

  // «Değişmeyen değer yeniden yazılmaz, Flash korunur.¦A value that has not changed is not written again, which spares the Flash.»
  bool «tamam¦ok» = «depo¦store».put("n", «sayi¦count»);
  Serial.println(«tamam¦ok» ? "«kaydedildi, uyuyor¦saved, sleeping»" : "«yazilamadi¦could not write»");
  Serial.flush();
  LowPower.deepSleep();
  «sonBasis¦lastPress» = millis();  // «Uyandıran basış, düğme hâlâ basılıysa hemen sayılır.¦The press that woke the chip counts at once if the button is still down.»
}
