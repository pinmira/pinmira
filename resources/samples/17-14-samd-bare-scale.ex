name: «SAMD_Yalin_Terazi¦SAMD_Bare_Scale»
title: «SAMD21: Yük hücresini araya çip koymadan oku (kazançlı fark ölçümü)¦SAMD21: Read a load cell without an extra chip (difference with gain)»
cat: families
boards: samd21
parts: «Dört kablolu yük hücresi (1-20 kg)¦Load cell with four wires (1-20 kg)»
wiring: «Kırmızı → 3.3V, siyah → GND, yeşil → A3, beyaz → A4 (Nano 33 IoT'de yeşil → pin 6, beyaz → pin 5)¦Red → 3.3V, black → GND, green → A3, white → A4 (on a Nano 33 IoT green → pin 6, white → pin 5)»
about: «Yük hücresinin iki çıkışı arasında tam yükte bile yalnız 3-7 mV vardır; bu, Uno'nun tek bir adımı kadardır. SAMD21'in ADC'si iki pinin farkını alır, içinde 16 kat büyütür ve 256 ölçümü birleştirip 16 bitlik sonuç verir. Referans da besleme de 3,3 V'tan geldiği için küçük besleme oynamaları sonucu bozmaz. HX711 çipi daha incedir, ama kaba bir terazi onsuz da olur.¦Even at full load there are only 3-7 mV between the two outputs of a load cell, about as much as a single step of an Uno. The ADC of the SAMD21 takes the difference of two pins, amplifies it 16 times inside and combines 256 readings into a 16-bit result. Reference and supply both come from the 3.3 V, so small changes of the supply cancel out. An HX711 is finer, but a rough scale works without it.»
try: «Boşken d gönder (dara), sonra bilinen bir ağırlık koyup gramını yaz, örneğin 500. Ağırlık arttıkça sayı azalıyorsa yeşille beyazı değiştir.¦Send t while it is empty (tare), then put on a known weight and send its grams, 500 for example. If the number falls as the weight rises, swap green and white.»
---
#include "wiring_private.h"  // pinPeripheral()

#ifdef ARDUINO_SAMD_NANO_33_IOT
const int «ARTI¦PLUS» = 6, «EKSI¦MINUS» = 5;
#else
const int «ARTI¦PLUS» = A3, «EKSI¦MINUS» = A4;
#endif
float «dara¦tare» = 0, «gramBasina¦perGram» = 0;

void «esitle¦sync»() {
  while (ADC->STATUS.bit.SYNCBUSY) {}
}

void «adcKur¦setupAdc»() {
  // «Bu pinler üç kartta da çipin PA04 ve PA05 uçlarıdır: ADC girişi 4 ve 5.¦On all three boards these pins are PA04 and PA05 of the chip: ADC inputs 4 and 5.»
  pinPeripheral(«ARTI¦PLUS», PIO_ANALOG);
  pinPeripheral(«EKSI¦MINUS», PIO_ANALOG);
  ADC->CTRLA.bit.ENABLE = 0;
  «esitle¦sync»();
  ADC->REFCTRL.reg = ADC_REFCTRL_REFSEL_INTVCC1;  // «Beslemenin yarısı: 1,65 V¦Half the supply: 1.65 V»
  ADC->AVGCTRL.reg = ADC_AVGCTRL_SAMPLENUM_256 | ADC_AVGCTRL_ADJRES(0);
  ADC->CTRLB.reg = ADC_CTRLB_PRESCALER_DIV32 | ADC_CTRLB_RESSEL_16BIT | ADC_CTRLB_DIFFMODE;
  «esitle¦sync»();
  ADC->INPUTCTRL.reg = ADC_INPUTCTRL_GAIN_16X | ADC_INPUTCTRL_MUXPOS_PIN4 | ADC_INPUTCTRL_MUXNEG_PIN5;
  «esitle¦sync»();
  ADC->CTRLA.bit.ENABLE = 1;
  «esitle¦sync»();
}

// «Fark, mikrovolt olarak. Ölçü aralığı ±1,65 V / 16 = ±103 mV¦The difference in microvolts. The range is ±1.65 V / 16 = ±103 mV»
float «oku¦readUv»(int n) {
  float t = 0;
  for (int i = 0; i <= n; i++) {
    ADC->INTFLAG.reg = ADC_INTFLAG_RESRDY;
    ADC->SWTRIG.reg = ADC_SWTRIG_START;
    while (!ADC->INTFLAG.bit.RESRDY) {}
    int16_t v = ADC->RESULT.reg;
    if (i) t += v;  // «Kurulumdan sonraki ilk sonuç kullanılmaz.¦The first result after a change is not used.»
  }
  return t / n * 1650000.0f / 16 / 32768;
}

void setup() {
  Serial.begin(115200);
  «adcKur¦setupAdc»();
  delay(1000);
  «dara¦tare» = «oku¦readUv»(64);
}

void loop() {
  float uV = «oku¦readUv»(32) - «dara¦tare»;
  if (Serial.available()) {
    if (isDigit(Serial.peek())) {
      float g = Serial.parseFloat();
      if (g > 0) «gramBasina¦perGram» = uV / g;
    } else if (Serial.read() == '«d¦t»') {
      «dara¦tare» = «oku¦readUv»(64);
      uV = 0;
    }
  }
  Serial.print(uV, 1);
  Serial.print(" uV");
  if («gramBasina¦perGram» != 0) {
    Serial.print("  ");
    Serial.print(uV / «gramBasina¦perGram», 0);
    Serial.print(" g");
  }
  Serial.println();
}
