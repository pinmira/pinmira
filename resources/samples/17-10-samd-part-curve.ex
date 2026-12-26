name: «SAMD_LED_Egrisi¦SAMD_Part_Curve»
title: «SAMD21: LED'in ya da diyotun eğrisini çiz (gerçek analog çıkış)¦SAMD21: Draw the curve of an LED or diode (true analog output)»
cat: families
boards: samd21
parts: «10 kΩ direnç; denemek için LED'ler ve diyotlar¦10 kΩ resistor; LEDs and diodes to test»
wiring: «A0 → 10 kΩ → A1; LED'in uzun bacağı da A1'e, kısa bacağı → GND (diyotta çizgili uç GND'ye)¦A0 → 10 kΩ → A1; long leg of the LED to A1 as well, short leg → GND (for a diode the striped end to GND)»
about: «Çoğu kartta analogWrite() yalnız hızlı aç kapa yapar. SAMD21'in A0 pininde ise gerçek bir DAC vardır: 0 ile 3,3 V arasında 1024 basamak. Program gerilimi yavaşça yükseltir, dirençteki farktan akımı bulur ve parçanın eğrisini çizer. Akım en çok 0,33 mA olduğu için hiçbir parça zarar görmez.¦On most boards analogWrite() only switches fast. Pin A0 of the SAMD21 has a real DAC: 1024 steps between 0 and 3.3 V. The program raises the voltage slowly, gets the current from the difference across the resistor and draws the curve of the part. The current never exceeds 0.33 mA, so no part can be harmed.»
try: «Grafiği aç; kırmızı, yeşil ve mavi LED'i, sonra bir 1N4148 diyodu sırayla dene. LED'i ters tak: akım sıfır kalır.¦Open the plotter and try a red, a green and a blue LED, then a 1N4148 diode. Turn the LED round: the current stays at zero.»
---
const float OHM = 10000, «BESLEME¦SUPPLY» = 3300;  // mV

float «gerilim¦readMv»() {
  uint32_t t = 0;
  for (int i = 0; i < 8; i++) t += analogRead(A1);
  return t / 8.0f * «BESLEME¦SUPPLY» / 4095;
}

// «DAC basamağını kur, parçadaki gerilimi ve akımı ölç. Geri: µA¦Set the DAC step, measure voltage and current of the part. Returns µA»
float «olc¦measure»(int «basamak¦step», float &«parcaMv¦partMv») {
  analogWrite(A0, «basamak¦step»);
  delayMicroseconds(200);
  «parcaMv¦partMv» = «gerilim¦readMv»();
  float «verilen¦given» = «basamak¦step» * «BESLEME¦SUPPLY» / 1023;
  return max(0.0f, («verilen¦given» - «parcaMv¦partMv») / OHM * 1000);
}

const char *«tahminEt¦guess»(float mV) {
  if (mV < 20) return "«kisa devre¦short circuit»";
  if (mV < 400) return "«Schottky diyot¦Schottky diode»";
  if (mV < 800) return "«silisyum diyot¦silicon diode»";
  if (mV < 1300) return "«kizilotesi LED¦infrared LED»";
  if (mV < 2000) return "«kirmizi, turuncu ya da sari LED¦red, orange or yellow LED»";
  return "«yesil, mavi ya da beyaz LED¦green, blue or white LED»";
}

void setup() {
  Serial.begin(115200);
  analogWriteResolution(10);
  analogReadResolution(12);
}

void loop() {
  float mV, «dizMv¦kneeMv» = 0;
  for (int b = 0; b < 1024; b += 8) {
    float uA = «olc¦measure»(b, mV);
    Serial.print("mV:");
    Serial.print(mV, 0);
    Serial.print(" uA:");
    Serial.println(uA, 1);
    if («dizMv¦kneeMv» == 0 && uA >= 50) «dizMv¦kneeMv» = mV;  // «Parçalar aynı akımda karşılaştırılır.¦Parts are compared at the same current.»
  }
  analogWrite(A0, 0);
  if («dizMv¦kneeMv» == 0) {
    Serial.println("«akim yok: parca ters ya da bagli degil¦no current: part reversed or not connected»");
  } else {
    Serial.print("«50 uA gerilimi¦voltage at 50 uA» ");
    Serial.print(«dizMv¦kneeMv», 0);
    Serial.print(" mV: ");
    Serial.println(«tahminEt¦guess»(«dizMv¦kneeMv»));
  }
  delay(3000);
}
