name: «Durum_Makinesi¦State_Machine»
title: «Trafik ışığı (durum makinesi)¦Traffic light (state machine)»
cat: design
parts: «Kırmızı, sarı, yeşil LED, 3 adet 220 Ω direnç, düğme¦Red, yellow and green LED, 3 resistors of 220 Ω, button»
wiring: «Pin 10, 9, 8 → direnç → kırmızı, sarı, yeşil → GND. Pin 2 → düğme → GND¦Pins 10, 9, 8 → resistor → red, yellow, green → GND. Pin 2 → button → GND»
about: «Program her an tek bir durumdadır ve yalnız belirli olaylarla diğerine geçer. Karmaşık işler böyle anlaşılır kalır.¦The program is always in exactly one state and only certain events lead to the next. Complex work stays clear this way.»
try: «Yaya düğmesine (D2) basınca yeşilin nasıl kısaldığını izle. Sonra gece kipi diye yeni bir durum ekle.¦Press the button (D2) and see the green get shorter. Then add a night mode as a new state.»
---
enum «Durum¦State» { «KIRMIZI¦RED», «HAZIR¦READY», «YESIL¦GREEN», «SARI¦YELLOW» };
const char *const «AD¦NAME»[] = {"«kirmizi¦red»", "«hazir¦ready»", "«yesil¦green»", "«sari¦yellow»"};
const int R = 10, Y = 9, G = 8, «DUGME¦BUTTON» = 2;

«Durum¦State» «durum¦state»;
unsigned long «giris¦entered»;
bool «yaya¦walker» = false;

void «gec¦enter»(«Durum¦State» «yeni¦next») {
  «durum¦state» = «yeni¦next»;
  «giris¦entered» = millis();
  digitalWrite(R, «yeni¦next» == «KIRMIZI¦RED» || «yeni¦next» == «HAZIR¦READY»);
  digitalWrite(Y, «yeni¦next» == «SARI¦YELLOW» || «yeni¦next» == «HAZIR¦READY»);
  digitalWrite(G, «yeni¦next» == «YESIL¦GREEN»);
  if («yeni¦next» == «KIRMIZI¦RED») «yaya¦walker» = false;
  Serial.println(«AD¦NAME»[«yeni¦next»]);
}

void setup() {
  Serial.begin(115200);
  pinMode(R, OUTPUT);
  pinMode(Y, OUTPUT);
  pinMode(G, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  «gec¦enter»(«KIRMIZI¦RED»);
}

void loop() {
  unsigned long t = millis() - «giris¦entered»;
  if (digitalRead(«DUGME¦BUTTON») == LOW) «yaya¦walker» = true;
  switch («durum¦state») {
    case «KIRMIZI¦RED»: if (t > 4000) «gec¦enter»(«HAZIR¦READY»); break;
    case «HAZIR¦READY»: if (t > 1000) «gec¦enter»(«YESIL¦GREEN»); break;
    case «YESIL¦GREEN»: if (t > («yaya¦walker» ? 1500UL : 5000UL)) «gec¦enter»(«SARI¦YELLOW»); break;
    case «SARI¦YELLOW»: if (t > 1500) «gec¦enter»(«KIRMIZI¦RED»); break;
  }
}
