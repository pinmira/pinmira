name: «Ses_Seviyesi¦Sound_Level»
title: «Ses seviyesi¦Sound level»
cat: sensors
parts: «Yükselteçli mikrofon modülü (MAX4466 ya da MAX9814)¦Microphone module with amplifier (MAX4466 or MAX9814)»
wiring: «VCC → 5V (3,3 V kartta 3,3V), GND → GND, OUT → A0¦VCC → 5V (3.3V on a 3.3 V board), GND → GND, OUT → A0»
about: «Ses, mikrofonun çıkışını bir orta değerin çevresinde sallar; tek bir okuma bu yüzden bir şey anlatmaz. Program 50 ms boyunca en büyük ve en küçük değeri arar: aralarındaki fark sesin gücüdür.¦Sound makes the output of the microphone swing around a middle value, so one single reading tells nothing. The program looks for the largest and smallest value during 50 ms: the difference is the loudness.»
try: «Grafiği aç; konuş, ıslık çal, el çırp. Tepe çizgisinin yavaşça inmesi kısa sesleri de görünür kılar.¦Open the plotter; talk, whistle, clap. The peak falls slowly, so short sounds stay visible.»
---
const unsigned long «PENCERE¦WINDOW» = 50;  // «ms. En kalın sesin (20 Hz) bir dalgası bu kadar sürer.¦ms. One wave of the lowest tone (20 Hz) takes this long.»
int «tepe¦peak» = 0;
int «sessiz¦still» = 0;

int «sesGucu¦loudness»() {
  int «enAz¦low» = 32767, «enCok¦high» = 0;
  unsigned long «bas¦start» = millis();
  while (millis() - «bas¦start» < «PENCERE¦WINDOW») {
    int x = analogRead(A0);
    if (x < «enAz¦low») «enAz¦low» = x;
    if (x > «enCok¦high») «enCok¦high» = x;
  }
  return «enCok¦high» - «enAz¦low»;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  int «ses¦sound» = «sesGucu¦loudness»();

  // «Sessiz odada bile gerçek bir mikrofon biraz titrer. İki saniye hiç oynamıyorsa bağlı değildir.¦Even in a quiet room a real microphone trembles a little. If nothing moves for two seconds, none is connected.»
  «sessiz¦still» = «ses¦sound» == 0 ? «sessiz¦still» + 1 : 0;
  if («sessiz¦still» >= 40) {
    «sessiz¦still» = 0;
    Serial.println("«Deger hic degismiyor: mikrofon bagli mi?¦The value never changes: is the microphone connected?»");
    return;
  }

  «tepe¦peak» = max(«ses¦sound», «tepe¦peak» - «tepe¦peak» / 16 - 1);
  Serial.print("«ses¦sound»:");
  Serial.print(«ses¦sound»);
  Serial.print(" «tepe¦peak»:");
  Serial.println(«tepe¦peak»);
}
