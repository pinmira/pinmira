name: «Parcasiz_Dokunma¦Touch_Without_Parts»
title: «Bir parça folyo ile dokunmatik düğme (Uno, parçasız)¦A touch button from a piece of foil (Uno, no parts)»
cat: digital
boards: avr
parts: «Alüminyum folyo (5 x 5 cm), yapışkan bant, 20 cm kablo¦Aluminium foil (5 x 5 cm), sticky tape, 20 cm of wire»
wiring: «Pin 2 → kablo → folyo. Folyonun üstünü bantla kapla: çıplak metale dokunmak statik elektrikle pine zarar verebilir.¦Pin 2 → wire → foil. Cover the foil with tape: touching bare metal can harm the pin with static electricity.»
about: «Folyo ile parmağın küçük bir kondansatör olur. Pin önce boşaltılır, sonra içindeki çekme direnci onu doldurur; parmak yaklaşınca dolması birkaç mikrosaniye uzar. Döngü kurmak bile bu iş için yavaştır: program pini arka arkaya 32 kez okur ve ilk HIGH'ın yerine bakar. Boştaki değeri kendisi öğrenir ve yavaş değişimi izler.¦The foil and your finger form a small capacitor. The pin is emptied first, then its internal pull-up fills it; with a finger near, that takes a few microseconds longer. Even a loop would be too slow for this, so the program reads the pin 32 times in a row and looks for the first HIGH. It learns the idle value by itself and follows slow changes.»
try: «Grafiği aç, folyoya bir kitabın ya da ince bir tahtanın altından dokun. Kart bilgisayardan değil pilden beslenirken fark küçülür: neden?¦Open the plotter and touch the foil through a book or a thin board. The difference gets smaller when the board runs on a battery instead of the computer: why?»
---
const int «PED¦PAD» = 2;

// «Pinin dolma süresi, okuma sayısı olarak: 0 ... 32¦How long the pin takes to fill, counted in readings: 0 ... 32»
byte «dolma¦fillTime»() {
  const uint8_t «maske¦mask» = digitalPinToBitMask(«PED¦PAD»), «kapi¦port_» = digitalPinToPort(«PED¦PAD»);
  volatile uint8_t *«yon¦direction» = portModeRegister(«kapi¦port_»), *«cikis¦output» = portOutputRegister(«kapi¦port_»), *«giris¦input» = portInputRegister(«kapi¦port_»);
  uint8_t s[32];

  noInterrupts();
  *«cikis¦output» &= ~«maske¦mask»;
  *«yon¦direction» |= «maske¦mask»;  // «LOW çıkış: boşalt¦Output LOW: empty it»
  delayMicroseconds(5);
  *«yon¦direction» &= ~«maske¦mask»;
  *«cikis¦output» |= «maske¦mask»;  // «Giriş ve çekme direnci: dolmaya başla¦Input with pull-up: start to fill»
#define «SEKIZ¦EIGHT»(i) s[i] = *«giris¦input»; s[i + 1] = *«giris¦input»; s[i + 2] = *«giris¦input»; s[i + 3] = *«giris¦input»; s[i + 4] = *«giris¦input»; s[i + 5] = *«giris¦input»; s[i + 6] = *«giris¦input»; s[i + 7] = *«giris¦input»;
  «SEKIZ¦EIGHT»(0) «SEKIZ¦EIGHT»(8) «SEKIZ¦EIGHT»(16) «SEKIZ¦EIGHT»(24)
  interrupts();

  byte n = 0;
  while (n < 32 && !(s[n] & «maske¦mask»)) n++;
  return n;
}

int «olc¦measure»() {  // «200 ölçümün toplamı: tek ölçümün kaba basamakları incelir.¦Sum of 200 measurements: the coarse steps of a single one get finer.»
  int t = 0;
  for (byte i = 0; i < 200; i++) t += «dolma¦fillTime»();
  return t;
}

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  static float «bosta¦idle» = -1;
  static bool «dokunuldu¦touched» = false;
  static unsigned long «an¦since» = 0;
  int v = «olc¦measure»();
  if («bosta¦idle» < 0) «bosta¦idle» = v;  // «Açılışta dokunma.¦Do not touch it at the start.»

  float «fark¦rise» = v - «bosta¦idle»;
  bool «simdi¦now» = «fark¦rise» > («dokunuldu¦touched» ? 150 : 300);  // «İki eşik titremeyi önler. Kendi folyon için grafikten seç.¦Two limits stop it from flickering. Choose them for your foil from the plotter.»
  if («simdi¦now» != «dokunuldu¦touched») {
    «dokunuldu¦touched» = «simdi¦now»;
    «an¦since» = millis();
    digitalWrite(LED_BUILTIN, «simdi¦now» ? HIGH : LOW);
  }
  if (!«dokunuldu¦touched») «bosta¦idle» += «fark¦rise» * 0.02;                  // «Nem ve sıcaklık yavaş değiştirir; onu izle.¦Humidity and temperature change it slowly; follow them.»
  else if (millis() - «an¦since» > 20000) «bosta¦idle» = v;                    // «20 saniyelik bir dokunma, folyonun yerinin değiştiğini gösterir.¦A touch of 20 seconds means that the foil was moved.»

  Serial.print("«bosta¦idle»:");
  Serial.print(«bosta¦idle», 0);
  Serial.print(" «simdi¦now»:");
  Serial.println(v);
  delay(20);
}
