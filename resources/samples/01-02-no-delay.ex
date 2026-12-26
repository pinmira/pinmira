name: «Beklemeden_Yanip_Sonme¦Blink_Without_Delay»
title: «Beklemeden yanıp sönme¦Blink without waiting»
cat: basics
about: «delay() sırasında kart başka iş yapamaz. Burada saate bakılır; LED yanıp sönerken loop() çalışmaya devam eder.¦During delay() the board can do nothing else. Here the program looks at the clock instead, so loop() keeps running while the LED blinks.»
try: «Seri monitördeki tur sayısına bak, sonra loop() sonuna delay(100) ekle ve yeniden bak.¦Look at the number of rounds in the serial monitor, then add delay(100) at the end of loop() and look again.»
---
const unsigned long «ARALIK¦INTERVAL» = 500;
unsigned long «son¦last» = 0;
unsigned long «tur¦rounds» = 0;
bool «acik¦on» = false;

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  «tur¦rounds»++;
  // «Çıkarma ile karşılaştırmak, millis() başa döndüğünde de doğru çalışır.¦Comparing with a subtraction also works when millis() starts again at zero.»
  if (millis() - «son¦last» >= «ARALIK¦INTERVAL») {
    «son¦last» += «ARALIK¦INTERVAL»;
    «acik¦on» = !«acik¦on»;
    digitalWrite(LED_BUILTIN, «acik¦on» ? HIGH : LOW);
    Serial.print("«tur¦rounds»: ");
    Serial.println(«tur¦rounds»);
    «tur¦rounds» = 0;
  }
}
