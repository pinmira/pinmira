name: «Isik_Teremini¦Light_Theremin»
title: «Işık teremini: elinin gölgesiyle çal¦Light theremin: play it with the shadow of your hand»
cat: projects
parts: «Işık direnci (LDR), 10 kΩ direnç, pasif buzzer, 220 Ω direnç¦Light-dependent resistor (LDR), 10 kΩ resistor, passive buzzer, 220 Ω resistor»
wiring: «5V → LDR → A0, A0 → 10 kΩ → GND. Pin 4 → 220 Ω → buzzer → GND¦5V → LDR → A0, A0 → 10 kΩ → GND. Pin 4 → 220 Ω → buzzer → GND»
about: «Işığı doğrudan frekansa çevirmek siren gibi ses çıkarır. Program okumayı beş sesli (pentatonik) dizinin en yakın notasına yuvarlar; bu dizide yanlış nota yoktur, ne çalsan uyumludur. Nota ancak el bir sonrakine yeterince yaklaşınca değişir, yoksa sınırda titreyip dururdu.¦Turning light straight into a frequency sounds like a siren. The program rounds the reading to the nearest note of a five-note (pentatonic) scale; it has no wrong notes, so whatever you play fits. The note only changes once the hand is clearly nearer to the next one, or it would tremble at the border.»
try: «Açılıştaki beş saniyede elini algılayıcıya bir kapat bir aç: çalgı odanın ışığını öğrenir. Sonra DIZI satırını {0, 2, 4, 5, 7, 9, 11} yap: bildiğin do majör dizisi çalar, yanlış nota basmak da mümkün olur.¦During the first five seconds cover and uncover the sensor with your hand: the instrument learns the light of the room. Then set SCALE to {0, 2, 4, 5, 7, 9, 11}: you get the plain C major scale, and wrong notes become possible.»
---
const int BUZZER = 4;
const byte «DIZI¦SCALE»[] = {0, 2, 4, 7, 9};  // «Do'dan kaç yarım ses yukarıda: do, re, mi, sol, la¦Semitones above C: C, D, E, G, A»
const int «OKTAV¦OCTAVES» = 2, «ADET¦COUNT» = sizeof(«DIZI¦SCALE») * «OKTAV¦OCTAVES»;

int «enAz¦lowest» = 1023, «enCok¦highest» = 0;

int «isik¦light»() {  // «16 okumanın ortalaması lambanın kırpışmasını azaltır.¦The mean of 16 readings reduces the flicker of a lamp.»
  long t = 0;
  for (byte i = 0; i < 16; i++) t += analogRead(A0);
  return t / 16;
}

int «frekans¦frequency»(int «sira¦index») {
  int «yarimSes¦semitones» = «sira¦index» / (int)sizeof(«DIZI¦SCALE») * 12 + «DIZI¦SCALE»[«sira¦index» % (int)sizeof(«DIZI¦SCALE»)];
  return 262 * pow(2, «yarimSes¦semitones» / 12.0) + 0.5;  // «262 Hz = do; 12 yarım ses frekansı ikiye katlar.¦262 Hz = C; 12 semitones double the frequency.»
}

void setup() {
  Serial.begin(115200);
  pinMode(BUZZER, OUTPUT);
  Serial.println("«Elini 5 saniye boyunca yaklastir ve uzaklastir¦Move your hand near and away for 5 seconds»");
  for (unsigned long «bas¦start» = millis(); millis() - «bas¦start» < 5000;) {
    int x = «isik¦light»();
    «enAz¦lowest» = min(«enAz¦lowest», x);
    «enCok¦highest» = max(«enCok¦highest», x);
    delay(1);  // «Hiç beklemeyen bir döngüde ESP8266 üç saniye sonra kendini yeniden başlatır.¦In a loop without any pause an ESP8266 restarts itself after three seconds.»
  }
  if («enCok¦highest» - «enAz¦lowest» < 50) {  // «Hiçbir şey değişmediyse tam aralıkla çal.¦If nothing changed, play with the full range.»
    «enAz¦lowest» = 0;
    «enCok¦highest» = 1023;
  }
}

void loop() {
  static float «nota¦note» = -1;
  // «0 ile ADET arası, kesirli. En karanlıkta ses kesilir.¦From 0 to COUNT, with a fraction. The darkest part is silence.»
  float «yer¦place» = («isik¦light»() - «enAz¦lowest») * («ADET¦COUNT» + 1.0) / («enCok¦highest» - «enAz¦lowest» + 1) - 1;
  «yer¦place» = constrain(«yer¦place», -1.0, «ADET¦COUNT» - 0.01);

  // «Notanın ortası + 0,5'tir; ondan 0,65 uzaklaşmadan değişme. 0,5 sınırın tam kendisi olurdu.¦The middle of a note is at + 0.5; do not change before 0.65 away from it. 0.5 would be the border itself.»
  if (fabs(«yer¦place» - («nota¦note» + 0.5)) > 0.65) {
    «nota¦note» = floor(«yer¦place»);
    if («nota¦note» < 0) {
      noTone(BUZZER);
      Serial.println("-");
    } else {
      int f = «frekans¦frequency»(«nota¦note»);
      tone(BUZZER, f);
      Serial.print(f);
      Serial.println(" Hz");
    }
  }
  delay(5);
}
