name: «Every_Kimlik_Karti¦Every_Identity_Card»
title: «Nano Every: Çipin seri numarası, sigortaları ve sıcaklığı¦Nano Every: Serial number, fuses and temperature of the chip»
cat: families
boards: megaavr
about: «Her ATmega4809'da fabrikada yazılmış, silinemeyen bir seri numarası ve sıcaklık ayarı vardır; aynı programla çalışan on kartı birbirinden ayırmaya yarar. Sigortalar (fuse) saat hızını ve düşük gerilim sınırını saklar: program onları okuyabilir, ama yalnız UPDI ucundan bir programlayıcı değiştirebilir.¦Every ATmega4809 holds a serial number and a temperature calibration that were written at the factory and cannot be erased; they help to tell ten boards with the same program apart. The fuses store the clock speed and the low-voltage limit: a program can read them, but only a programmer on the UPDI pin can change them.»
try: «Çıkan adı kartın üstüne etiket olarak yapıştır. RESET düğmesine bas, sonra USB'yi çek tak ve açılış nedenini karşılaştır. Parmağını çipe koyup sıcaklığı izle.¦Put the name on a label on the board. Press RESET, then unplug and plug in the USB cable and compare the reasons. Put a finger on the chip and watch the temperature.»
---
void «onaltilik¦printHex»(byte b) {
  if (b < 16) Serial.print('0');
  Serial.print(b, HEX);
}

void «kimlik¦identity»() {
  const volatile uint8_t *no = &SIGROW.SERNUM0;
  byte «ozet¦digest»[2] = {0, 0};
  Serial.print("«seri no¦serial number» ");
  for (int i = 0; i < 10; i++) {
    «onaltilik¦printHex»(no[i]);
    «ozet¦digest»[i % 2] = «ozet¦digest»[i % 2] * 31 + no[i];
  }
  Serial.print("\n«kartin adi¦name of the board» «kart¦board»-");
  «onaltilik¦printHex»(«ozet¦digest»[0]);
  «onaltilik¦printHex»(«ozet¦digest»[1]);
  Serial.println();
}

void «sigortalar¦fuses»() {
  byte «saat¦clock» = FUSE.OSCCFG & FUSE_FREQSEL_gm, bod = FUSE.BODCFG;
  Serial.print("«osilator¦oscillator» ");
  Serial.println(«saat¦clock» == 1 ? "16 MHz" : «saat¦clock» == 2 ? "20 MHz" : "?");
  Serial.print("«dusuk gerilim korumasi¦low-voltage protection» ");
  if ((bod & FUSE_ACTIVE_gm) == 0) {
    Serial.println("«kapali¦off»");
    return;
  }
  byte «duzey¦level» = (bod & FUSE_LVL_gm) >> FUSE_LVL_gp;
  Serial.println(«duzey¦level» == 0 ? "1.8 V" : «duzey¦level» == 2 ? "2.6 V" : «duzey¦level» == 7 ? "4.3 V" : "?");
}

void «acilisNedeni¦startReason»() {
  byte n = RSTCTRL.RSTFR;
  RSTCTRL.RSTFR = n;  // «1 yazmak bayrağı siler.¦Writing a 1 clears a flag.»
  Serial.print("«acilis¦start»:");
  if (n & RSTCTRL_PORF_bm) Serial.print(" «elektrik geldi¦power came on»");
  if (n & RSTCTRL_BORF_bm) Serial.print(" «gerilim dustu¦voltage dropped»");
  if (n & RSTCTRL_EXTRF_bm) Serial.print(" RESET");
  if (n & RSTCTRL_WDRF_bm) Serial.print(" «bekci kopegi¦watchdog»");
  if (n & RSTCTRL_SWRF_bm) Serial.print(" «yazilim¦software»");
  if (n & RSTCTRL_UPDIRF_bm) Serial.print(" «programlayici (UPDI)¦programmer (UPDI)»");
  Serial.println();
}

float «sicaklik¦temperature»() {
  byte «eskiVref¦oldVref» = VREF.CTRLA, «eskiC¦oldC» = ADC0.CTRLC;
  VREF.CTRLA = (VREF.CTRLA & ~VREF_ADC0REFSEL_gm) | VREF_ADC0REFSEL_1V1_gc;
  ADC0.CTRLC = ADC_SAMPCAP_bm | ADC_REFSEL_INTREF_gc | ADC_PRESC_DIV128_gc;
  ADC0.CTRLD = ADC_INITDLY_DLY16_gc;  // «Algılayıcı en az 32 µs ister; burada bir adım 8 µs.¦The sensor needs at least 32 µs; one step here is 8 µs.»
  ADC0.SAMPCTRL = 8;
  ADC0.MUXPOS = ADC_MUXPOS_TEMPSENSE_gc;
  long t = 0;
  for (int i = 0; i <= 16; i++) {
    ADC0.COMMAND = ADC_STCONV_bm;
    while (!(ADC0.INTFLAGS & ADC_RESRDY_bm)) {}
    int x = ADC0.RES;  // «Okumak bayrağı indirir.¦Reading lowers the flag.»
    if (i) t += x;     // «Referans değişince ilk sonuç kullanılmaz.¦The first result after changing the reference is not used.»
  }
  ADC0.SAMPCTRL = 0;
  ADC0.CTRLC = «eskiC¦oldC»;
  VREF.CTRLA = «eskiVref¦oldVref»;
  // «Fabrikada ölçülmüş kayma ve eğim; sonuç kelvindir.¦Offset and slope measured at the factory; the result is in kelvin.»
  float kelvin = (t / 16.0 - (int8_t)SIGROW.TEMPSENSE1) * SIGROW.TEMPSENSE0 / 256;
  return kelvin - 273.15;
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  «kimlik¦identity»();
  «sigortalar¦fuses»();
  «acilisNedeni¦startReason»();
}

void loop() {
  Serial.print("«cip:¦chip:»");
  Serial.println(«sicaklik¦temperature»(), 1);
  delay(2000);
}
