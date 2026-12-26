name: «Terazi¦Scale»
title: «Dijital terazi (yük hücresi ve HX711)¦Digital scale (load cell and HX711)»
cat: sensors
parts: «Yük hücresi, HX711 kartı, ağırlığını bildiğin bir cisim¦Load cell, HX711 board, an object of known weight»
wiring: «VCC → 5V (3,3 V kartta 3,3V), GND → GND, DT → pin 5, SCK → pin 6. Hücre: kırmızı → E+, siyah → E-, beyaz → A-, yeşil → A+¦VCC → 5V (3.3V on a 3.3 V board), GND → GND, DT → pin 5, SCK → pin 6. Cell: red → E+, black → E-, white → A-, green → A+»
about: «HX711 ölçümü 24 bitlik bir sayı olarak, saat darbesi başına bir bit verir. Teraziye iki nokta öğretilir: boş hâli (dara) ve bildiğin bir ağırlık.¦The HX711 hands over its measurement as a 24-bit number, one bit for every clock pulse. The scale learns two points: empty (tare) and one known weight.»
try: «Tablayı boşalt ve “dara” gönder. Sonra örneğin 500 gramlık bir paket koy ve “500” gönder.¦Empty the plate and send “tare”. Then put on a packet of, say, 500 grams and send “500”.»
---
const int DT = 5, SCK_PIN = 6;
long «ham¦raw» = 0, «dara¦tare» = 0;
float «birim¦perGram» = 0;  // «Gram başına sayı; 0: henüz ayarlanmadı¦Counts per gram; 0: not set yet»

bool «hx711Oku¦readHx711»(long &«sonuc¦result») {
  unsigned long «bas¦start» = millis();
  while (digitalRead(DT) == HIGH)  // «Ölçüm hazır olunca DT 0 olur; saniyede yaklaşık 10 kez.¦DT goes to 0 when a measurement is ready, about 10 times a second.»
    if (millis() - «bas¦start» > 500) return false;

  uint32_t v = 0;
  for (int i = 0; i < 25; i++) {  // «24 bit ve bir sonraki ölçümü seçen 25. darbe (A kanalı, 128 kat)¦24 bits, and a 25th pulse that selects the next measurement (channel A, gain 128)»
    noInterrupts();  // «Saat 60 µs'den uzun 1 kalırsa HX711 kapanır; yalnız bu kısa anda araya kesme girmesin.¦The HX711 switches off when the clock stays 1 for over 60 µs, so nothing may interrupt this short moment.»
    digitalWrite(SCK_PIN, HIGH);
    delayMicroseconds(1);
    digitalWrite(SCK_PIN, LOW);
    interrupts();
    if (i < 24) v = (v << 1) | digitalRead(DT);
  }
  if (v & 0x800000) v |= 0xFF000000;  // «24 bitlik eksi sayıyı 32 bite tamamla.¦Extend a negative number from 24 to 32 bits.»
  «sonuc¦result» = (int32_t)v;
  return true;
}

void «komutOku¦readCommand»() {
  if (!Serial.available()) return;
  char «satir¦line»[12];
  byte n = Serial.readBytesUntil('\n', «satir¦line», sizeof(«satir¦line») - 1);
  «satir¦line»[n] = 0;
  float gram = atof(«satir¦line»);
  if (!strncmp(«satir¦line», "«dara¦tare»", 4)) «dara¦tare» = «ham¦raw»;
  else if (gram > 0 && «ham¦raw» != «dara¦tare») «birim¦perGram» = («ham¦raw» - «dara¦tare») / gram;
}

void setup() {
  pinMode(DT, INPUT_PULLUP);  // «Kart bağlı değilse 1 okunur ve “hazır değil” sayılır.¦Without the board this reads 1, which means “not ready”.»
  pinMode(SCK_PIN, OUTPUT);
  Serial.begin(115200);
  Serial.setTimeout(20);
  if («hx711Oku¦readHx711»(«ham¦raw»)) «dara¦tare» = «ham¦raw»;
}

void loop() {
  if (!«hx711Oku¦readHx711»(«ham¦raw»)) {
    Serial.println("«HX711 cevap vermiyor: DT, SCK ve beslemeyi kontrol et¦HX711 does not answer: check DT, SCK and power»");
    delay(1000);
    return;
  }
  «komutOku¦readCommand»();
  if («birim¦perGram» == 0) {
    Serial.print("«Ayarsiz, ham deger¦Not calibrated, raw value»: ");
    Serial.println(«ham¦raw» - «dara¦tare»);
  } else {
    Serial.print("gram:");
    Serial.println((«ham¦raw» - «dara¦tare») / «birim¦perGram», 1);
  }
}
