name: «Komut_Satiri¦Command_Line»
title: «Karta komut gönder¦Send commands to the board»
cat: serial
about: «Monitörden yazılan satırı sözcüklere böler ve komuta göre iş yapar. Beklemeden okuduğu için program durmaz.¦Splits a line from the monitor into words and acts on the command. It never waits, so the program does not stop.»
try: «Şunları gönder: led 1, topla 12 30, yardim. Sonra kendi komutunu ekle.¦Send: led 1, add 12 30, help. Then add a command of your own.»
---
char «satir¦line»[40];
byte «uzunluk¦length» = 0;

void «calistir¦run»(char *s) {
  char *«komut¦command» = strtok(s, " ");
  if (!«komut¦command») return;
  if (!strcmp(«komut¦command», "led")) {
    char *p = strtok(NULL, " ");
    digitalWrite(LED_BUILTIN, p && atoi(p) ? HIGH : LOW);
    Serial.println("«tamam¦ok»");
  } else if (!strcmp(«komut¦command», "«topla¦add»")) {
    long «toplam¦sum» = 0;
    while (char *p = strtok(NULL, " ")) «toplam¦sum» += atol(p);
    Serial.println(«toplam¦sum»);
  } else {
    Serial.println("led 0|1, «topla sayi sayi...¦add number number...»");
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\r') continue;
    if (c == '\n') {
      «satir¦line»[«uzunluk¦length»] = 0;
      «calistir¦run»(«satir¦line»);
      «uzunluk¦length» = 0;
    } else if («uzunluk¦length» < sizeof(«satir¦line») - 1) {  // «Uzun satır belleği taşırmaz.¦A long line cannot run over the memory.»
      «satir¦line»[«uzunluk¦length»++] = c;
    }
  }
}
