name: «Every_Merdiven_Lambasi¦Every_Stair_Light»
title: «Nano Every: İki anahtarlı merdiven lambası, programsız (CCL)¦Nano Every: Stair light with two switches and no program (CCL)»
cat: families
boards: megaavr
parts: «2 adet aç kapa anahtarı, LED, 220 Ω direnç¦2 on-off switches, LED, 220 Ω resistor»
wiring: «Nano Every: A3 → anahtar → GND, A2 → anahtar → GND, A0 → 220 Ω → LED → GND. Uno WiFi Rev2: anahtarlar A0 ve A1'de, LED A3'te.¦Nano Every: A3 → switch → GND, A2 → switch → GND, A0 → 220 Ω → LED → GND. Uno WiFi Rev2: switches on A0 and A1, LED on A3.»
about: «Merdivenin altındaki ve üstündeki anahtarın her biri lambayı tersine çevirir; bu, özel veya (XOR) işlemidir. ATmega4809'un içindeki mantık birimi (CCL) bu tabloyu donanımda tutar: program kurar, uykuya dalar ve lamba çalışmaya devam eder. Program takılsa bile bir mantık kapısı hızıyla tepki verir.¦The switch at the bottom of the stairs and the one at the top each turn the light over; that is an exclusive or (XOR). The logic unit (CCL) inside the ATmega4809 keeps this table in hardware: the program sets it up and falls asleep, and the light goes on working. Even if the program hangs, it answers as fast as a logic gate.»
try: «TABLO değerini 0b0001 yap: lamba yalnız iki anahtar da kapalıyken yanar (VE). 0b0111 ile herhangi biri yeter (VEYA). Anahtar kapanınca giriş 0 olur, tabloyu buna göre oku.¦Set TABLE to 0b0001: the light is on only while both switches are closed (AND). With 0b0111 either of them is enough (OR). A closed switch makes the input 0, so read the table that way.»
---
#include <avr/sleep.h>

// «İki kart da çipin PD0 ve PD1 girişini, PD3 çıkışını kullanır; pin adları farklıdır.¦Both boards use the inputs PD0 and PD1 and the output PD3 of the chip; only the pin names differ.»
#ifdef ARDUINO_AVR_UNO_WIFI_REV2
const int «ALT¦BOTTOM» = A0, «UST¦TOP» = A1, «LAMBA¦LIGHT» = A3;
#else
const int «ALT¦BOTTOM» = A3, «UST¦TOP» = A2, «LAMBA¦LIGHT» = A0;
#endif

// «Girişler (üst, alt) 11, 10, 01, 00 iken çıkış; sağdaki basamak 00 içindir.¦Output for the inputs (top, bottom) 11, 10, 01, 00; the rightmost digit is for 00.»
const byte «TABLO¦TABLE» = 0b0110;  // XOR

void setup() {
  Serial.begin(115200);
  pinMode(«ALT¦BOTTOM», INPUT_PULLUP);
  pinMode(«UST¦TOP», INPUT_PULLUP);
  pinMode(«LAMBA¦LIGHT», OUTPUT);

  CCL.TRUTH2 = «TABLO¦TABLE»;
  CCL.LUT2CTRLB = CCL_INSEL0_IO_gc | CCL_INSEL1_IO_gc;  // «PD0 ve PD1 pinleri¦Pins PD0 and PD1»
  CCL.LUT2CTRLC = CCL_INSEL2_MASK_gc;                   // «Üçüncü giriş kullanılmaz, 0 sayılır.¦The third input is not used and counts as 0.»
  CCL.LUT2CTRLA = CCL_OUTEN_bm | CCL_ENABLE_bm;         // «Çıkışı pine ver.¦Send the output to the pin.»
  CCL.CTRLA = CCL_RUNSTDBY_bm | CCL_ENABLE_bm;          // «Uykuda da çalış.¦Keep working during sleep.»

  Serial.println("«lamba hazir, islemci uyuyor¦the light is ready, the processor sleeps»");
  Serial.flush();
  set_sleep_mode(SLEEP_MODE_STANDBY);
}

void loop() {
  sleep_mode();  // «Yapacak hiçbir iş yok.¦There is nothing to do at all.»
}
