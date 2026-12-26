name: «Karar_Verme¦Decisions»
title: «Karar verme: if, while, switch¦Decisions: if, while, switch»
cat: basics
about: «Monitörden gelen harfe göre farklı iş yapar. switch, tek bir değerin birçok hâlini ayırmanın düzenli yoludur.¦Does different things depending on the letter you send. switch is a tidy way to tell many values apart.»
try: «Monitörden y, s ve 3 gönder. Sonra kendi harfin için yeni bir case ekle.¦Send o, f and 3 from the monitor. Then add a case for a letter of your own.»
---
void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.println("«y: yak, s: sondur, 1-9: o kadar kez yanip son¦o: on, f: off, 1-9: blink that often»");
}

void «yanip_son¦blink»(int «kac¦times») {
  while («kac¦times» > 0) {
    digitalWrite(LED_BUILTIN, HIGH);
    delay(150);
    digitalWrite(LED_BUILTIN, LOW);
    delay(150);
    «kac¦times»--;
  }
}

void loop() {
  if (Serial.available() == 0) return;  // «Gelen bir şey yok.¦Nothing has arrived.»
  char c = Serial.read();
  switch (c) {
    case '«y¦o»':
      digitalWrite(LED_BUILTIN, HIGH);
      break;
    case '«s¦f»':
      digitalWrite(LED_BUILTIN, LOW);
      break;
    case '1' ... '9':
      «yanip_son¦blink»(c - '0');  // «'3' karakterinden 3 sayısı¦from the character '3' to the number 3»
      break;
    case '\r':
    case '\n':
      break;
    default:
      Serial.print("«Bilinmeyen: ¦Unknown: »");
      Serial.println(c);
  }
}
