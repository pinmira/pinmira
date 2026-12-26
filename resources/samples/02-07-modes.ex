name: «Tek_Dugme_Uc_Kip¦One_Button_Modes»
title: «Tek düğmeyle üç kip¦Three modes with one button»
cat: digital
parts: «Düğme, LED, 220 Ω direnç¦Push button, LED, 220 Ω resistor»
wiring: «Pin 2 → düğme → GND. Pin 13 → direnç → LED → GND (Uno'da kart üstünde hazır)¦Pin 2 → button → GND. Pin 13 → resistor → LED → GND (already on an Uno)»
about: «Düğme yalnız kip numarasını değiştirir; LED'in ne yapacağına her turda bu numara karar verir. İkisi ayrı olunca yeni kip eklemek kolaydır ve düğme hiç gecikmez.¦The button only changes the number of the mode; in every round that number decides what the LED does. Keeping the two apart makes new modes easy, and the button never lags.»
try: «KIP_SAYISI'ndan önce HIZLI diye yeni bir kip ekle: adını AD dizisine, işini switch içine yaz.¦Add a mode FAST before MODE_COUNT: put its name into NAME and its work into the switch.»
---
const int «DUGME¦BUTTON» = 2, LED = 13;

enum { «KAPALI¦OFF», «ACIK¦ON», «YANIP_SONME¦BLINK», «KIP_SAYISI¦MODE_COUNT» };
const char *const «AD¦NAME»[] = {"«kapali¦off»", "«acik¦on»", "«yanip sonme¦blink»"};
int «kip¦mode» = «KAPALI¦OFF»;

bool «basildi¦pressed»() {
  static bool «basili¦held» = false;
  static unsigned long «an¦since» = 0;
  bool «simdi¦now» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («simdi¦now» == «basili¦held» || millis() - «an¦since» < 30) return false;
  «basili¦held» = «simdi¦now»;
  «an¦since» = millis();
  return «simdi¦now»;
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(LED, OUTPUT);
}

void loop() {
  if («basildi¦pressed»()) {
    «kip¦mode» = («kip¦mode» + 1) % «KIP_SAYISI¦MODE_COUNT»;  // «Sonuncudan sonra yine 0.¦After the last one, 0 again.»
    Serial.println(«AD¦NAME»[«kip¦mode»]);
  }

  switch («kip¦mode») {
    case «KAPALI¦OFF»:
      digitalWrite(LED, LOW);
      break;
    case «ACIK¦ON»:
      digitalWrite(LED, HIGH);
      break;
    case «YANIP_SONME¦BLINK»:
      digitalWrite(LED, millis() / 250 % 2);  // «Beklemeden: 250 ms'lik dilimler tek mi çift mi?¦No waiting: is the number of the 250 ms slice odd or even?»
      break;
  }
}
