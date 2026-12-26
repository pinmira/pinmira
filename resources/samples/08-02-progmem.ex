name: «Metni_Flashta_Tut¦Text_In_Flash»
title: «RAM'den tasarruf: metni Flash'ta tut¦Save RAM: keep text in Flash»
cat: memory
boards: avr
about: «AVR kartlarda sabit metinler açılışta RAM'e kopyalanır. F() ve PROGMEM onları Flash'ta bırakır.¦On AVR boards, constant text is copied to RAM at the start. F() and PROGMEM leave it in Flash.»
try: «F( ) sarmalını kaldır, yeniden derle ve Flash / RAM panelinde RAM'in ne kadar arttığına bak.¦Remove F( ), build again and see in the Flash / RAM panel how much RAM it takes.»
---
const int «TABLO¦TABLE»[] PROGMEM = {0, 17, 34, 50, 64, 77, 87, 94, 98, 100};  // sin × 100

void setup() {
  Serial.begin(115200);
  Serial.println(F("«Bu uzun metin RAM'de hic yer tutmaz, dogrudan Flash'tan yazilir.¦This long text takes no RAM at all; it is printed straight from Flash.»"));
  for (byte i = 0; i < sizeof(«TABLO¦TABLE») / sizeof(int); i++) {
    Serial.print(i * 10);
    Serial.print(F("° "));
    Serial.println((int)pgm_read_word(&«TABLO¦TABLE»[i]));  // «Flash'tan okumak özel komut ister.¦Reading from Flash needs a special command.»
  }
}

void loop() {}
