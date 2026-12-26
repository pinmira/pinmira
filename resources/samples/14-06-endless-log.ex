name: «Dolmayan_Kayit¦Endless_Log»
title: «Belleği hiç dolmayan kayıt¦A log whose memory never fills up»
cat: projects
parts: «Potansiyometre ya da analog bir algılayıcı¦Potentiometer or any analog sensor»
wiring: «Algılayıcının çıkışı → A0; potansiyometrenin uçları 5V (3,3 V kartta 3,3V) ve GND¦Output of the sensor → A0; ends of the potentiometer to 5V (3.3V on a 3.3 V board) and GND»
about: «Kart bilgisayar olmadan ölçer, sen istediğinde bütün geçmişi verir. Yer dolunca eskiler silinmez: komşu değerler ikişer ikişer birleşir ve aralık iki katına çıkar. 64 yer bir dakikaya da bir yıla da yeter; yalnız ayrıntı azalır.¦The board measures without a computer and hands over the whole history when you ask. When the memory is full, nothing old is deleted: neighbours are merged in pairs and the interval doubles. 64 places are enough for a minute or for a year; only the detail gets coarser.»
try: «Düğmeyi arada bir çevir, bir dakika sonra d gönder. Biraz bekleyip yeniden gönder: aynı eğri, daha seyrek noktalarla.¦Turn the knob now and then and send d after a minute. Wait and send it again: the same curve with fewer points.»
---
const int N = 64;  // «Çift sayı olmalı¦Must be even»
int «kayit¦record»[N];
byte «adet¦count» = 0;
unsigned long «aralik¦interval» = 100;  // «Bir yerin kapsadığı süre, ms. Gerçek kullanımda 60000 ile başla.¦Time covered by one place, in ms. Start with 60000 in real use.»

void «sikistir¦squeeze»() {
  for (int i = 0; i < N / 2; i++) «kayit¦record»[i] = («kayit¦record»[2 * i] + «kayit¦record»[2 * i + 1] + 1) / 2;
  «adet¦count» = N / 2;
  «aralik¦interval» *= 2;
  Serial.print("«yer doldu, yeni aralik (ms)¦memory full, new interval (ms)»: ");
  Serial.println(«aralik¦interval»);
}

void «dok¦dump»() {
  Serial.println("«saniye,deger¦second,value»");
  for (int i = 0; i < «adet¦count»; i++) {
    Serial.print(i * «aralik¦interval» / 1000.0, 1);
    Serial.print(',');
    Serial.println(«kayit¦record»[i]);
  }
}

void setup() {
  Serial.begin(115200);
  Serial.println("«Kayit basladi. Dokum icin d gonder¦Recording. Send d for the data»");
}

void loop() {
  static unsigned long «toplam¦sum» = 0, «sonOlcum¦lastReading» = 0, «baslangic¦started» = 0;
  static unsigned int n = 0;

  // «Aralık uzasa da sık ölçülür: her yer, kapsadığı sürenin ortalamasını tutar.¦Even with a long interval it measures often: each place holds the mean of the time it covers.»
  if (millis() - «sonOlcum¦lastReading» >= 10 && n < 60000) {
    «sonOlcum¦lastReading» = millis();
    «toplam¦sum» += analogRead(A0);
    n++;
  }
  if (millis() - «baslangic¦started» >= «aralik¦interval» && n) {
    «baslangic¦started» += «aralik¦interval»;
    «kayit¦record»[«adet¦count»++] = («toplam¦sum» + n / 2) / n;
    «toplam¦sum» = 0;
    n = 0;
    if («adet¦count» == N) «sikistir¦squeeze»();
  }
  if (Serial.read() == 'd') «dok¦dump»();
}
