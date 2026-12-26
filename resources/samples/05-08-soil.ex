name: «Toprak_Nemi¦Soil_Moisture»
title: «Toprak nemi ve kuruma uyarısı¦Soil moisture with a dry warning»
cat: sensors
parts: «Kapasitif toprak nemi algılayıcısı¦Capacitive soil moisture sensor»
wiring: «VCC → 5V, AOUT → A0, GND → GND. Toprağa yalnız üstündeki çizgiye kadar batır; elektroniği ıslanmasın.¦VCC → 5V, AOUT → A0, GND → GND. Push it into the soil only up to the line, so its electronics stay dry.»
about: «Ham değeri, havada ve suda ölçtüğün iki noktaya göre yüzdeye çevirir. Toprak bir süre kuru kalmadan uyarmaz; tek bir yanlış ölçüm lambayı yakamaz.¦Turns the raw value into percent, using two points you measured in air and in water. It warns only after the soil has been dry for a while, so one wrong reading cannot turn the light on.»
try: «Ham değeri önce havada, sonra bir bardak suda oku ve KURU ile ISLAK değerlerini kendininkilerle değiştir.¦Read the raw value in air, then in a glass of water, and put your own numbers into DRY and WET.»
---
const int «KURU¦DRY» = 520, «ISLAK¦WET» = 260;  // «Bu algılayıcıda ıslaklık arttıkça değer düşer.¦With this sensor the value falls as it gets wetter.»
const int «SINIR¦LIMIT» = 30;                   // «Yüzde¦Percent»
const unsigned long «SURE¦DURATION» = 3000;     // «Denemek için 3 saniye; saksıda 3600000 (1 saat) yaz.¦3 seconds for a test; use 3600000 (1 hour) for a real pot.»

unsigned long «sonIslak¦lastWet» = 0;

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  int «ham¦raw» = analogRead(A0);
  // «map() ters yönde de çalışır: 520 → 0, 260 → 100. constrain() sınırın dışına taşanı keser.¦map() also works backwards: 520 → 0, 260 → 100. constrain() cuts off what goes beyond.»
  int «nem¦moisture» = constrain(map(«ham¦raw», «KURU¦DRY», «ISLAK¦WET», 0, 100), 0, 100);

  if («nem¦moisture» >= «SINIR¦LIMIT») «sonIslak¦lastWet» = millis();
  bool «uyari¦warning» = millis() - «sonIslak¦lastWet» >= «SURE¦DURATION»;
  digitalWrite(LED_BUILTIN, «uyari¦warning» ? HIGH : LOW);

  Serial.print("«ham¦raw»:");
  Serial.print(«ham¦raw»);
  Serial.print(" «nem¦moisture»:");
  Serial.print(«nem¦moisture»);
  Serial.println(«uyari¦warning» ? " «SUSADIM¦WATER ME»" : "");
  delay(500);
}
