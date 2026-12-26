name: «R4_Suzgec_Egrisi¦R4_Filter_Curve»
title: «UNO R4: Bir süzgecin frekans eğrisini çıkar (DAC ile sinüs)¦UNO R4: Plot the frequency curve of a filter (sine from the DAC)»
cat: families
boards: renesas_uno
parts: «47 kΩ direnç, 10 nF kondansatör¦47 kΩ resistor, 10 nF capacitor»
wiring: «A0 → 47 kΩ → A1; 10 nF, A1 ile GND arasında¦A0 → 47 kΩ → A1; 10 nF between A1 and GND»
about: «UNO R4'ün A0 pini 12 bitlik gerçek bir analog çıkıştır. AnalogWave kütüphanesi bir dalganın 24 noktasını bellekten bu pine zamanlayıcı ve veri taşıyıcı (DTC) ile gönderir; işlemci boşta kalır. Program sinüsün frekansını adım adım artırır, süzgecin ne kadarını geçirdiğini ölçer ve eğriden kondansatörün değerini bulur. A0'a 30 kΩ'dan küçük yük bağlama.¦Pin A0 of the UNO R4 is a true 12-bit analog output. The AnalogWave library sends 24 points of a wave from memory to this pin with a timer and a data mover (DTC), so the processor stays free. The program raises the frequency of the sine step by step, measures how much the filter lets through and gets the value of the capacitor from the curve. Do not load A0 with less than 30 kΩ.»
try: «Kondansatörü 4,7 nF ile değiştir: köşe frekansı iki katına çıkar. Sonra yüksek geçiren süzgeci kur: A0 → 10 nF → A1, A1'den hem 5 V'a hem GND'ye birer 100 kΩ. Eğri tersine döner, bu kez alçak frekanslar kesilir, köşe hemen hemen aynı yerde kalır. İki direnç A1'i ortada, 2,5 V'ta tutar; yalnız GND'ye giden tek direnç pini eksi gerilime indirirdi.¦Replace the capacitor with 4.7 nF: the corner moves to twice the frequency. Then build the high-pass filter: A0 → 10 nF → A1, and 100 kΩ from A1 to 5 V and another 100 kΩ to GND. The curve turns round and now the low frequencies are blocked, while the corner stays almost in place. The two resistors keep A1 in the middle at 2.5 V; a single one to GND would pull the pin below zero.»
---
#include "analogWave.h"

const float OHM = 47000;
const int N = 24;              // «Bir dalgadaki nokta sayısı¦Points in one wave»
const float «GENLIK¦HEIGHT» = 15729;  // «±1,2 V: 65536'da 15729¦±1.2 V: 15729 out of 65536»
uint16_t «dalga¦wave»[N];
analogWave «uretec¦generator»(DAC, «dalga¦wave», N, 0);

// «Kütüphane süreyi tam mikrosaniyeye yuvarlar; gerçek frekans budur.¦The library rounds the time to whole microseconds; this is the real frequency.»
float «gercekHz¦realHz»(float hz) {
  return 1e6f / N / (uint32_t)(1e6f / (hz * N));
}

// «A1'deki dalganın yüksekliği, ADC adımı olarak¦Height of the wave on A1 in ADC steps»
float «yukseklik¦height»(float hz) {
  float «toplam¦sum» = 0, «kare¦squares» = 0;
  int n = 0;
  uint32_t t = micros(), «sure¦time» = max(5e6f / hz, 50000.0f);  // «En az beş dalga ve 50 ms¦At least five waves and 50 ms»
  while (micros() - t < «sure¦time») {
    float v = analogRead(A1) - 8192.0f;
    «toplam¦sum» += v;
    «kare¦squares» += v * v;
    n++;
  }
  float «ortalama¦mean» = «toplam¦sum» / n;
  return sqrtf(max(«kare¦squares» / n - «ortalama¦mean» * «ortalama¦mean», 0.0f) * 2);
}

void setup() {
  Serial.begin(115200);
  analogReadResolution(14);
  // «Orta 2,5 V, ±1,2 V. DAC 0,35 V'un altına ve 4,5 V'un üstüne temiz çıkamaz.¦Middle 2.5 V, ±1.2 V. The DAC is not clean below 0.35 V and above 4.5 V.»
  for (int i = 0; i < N; i++) «dalga¦wave»[i] = 32768 + «GENLIK¦HEIGHT» * sinf(TWO_PI * i / N);
  if (!«uretec¦generator».begin(20)) Serial.println("«uretec baslamadi¦the generator did not start»");
}

void loop() {
  float «oncekiDb¦lastDb» = 0, «oncekiHz¦lastHz» = 0, «kose¦corner» = 0;
  for (float hz = 20; hz < 2100; hz *= 1.26f) {  // «Her on katta on nokta¦Ten points per decade»
    «uretec¦generator».freq(hz);
    delay(50);  // «Süzgeç yeni frekansa otursun.¦Let the filter settle.»
    float f = «gercekHz¦realHz»(hz), h = «yukseklik¦height»(f);
    float db = 20 * log10f(max(h, 1.0f) / («GENLIK¦HEIGHT» / 4));  // «DAC ile ADC aynı gerilimi ölçü alır; 16 bitten 14 bite¦DAC and ADC use the same voltage as reference; from 16 bits to 14»
    Serial.print("Hz:");
    Serial.print(f, 0);
    Serial.print(" dB:");
    Serial.println(db, 1);
    // «Köşe: genliğin 0,707'ye, yani −3 dB'ye indiği yer¦The corner: where the height falls to 0.707, that is −3 dB»
    if («kose¦corner» == 0 && «oncekiHz¦lastHz» > 0 && (db < -3.01f) != («oncekiDb¦lastDb» < -3.01f)) «kose¦corner» = «oncekiHz¦lastHz» + (f - «oncekiHz¦lastHz») * (-3.01f - «oncekiDb¦lastDb») / (db - «oncekiDb¦lastDb»);
    «oncekiDb¦lastDb» = db;
    «oncekiHz¦lastHz» = f;
  }
  if («kose¦corner» > 0) {
    Serial.print("«kose¦corner» ");
    Serial.print(«kose¦corner», 0);
    Serial.print(" Hz, «kondansator¦capacitor» ");
    Serial.print(1e9f / (TWO_PI * OHM * «kose¦corner»), 1);
    Serial.println(" nF");
  } else {
    Serial.println("«kose bulunamadi: kablolara bak¦no corner found: check the wires»");
  }
  delay(5000);
}
