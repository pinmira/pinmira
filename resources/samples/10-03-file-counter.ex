name: «Dosyada_Sayac¦Counter_In_File»
title: «Dosya sistemi (LittleFS)¦File system (LittleFS)»
cat: network
boards: esp8266,esp32,pico
about: «Kartın Flash belleğinde bir dosya tutar ve her açılışta sayacı artırır. Kart seçeneklerinde dosya sistemi (FS) içeren bir düzen seçilmelidir.¦Keeps a file in the Flash of the board and counts every start. Choose a flash layout with a file system (FS) in the board options.»
try: «Projede data klasörü aç, içine bir metin dosyası koy ve “Karta yaz” ile gönder.¦Create a data folder in the project, put a text file into it and send it with “Write to board”.»
---
#include <LittleFS.h>

void setup() {
  Serial.begin(115200);
  delay(1500);
#ifdef ESP32
  bool «hazir¦ready» = LittleFS.begin(true);  // «İlk seferde biçimlendirir.¦Formats it the first time.»
#else
  bool «hazir¦ready» = LittleFS.begin();
#endif
  if (!«hazir¦ready») {
    Serial.println("«Dosya sistemi yok: kart seceneklerinden FS iceren bir duzen sec.¦No file system: choose a layout with FS in the board options.»");
    return;
  }
  int n = 0;
  File f = LittleFS.open("/«sayac¦counter».txt", "r");
  if (f) {
    n = f.parseInt();
    f.close();
  }
  f = LittleFS.open("/«sayac¦counter».txt", "w");
  f.print(++n);
  f.close();
  Serial.printf("«Bu kart %d kez acildi.¦This board has started %d times.»\n", n);
}

void loop() {}
