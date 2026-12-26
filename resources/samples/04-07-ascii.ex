name: «Karakter_Kodlari¦Character_Codes»
title: «ASCII tablosu ve kod görüntüleyici¦ASCII table and code viewer»
cat: serial
about: «Seri porttan harf değil sayı geçer; hangi sayının hangi harf olduğunu ASCII tablosu söyler. Program gönderdiğin her baytı onluk, onaltılık ve ikilik yazar; görünmeyen satır sonları da ortaya çıkar.¦The serial port carries numbers, not letters; the ASCII table says which number is which letter. The program shows every byte you send as decimal, hexadecimal and binary, even the line ends that you cannot see.»
try: «A ve a gönder: yalnız tek bit farklıdır. Sonra ş gönder: iki bayt gelir, çünkü ASCII'de olmayan harfler UTF-8 ile yazılır.¦Send A and a: only one bit differs. Then send é: two bytes arrive, because letters outside ASCII are written as UTF-8.»
---
void «satirBasi¦rowStart»(int «kod¦code») {
  Serial.print(«kod¦code», HEX);
  Serial.print(" | ");
}

void setup() {
  Serial.begin(115200);
  Serial.println("     0 1 2 3 4 5 6 7 8 9 A B C D E F");
  for (int c = 32; c < 127; c++) {  // «0-31 ve 127 görünmeyen denetim kodlarıdır.¦0 to 31 and 127 are control codes that cannot be seen.»
    if (c % 16 == 0) «satirBasi¦rowStart»(c);
    Serial.write(c);  // «write baytı gönderir, print(65) ise "65" yazar.¦write sends the byte, while print(65) writes "65".»
    Serial.print(' ');
    if (c % 16 == 15) Serial.println();
  }
  Serial.println();
}

void loop() {
  if (!Serial.available()) return;
  byte b = Serial.read();

  if (b >= 32 && b < 127) {
    Serial.write(b);
  } else if (b == '\n') {
    Serial.print("\\n");  // «Bir \ yazdırmak için iki tane gerekir.¦It takes two \ to print one.»
  } else if (b == '\r') {
    Serial.print("\\r");
  } else {
    Serial.print(b < 128 ? "«denetim¦control»" : "UTF-8");
  }
  Serial.print("\t");
  Serial.print(b);
  Serial.print("\t0x");
  if (b < 16) Serial.print('0');
  Serial.print(b, HEX);
  Serial.print("\t");
  for (int i = 7; i >= 0; i--) Serial.print(bitRead(b, i));  // «print(b, BIN) baştaki sıfırları yazmazdı.¦print(b, BIN) would leave out the zeros in front.»
  Serial.println();
}
