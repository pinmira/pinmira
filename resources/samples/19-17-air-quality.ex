name: «Hava_Kalitesi¦Air_Quality»
title: «Odanın havası ne zaman bozuldu? (MQ-135)¦When did the air in the room go bad? (MQ-135)»
cat: sensors
parts: «MQ-135 modülü (4 uçlu), 5 V kaynak; 3,3 V'luk kartta 10 kΩ ve 20 kΩ direnç¦MQ-135 module (4 pins), 5 V supply; 10 kΩ and 20 kΩ resistor for a 3.3 V board»
wiring: «VCC → 5V, GND → GND, AO → A0. Isıtıcı 150 mA kadar çeker: Uno'nun 5V pini USB'den yeter, birkaç algılayıcıda ayrı kaynak kullan. 3,3 V'luk kartta AO → 10 kΩ → A0 ve A0 → 20 kΩ → GND.¦VCC → 5V, GND → GND, AO → A0. The heater takes up to 150 mA: fine from the 5V pin of an Uno on USB, but use a supply of its own for several sensors. On a 3.3 V board AO → 10 kΩ → A0 and A0 → 20 kΩ → GND.»
about: «Bu algılayıcı amonyak, alkol, duman ve benzerlerinin hepsine birden tepki verir, hangisi olduğunu söyleyemez; internette bulunan “ppm” formülleri bu yüzden güvenilir değildir. Program onun yerine odanın en temiz hâlini kendisi öğrenir ve “şimdi kaç kat kötü” der. Havalandırma için bu yeter; gaz ya da duman alarmı olarak kullanma.¦This sensor reacts to ammonia, alcohol, smoke and more, all at once, and cannot tell which it is; that is why the “ppm” formulas you find on the internet cannot be trusted. Instead the program learns the cleanest state of the room by itself and says “how many times worse is it now”. That is enough to know when to open a window; do not use it as a gas or smoke alarm.»
try: «Kolonyalı bir pamuğu yaklaştır ve kaç dakikada temize döndüğünü ölç. Yeni bir algılayıcıyı önce bir gün fişte bırak: üretici 24 saatten uzun ön ısıtma ister.¦Hold a piece of cotton with some perfume near it and time how long it takes to return to clean. Leave a new sensor plugged in for a day first: the maker asks for more than 24 hours of preheating.»
---
const unsigned long «ISINMA¦WARM_UP» = 180000;  // «ms: her açılışta 3 dakika¦ms: 3 minutes after every start»
const float «KOTU¦BAD» = 2.0, «IYI¦GOOD» = 1.5;    // «Temiz havaya göre kat; aradaki fark LED'in titremesini önler.¦Times clean air; the gap keeps the LED from flickering.»

// «Algılayıcının direnci, modüldeki dirence oranla. Kirli havada küçülür. Besleme ve gerilim bölücü sonucu değiştirmez, çünkü hep oranlara bakılır.¦Resistance of the sensor relative to the resistor on the module. It falls in bad air. The supply and a voltage divider do not matter much, because only ratios are used.»
float «direnc¦resistance»() {
  long «toplam¦sum» = 0;
  for (byte i = 0; i < 50; i++) {
    «toplam¦sum» += analogRead(A0);
    delay(2);
  }
  float «okuma¦reading» = «toplam¦sum» / 50.0;
  return «okuma¦reading» < 5 || «okuma¦reading» > 1018 ? 0 : 1023 / «okuma¦reading» - 1;
}

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  static float «temiz¦clean» = 0, «suzulmus¦smooth» = 0;
  static bool «kotu¦bad» = false;
  delay(900);
  float r = «direnc¦resistance»();
  if (r <= 0) {
    Serial.println("«okuma sinirda: algilayici bagli mi?¦reading at the limit: is the sensor connected?»");
    return;
  }
  «suzulmus¦smooth» = «suzulmus¦smooth» == 0 ? r : «suzulmus¦smooth» + (r - «suzulmus¦smooth») * 0.2;

  static bool «isindi¦warm» = false;
  if (millis() >= «ISINMA¦WARM_UP») «isindi¦warm» = true;  // «millis() 49 günde başa döner; temiz hava değeri o gün silinmesin.¦millis() starts over after 49 days; the value for clean air must not get lost on that day.»
  if (!«isindi¦warm») {  // «Soğuk algılayıcı kirli hava görmüş gibi davranır.¦A cold sensor behaves as if the air were bad.»
    Serial.print("«isiniyor, kalan s¦warming up, s left»: ");
    Serial.println((«ISINMA¦WARM_UP» - millis()) / 1000);
    «temiz¦clean» = «suzulmus¦smooth»;
    return;
  }

  // «Taban çizgisi: daha temiz havayı hemen benimser, kirliye çok yavaş alışır (yaklaşık bir günde). Algılayıcının yaşlanması ve mevsim böylece silinir.¦The baseline takes on cleaner air at once and gets used to bad air very slowly (in about a day). This removes ageing and the seasons.»
  if («suzulmus¦smooth» > «temiz¦clean») «temiz¦clean» += («suzulmus¦smooth» - «temiz¦clean») * 0.05;
  else «temiz¦clean» -= «temiz¦clean» / 86400;

  float «kat¦times» = «temiz¦clean» / «suzulmus¦smooth»;
  «kotu¦bad» = «kat¦times» > («kotu¦bad» ? «IYI¦GOOD» : «KOTU¦BAD»);
  digitalWrite(LED_BUILTIN, «kotu¦bad» ? HIGH : LOW);
  Serial.print("«kat¦times»:");
  Serial.print(«kat¦times», 2);
  Serial.println(«kotu¦bad» ? "  «PENCEREYI AC¦OPEN A WINDOW»" : "");
}
