name: «Renk_Tanima¦Colour_Detector»
title: «LED ve ışık direnciyle renk tanıma¦Tell colours with an LED and a light sensor»
cat: sensors
parts: «Ortak katotlu RGB LED, 3 adet 220 Ω direnç, ışık direnci (LDR), 10 kΩ direnç, düğme¦Common-cathode RGB LED, 3 resistors of 220 Ω, light sensor (LDR), 10 kΩ resistor, button»
wiring: «Pin 9, 10, 11 → direnç → kırmızı, yeşil, mavi; ortak uç → GND. 5V (3,3 V kartta 3,3V) → LDR → A0 → 10 kΩ → GND. Pin 2 → düğme → GND. LED ile LDR yan yana, aşağı baksın; arada ışık geçirmeyen bir perde olsun.¦Pins 9, 10, 11 → resistor → red, green, blue; common pin → GND. 5V (3.3V on a 3.3 V board) → LDR → A0 → 10 kΩ → GND. Pin 2 → button → GND. LED and LDR side by side, facing down, with something opaque between them.»
about: «Kırmızı bir yüzey kırmızı ışığı geri yansıtır, maviyi yutar. Program üç rengi sırayla yakıp yansıyanı ölçer ve beyaz kâğıda göre yüzde bulur.¦A red surface reflects red light and swallows blue. The program lights the three colours in turn, measures what comes back and compares it with white paper.»
try: «Önce beyaz kâğıt koyup düğmeye bas, sonra renkli kâğıtları dene. Odanın ışığını değiştir: karanlık ölçümü çıkarıldığı için sonuç aynı kalır.¦First put down white paper and press the button, then try coloured paper. Change the light in the room: the result stays the same, because the dark reading is subtracted.»
---
const int LED[3] = {9, 10, 11}, «DUGME¦BUTTON» = 2;
int «beyaz¦white»[3] = {0, 0, 0};
// «Hangi renklerin yansıdığı bir sayı yapar: kırmızı 1, yeşil 2, mavi 4¦The reflected colours make a number: red 1, green 2, blue 4»
const char *const «AD¦NAME»[8] = {"?", "«kirmizi¦red»", "«yesil¦green»", "«sari¦yellow»", "«mavi¦blue»", "«mor¦magenta»", "«turkuaz¦cyan»", "?"};

void «olc¦measure»(int «sonuc¦result»[3]) {
  int «karanlik¦dark» = analogRead(A0);  // «Bütün LED'ler sönük: yalnız odanın ışığı¦All LEDs off: only the light of the room»
  for (int i = 0; i < 3; i++) {
    digitalWrite(LED[i], HIGH);
    delay(100);  // «LDR yavaştır, değerinin oturmasını bekle.¦An LDR is slow; wait until its value has settled.»
    int «fark¦gain» = analogRead(A0) - «karanlik¦dark»;
    «sonuc¦result»[i] = max(0, «fark¦gain»);
    digitalWrite(LED[i], LOW);
    delay(100);
  }
}

void setup() {
  for (int p : LED) pinMode(p, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
  Serial.println("«Beyaz kagit koy ve dugmeye bas¦Put down white paper and press the button»");
}

void loop() {
  int x[3];
  if (digitalRead(«DUGME¦BUTTON») == LOW) {
    «olc¦measure»(«beyaz¦white»);
    bool «olur¦ok» = «beyaz¦white»[0] > 20 && «beyaz¦white»[1] > 20 && «beyaz¦white»[2] > 20;
    Serial.println(«olur¦ok» ? "«Beyaz ogrenildi¦White learned»" : "«Isik geri gelmiyor: LED ve LDR'yi kontrol et¦No light comes back: check LED and LDR»");
    if (!«olur¦ok») «beyaz¦white»[0] = 0;
    return;
  }
  if («beyaz¦white»[0] == 0) return;  // «Beyaz bilinmeden yüzde hesaplanamaz.¦Without white there are no percentages.»

  «olc¦measure»(x);
  int «enAz¦low» = 32767, «enCok¦high» = 0;
  for (int i = 0; i < 3; i++) {
    x[i] = (long)x[i] * 100 / «beyaz¦white»[i];
    «enAz¦low» = min(«enAz¦low», x[i]);
    «enCok¦high» = max(«enCok¦high», x[i]);
    Serial.print(x[i]);
    Serial.print("% ");
  }
  if («enCok¦high» < 20) {
    Serial.println("«siyah¦black»");
  } else if («enCok¦high» - «enAz¦low» < 20) {
    Serial.println("«beyaz ya da gri¦white or grey»");
  } else {
    int «sayi¦number» = 0;
    for (int i = 0; i < 3; i++)
      if (x[i] > («enAz¦low» + «enCok¦high») / 2) «sayi¦number» |= 1 << i;
    Serial.println(«AD¦NAME»[«sayi¦number»]);
  }
}
