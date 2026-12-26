name: «Kapi_Bekcisi¦Door_Watch»
title: «Kapı açık kaldı uyarısı¦Door left open warning»
cat: digital
boards: avr
parts: «Mıknatıslı kapı anahtarı (reed), aktif buzzer¦Magnetic door switch (reed), active buzzer»
wiring: «Pin 2 → kapı anahtarı → GND. Pin 8 → buzzer → GND¦Pin 2 → door switch → GND. Pin 8 → buzzer → GND»
about: «Mıknatıs yaklaşınca anahtar kapanır: kapı kapalıyken 0, açıkken 1 okunur. Kablo koparsa da 1 okunur; yani arıza “kapı açık” gibi görünür ve gözden kaçmaz.¦The switch closes when the magnet is near: a closed door reads 0, an open one 1. A broken wire also reads 1, so a fault looks like an open door and does not go unnoticed.»
try: «Simülatörde D2'yi 0 yapıp kapıyı kapat, sonra 1 yap ve beş saniye bekle.¦In the simulator set D2 to 0 to close the door, then to 1 and wait five seconds.»
---
const int «KAPI¦DOOR» = 2, BUZZER = 8;
const unsigned long «SINIR¦LIMIT» = 5000;  // «Kapı en çok bu kadar açık kalabilir, ms¦Longest time the door may stay open, ms»

bool «acik¦open» = false, «uyarildi¦warned» = false;
unsigned long «an¦since» = 0;
int «kez¦times» = 0;

void setup() {
  Serial.begin(115200);
  pinMode(«KAPI¦DOOR», INPUT_PULLUP);
  pinMode(BUZZER, OUTPUT);
}

void loop() {
  bool «simdi¦now» = digitalRead(«KAPI¦DOOR») == HIGH;
  unsigned long «gecen¦passed» = millis() - «an¦since»;

  if («simdi¦now» != «acik¦open» && «gecen¦passed» >= 50) {
    if («simdi¦now») {
      «kez¦times»++;
      Serial.print("«acildi¦opened»: ");
      Serial.println(«kez¦times»);
    } else {
      Serial.print("«kapandi, acik kaldigi sure (s)¦closed, was open for (s)»: ");
      Serial.println(«gecen¦passed» / 1000.0, 1);
    }
    «acik¦open» = «simdi¦now»;
    «uyarildi¦warned» = false;
    «an¦since» = millis();
    «gecen¦passed» = 0;
  }

  bool «uzun¦tooLong» = «acik¦open» && «gecen¦passed» >= «SINIR¦LIMIT»;
  if («uzun¦tooLong» && !«uyarildi¦warned») {
    Serial.println("«UYARI: kapi acik kaldi¦WARNING: the door was left open»");
    «uyarildi¦warned» = true;  // «Yazı bir kez, ses kapı kapanana kadar.¦The text once, the sound until the door is closed.»
  }
  digitalWrite(BUZZER, «uzun¦tooLong» && «gecen¦passed» % 1000 < 100);
}
