name: «Mors_Alfabesi¦Morse_Code»
title: «Yazıyı Mors koduna çevir (SOS)¦Turn text into Morse code (SOS)»
cat: basics
parts: «LED, 220 Ω direnç¦LED, 220 Ω resistor»
wiring: «Pin 13 → direnç → LED → GND. Uno'da bu pinin LED'i kart üstünde hazırdır.¦Pin 13 → resistor → LED → GND. An Uno already has an LED on this pin.»
about: «Harflerin karşılığı bir tabloda durur; program yalnız tabloya bakar. Bütün süreler tek bir birimin katıdır: nokta 1, çizgi 3, harf arası 3, sözcük arası 7.¦The code of each letter is in a table, so the program only looks it up. All times are multiples of one unit: dot 1, dash 3, between letters 3, between words 7.»
try: «MESAJ yerine kendi adını yaz (Türkçe harfsiz). BIRIM değerini 80 yap: dakikada yaklaşık 15 sözcük hızına çıkar.¦Put your own name into MESSAGE. Set UNIT to 80: that is about 15 words a minute.»
---
const int LED = 13;
const int «BIRIM¦UNIT» = 150;  // «Bir noktanın süresi, milisaniye¦Length of a dot in milliseconds»
const char «MESAJ¦MESSAGE»[] = "SOS";

const char *const «TABLO¦TABLE»[26] = {
  ".-", "-...", "-.-.", "-..", ".", "..-.", "--.", "....", "..", ".---", "-.-", ".-..", "--",  // A - M
  "-.", "---", ".--.", "--.-", ".-.", "...", "-", "..-", "...-", ".--", "-..-", "-.--", "--.."  // N - Z
};

void «isaret¦symbol»(char c) {
  digitalWrite(LED, HIGH);
  delay(c == '.' ? «BIRIM¦UNIT» : 3 * «BIRIM¦UNIT»);
  digitalWrite(LED, LOW);
  delay(«BIRIM¦UNIT»);
}

void setup() {
  Serial.begin(115200);
  pinMode(LED, OUTPUT);
}

void loop() {
  for (int i = 0; «MESAJ¦MESSAGE»[i] != 0; i++) {  // «Her metin 0 ile biter.¦Every text ends with a 0.»
    char c = toupper(«MESAJ¦MESSAGE»[i]);
    if (c >= 'A' && c <= 'Z') {
      const char *«kod¦code» = «TABLO¦TABLE»[c - 'A'];  // «'A' 0. sırada, 'B' 1. sırada...¦'A' is number 0, 'B' number 1...»
      for (int j = 0; «kod¦code»[j] != 0; j++) {
        Serial.print(«kod¦code»[j]);
        «isaret¦symbol»(«kod¦code»[j]);
      }
      Serial.print(' ');
      delay(2 * «BIRIM¦UNIT»);  // «Biri işaretin sonunda beklendi, toplam 3.¦One unit has passed after the symbol, 3 in total.»
    } else if (c == ' ') {
      Serial.print("/ ");
      delay(4 * «BIRIM¦UNIT»);  // «3 + 4 = 7¦3 + 4 = 7»
    }
  }
  Serial.println();
  delay(4 * «BIRIM¦UNIT»);
}
