name: «Bellek_Dokumu¦Hex_Dump»
title: «Belleğin içine bak (hex dökümü)¦Look into the memory (hex dump)»
cat: serial
about: «Her değişken bellekte bir dizi bayttır. Döküm onları olduğu gibi gösterir: sayıların en küçük baytı önce gelir, metin 0 ile biter, kullanılmayan yerler de görünür. Haberleşme hatalarını ararken çok işe yarar.¦Every variable is a row of bytes in memory. The dump shows them as they are: the lowest byte of a number comes first, a text ends with 0, and unused space is visible too. Very handy when looking for errors in communication.»
try: «sayac 254'ten başlar: 255'ten sonra ilk bayt 0'a döner ve komşusu 1 olur. Dökümde kendi değişkenini de göster.¦The counter starts at 254: after 255 its first byte returns to 0 and the next one becomes 1. Dump a variable of your own as well.»
---
struct «Kayit¦Record» {
  char «ad¦name»[8];
  int16_t «derece¦degrees»;
  uint32_t «sayac¦counter»;
  float volt;
};
«Kayit¦Record» «kayit¦record» = {"«Ayse¦Anna»", -2, 254, 1.5};

void «dokum¦dump»(const void *«adres¦address», size_t «boy¦length») {
  const byte *p = (const byte *)«adres¦address»;
  char «yazi¦text»[6];
  for (size_t «satir¦row» = 0; «satir¦row» < «boy¦length»; «satir¦row» += 16) {
    snprintf(«yazi¦text», sizeof(«yazi¦text»), "%03X:", (unsigned int)(«satir¦row» & 0xFFF));
    Serial.print(«yazi¦text»);
    for (size_t i = «satir¦row»; i < «satir¦row» + 16; i++) {
      if (i < «boy¦length») snprintf(«yazi¦text», sizeof(«yazi¦text»), " %02X", p[i]);
      else strcpy(«yazi¦text», "   ");  // «Sağdaki sütun hizada kalsın.¦Keeps the right column in line.»
      Serial.print(«yazi¦text»);
    }
    Serial.print("  ");
    for (size_t i = «satir¦row»; i < «satir¦row» + 16 && i < «boy¦length»; i++) {
      Serial.print(p[i] >= 32 && p[i] < 127 ? (char)p[i] : '.');
    }
    Serial.println();
  }
}

void setup() {
  Serial.begin(115200);
  Serial.print("sizeof = ");  // «Uno'da 18; 32 bitlik kartlarda 20, çünkü sayac 4'ün katı bir yere hizalanır.¦18 on an Uno; 20 on 32-bit boards, where counter is moved to a multiple of 4.»
  Serial.println(sizeof(«kayit¦record»));
}

void loop() {
  «dokum¦dump»(&«kayit¦record», sizeof(«kayit¦record»));
  Serial.println();
  «kayit¦record».«sayac¦counter»++;
  delay(1500);
}
