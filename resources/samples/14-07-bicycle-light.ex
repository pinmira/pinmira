name: «Bisiklet_Isigi¦Bicycle_Light»
title: «Pilini koruyan bisiklet ışığı¦Bicycle light that protects its battery»
cat: projects
boards: avr
parts: «Güçlü LED ve ön direnci (ya da sürücüsü), IRLZ44N MOSFET, 220 Ω ve 10 kΩ direnç, düğme, koruma devreli tek hücreli Li-ion pil, pilden 5 V üreten çevirici¦Power LED with its resistor (or driver), IRLZ44N MOSFET, 220 Ω and 10 kΩ resistor, button, single-cell Li-ion battery with protection circuit, converter from the battery to 5 V»
wiring: «Pil + → LED ve direnci → MOSFET D; S → GND; pin 9 → 220 Ω → G; 10 kΩ G ile GND arasında. Pil + → A0 (tek hücre 4,2 V'u geçmez; daha çok hücrede bölücü kullan). Pin 2 → düğme → GND. Çevirici kartı 5V ucundan besler; bütün GND'ler birleşik.¦Battery + → LED with its resistor → MOSFET D; S → GND; pin 9 → 220 Ω → G; 10 kΩ between G and GND. Battery + → A0 (one cell stays below 4.2 V; use a divider for more cells). Pin 2 → button → GND. The converter feeds the board at 5V; connect all GND.»
about: «Düğme kipleri değiştirir. Pil azalınca ışık birden sönmez, önce kısılır: eve dönecek kadar süren zayıf bir ışık, yarı yolda biten güçlü ışıktan iyidir. Yük azalınca pilin gerilimi yükselir; bu yüzden durum yalnız kötüye gider, ancak pil doldurulunca düzelir.¦The button changes the mode. With a low battery the light does not just go out, it is dimmed first: a weak light that lasts until you are home beats a strong one that ends half-way. The voltage rises again when the load drops, so the state only ever gets worse until the battery is charged.»
try: «A0'daki gerilimi yavaşça 4 V'tan 3 V'a indir, sonra 3,6 V'a çıkar: ışık yeniden parlamaz. Sınırları pilinin veri sayfasına göre ayarla.¦Lower the voltage at A0 slowly from 4 V to 3 V, then raise it to 3.6 V: the light does not get bright again. Set the limits from the data sheet of your battery.»
---
const int «ISIK¦LIGHT» = 9, «DUGME¦BUTTON» = 2;
const int «AZALDI¦LOW_MV» = 3500, «BITTI¦EMPTY_MV» = 3200, «DOLDU¦CHARGED_MV» = 3950;

enum «Kip¦Mode» { «KAPALI¦OFF», «SUREKLI¦STEADY», «DALGA¦WAVE», «CAKAR¦FLASH» };
const char *const «KIP_ADI¦MODE_NAME»[] = {"«kapali¦off»", "«surekli¦steady»", "«dalga¦wave»", "«cakar¦flash»"};
enum «Pil¦Battery» { «IYI¦GOOD», «AZ¦LOW_», «BOS¦EMPTY» };
const char *const «PIL_ADI¦BATTERY_NAME»[] = {"«iyi¦good»", "«az: isik kisildi¦low: light dimmed»", "«bos: isik kapandi¦empty: light off»"};

int «kip¦mode» = «SUREKLI¦STEADY», «pil¦battery» = «IYI¦GOOD»;
float mv = 0;

int «parlaklik¦brightness»(unsigned long t) {  // «0-255, bir döngü 1 saniye¦0 to 255, one cycle is a second»
  int «evre¦phase» = t % 1000;
  switch («kip¦mode») {
    case «SUREKLI¦STEADY»: return 255;
    case «DALGA¦WAVE»: return «evre¦phase» < 500 ? 60 + «evre¦phase» * 195L / 500 : 60 + (1000 - «evre¦phase») * 195L / 500;
    case «CAKAR¦FLASH»: return «evre¦phase» < 60 || («evre¦phase» > 160 && «evre¦phase» < 220) ? 255 : 0;
    default: return 0;
  }
}

void «piliOlc¦checkBattery»() {
  float «yeni¦now» = analogRead(A0) * 5000.0 / 1024;
  mv = mv == 0 ? «yeni¦now» : mv + («yeni¦now» - mv) / 32;  // «Ani çöküşler sayılmasın.¦Short dips must not count.»
  int «durum¦state» = mv > «DOLDU¦CHARGED_MV» ? «IYI¦GOOD» : mv < «BITTI¦EMPTY_MV» ? «BOS¦EMPTY» : mv < «AZALDI¦LOW_MV» ? «AZ¦LOW_» : «pil¦battery»;
  if (mv <= «DOLDU¦CHARGED_MV») «durum¦state» = max(«durum¦state», «pil¦battery»);
  if («durum¦state» == «pil¦battery») return;
  «pil¦battery» = «durum¦state»;
  Serial.print("«pil¦battery» ");
  Serial.print(mv, 0);
  Serial.print(" mV, ");
  Serial.println(«PIL_ADI¦BATTERY_NAME»[«pil¦battery»]);
}

void setup() {
  pinMode(«ISIK¦LIGHT», OUTPUT);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
}

void loop() {
  static bool «basiliydi¦wasPressed» = false;
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«basiliydi¦wasPressed») {
    «kip¦mode» = («kip¦mode» + 1) % 4;
    Serial.println(«KIP_ADI¦MODE_NAME»[«kip¦mode»]);
  }
  «basiliydi¦wasPressed» = «basili¦pressed»;

  «piliOlc¦checkBattery»();
  int p = «parlaklik¦brightness»(millis());
  if («pil¦battery» == «AZ¦LOW_») p = p * 3 / 10;  // «Akımın üçte biri: süre yaklaşık üç katına çıkar.¦A third of the current, so it lasts about three times as long.»
  if («pil¦battery» == «BOS¦EMPTY») p = 0;         // «Li-ion pili sonuna kadar boşaltmak ona zarar verir.¦Draining a Li-ion battery completely damages it.»
  analogWrite(«ISIK¦LIGHT», p);
  digitalWrite(LED_BUILTIN, «pil¦battery» != «IYI¦GOOD» && millis() % 1000 < 100);  // «Sürücüye uyarı¦Warning for the rider»
  delay(20);
}
