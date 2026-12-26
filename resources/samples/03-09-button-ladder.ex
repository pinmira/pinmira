name: «Tek_Pinde_Dugmeler¦Buttons_On_One_Pin»
title: «Tek analog pinde dört düğme¦Four buttons on one analog pin»
cat: analog
boards: avr,pico
parts: «4 düğme; 2 adet 10 kΩ, birer adet 2,2 kΩ ve 4,7 kΩ direnç¦4 push buttons; 2 resistors of 10 kΩ, one each of 2.2 kΩ and 4.7 kΩ»
wiring: «5V (Pico'da 3V3) → 10 kΩ → A0. A0'dan GND'ye dört ayrı yol: düğme 1; düğme 2 + 2,2 kΩ; düğme 3 + 4,7 kΩ; düğme 4 + 10 kΩ¦5V (3V3 on a Pico) → 10 kΩ → A0. Four separate paths from A0 to GND: button 1; button 2 + 2.2 kΩ; button 3 + 4.7 kΩ; button 4 + 10 kΩ»
about: «Her düğme A0'da başka bir gerilim oluşturur. Dirençler tam değerinde olmadığı için eşitlik aranmaz; ölçülen değer listede hangisine en yakınsa o düğme basılıdır.¦Every button makes a different voltage at A0. Resistors are never exact, so the program does not look for an equal value but for the nearest one in the list.»
try: «Simülatörde A0'ı 5 V'tan başlatıp yavaşça indir. İki düğmeye birden basmak ayırt edilemez; bu bağlantının sınırı budur.¦In the simulator start A0 at 5 V and lower it slowly. Two buttons at once cannot be told apart; that is the limit of this circuit.»
---
// 1023 * R / (R + 10k): 0, 2.2k, 4.7k, 10k; «son değer: hiçbiri basılı değil¦last value: none is pressed»
const int «BEKLENEN¦EXPECTED»[] = {0, 184, 327, 512, 1023};
const int «YOK¦NONE» = 4;

int «oku¦readKey»() {
  int x = analogRead(A0), «enYakin¦nearest» = 0;
  for (int i = 1; i <= «YOK¦NONE»; i++) {
    if (abs(x - «BEKLENEN¦EXPECTED»[i]) < abs(x - «BEKLENEN¦EXPECTED»[«enYakin¦nearest»])) «enYakin¦nearest» = i;
  }
  return «enYakin¦nearest»;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  static int «tus¦key» = «YOK¦NONE», «aday¦candidate» = «YOK¦NONE», «ayni¦same» = 0;
  int «simdi¦now» = «oku¦readKey»();
  // «Basılırken gerilim ara değerlerden geçer: 4 kez üst üste aynı çıkmadan kabul etme.¦The voltage passes other values while a button closes: only accept the same result 4 times in a row.»
  «ayni¦same» = «simdi¦now» == «aday¦candidate» ? «ayni¦same» + 1 : 0;
  «aday¦candidate» = «simdi¦now»;
  if («ayni¦same» >= 3 && «simdi¦now» != «tus¦key») {
    «tus¦key» = «simdi¦now»;
    if («tus¦key» == «YOK¦NONE») {
      Serial.println("«birakildi¦released»");
    } else {
      Serial.print("«dugme¦button» ");
      Serial.println(«tus¦key» + 1);
    }
  }
  delay(5);
}
