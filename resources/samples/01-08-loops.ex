name: «Donguler¦Loops»
title: «Döngüler: for, while ve sayı piramidi¦Loops: for, while and a number pyramid»
cat: basics
about: «Kaç tur döneceğini biliyorsan for, bir koşul bitene kadar döneceksen while kullan. Piramidin satırlarını iç içe for döngüleri yazar.¦Use for when you know the number of rounds, and while when it goes on until something happens. Nested for loops write the rows of the pyramid.»
try: «Monitörden 1-9 arası bir rakam gönder: piramit o kadar satır olur.¦Send a digit from 1 to 9 from the monitor: the pyramid gets that many rows.»
---
void «piramit¦pyramid»(int n) {
  for (int «satir¦row» = 1; «satir¦row» <= n; «satir¦row»++) {
    for (int i = 0; i < n - «satir¦row»; i++) Serial.print(' ');
    for (int i = 1; i <= «satir¦row»; i++) Serial.print(i);
    for (int i = «satir¦row» - 1; i >= 1; i--) Serial.print(i);
    Serial.println();
  }
}

// «Sayı çiftse yarısını al, tekse üç katına 1 ekle. Kaç adımda 1'e ineceği önceden belli değildir.¦Halve an even number; triple an odd one and add 1. How many steps lead to 1 is not known beforehand.»
int «adimSay¦countSteps»(unsigned long x) {
  int «adim¦steps» = 0;
  while (x != 1) {
    if (x % 2 == 0) x = x / 2;
    else x = 3 * x + 1;
    «adim¦steps»++;
  }
  return «adim¦steps»;
}

void setup() {
  Serial.begin(115200);
  «piramit¦pyramid»(5);
  Serial.print("27 -> 1: ");
  Serial.print(«adimSay¦countSteps»(27));
  Serial.println(" «adim¦steps»");
}

void loop() {
  if (Serial.available() == 0) return;
  char c = Serial.read();
  if (c < '1' || c > '9') return;
  int n = c - '0';
  «piramit¦pyramid»(n);
  Serial.print(n);
  Serial.print(" -> 1: ");
  Serial.print(«adimSay¦countSteps»(n));
  Serial.println(" «adim¦steps»");
}
