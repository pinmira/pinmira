name: «Sayinin_Ici¦Inside_a_Number»
title: «Bir sayının içi: bitler ve float¦Inside a number: bits and float»
cat: math
about: «float bir sayıyı “tam sayı × 2'nin kuvveti” olarak saklar. 0,5 tam tutulur, ama 0,1 bu biçime sığmaz ve en yakın komşusu saklanır. İki float'ı == ile karşılaştırmanın neden yanılttığını burada görürsün.¦A float stores a number as “whole number × a power of 2”. 0.5 fits exactly, but 0.1 does not, so its nearest neighbour is stored. Here you see why comparing two floats with == can fool you.»
try: «Şunları gönder: 0.5, 0.1, 3, -1, 16777217. Sonuncusu bir float için fazla uzundur ve 16777216 olur.¦Send these: 0.5, 0.1, 3, -1, 16777217. The last one is too long for a float and turns into 16777216.»
---
void «bitYaz¦printBits»(uint32_t x, int «ilk¦from», int «son¦to») {  // «Soldan sağa; 31 en büyük bittir.¦Left to right; bit 31 is the largest.»
  for (int i = «ilk¦from»; i >= «son¦to»; i--) Serial.print((char)('0' + (x >> i & 1)));
}

void «onaltilik¦printHex»(uint32_t x) {
  char s[12];
  snprintf(s, sizeof(s), "0x%04X%04X", (unsigned)(x >> 16), (unsigned)(x & 0xFFFF));
  Serial.print(s);
}

void «tamSayiGoster¦showInteger»(int32_t n) {
  Serial.print("«tam sayi¦integer»  ");
  «onaltilik¦printHex»(n);
  Serial.print("  ");
  for (int i = 31; i > 0; i -= 8) {
    «bitYaz¦printBits»(n, i, i - 7);
    Serial.print(' ');
  }
  Serial.println();
}

void «floatGoster¦showFloat»(float f) {
  uint32_t b;
  memcpy(&b, &f, 4);  // «Aynı dört bayta sayı değil, bit olarak bak.¦Look at the same four bytes as bits, not as a number.»
  Serial.print("float      ");
  «onaltilik¦printHex»(b);
  Serial.print("  ");
  «bitYaz¦printBits»(b, 31, 31);  // «İşaret¦Sign»
  Serial.print(' ');
  «bitYaz¦printBits»(b, 30, 23);  // «2'nin kuvveti, 127 eklenmiş hâlde¦The power of 2, with 127 added»
  Serial.print(' ');
  «bitYaz¦printBits»(b, 22, 0);   // «Sayının kendisi; baştaki 1 hep vardır ve yazılmaz.¦The number itself; the leading 1 is always there and is left out.»
  Serial.println();

  int «us¦power» = b >> 23 & 0xFF;
  uint32_t m = b & 0x7FFFFF;
  if («us¦power» == 255) {
    Serial.println(m ? "           = NaN" : "           = «sonsuz¦infinity»");
    return;
  }
  if («us¦power») m |= 0x800000;
  else «us¦power» = 1;
  «us¦power» -= 127 + 23;
  while (m && !(m & 1)) {  // «Kısalt: 8 × 2^-4 yerine 1 × 2^-1¦Shorten it: 1 × 2^-1 instead of 8 × 2^-4»
    m >>= 1;
    «us¦power»++;
  }
  Serial.print("           = ");
  if (b >> 31) Serial.print('-');
  Serial.print(m);
  if (m) {
    Serial.print(" x 2^");
    Serial.print(«us¦power»);
  }
  Serial.println();
}

void «goster¦show»(const char *s) {
  Serial.print("\n> ");
  Serial.println(s);
  char *«son¦end»;
  long n = strtol(s, &«son¦end», 10);
  if («son¦end» != s && *«son¦end» == 0) «tamSayiGoster¦showInteger»(n);  // «Noktası olmayan sayı¦A number without a point»
  «floatGoster¦showFloat»(atof(s));
}

void setup() {
  Serial.begin(115200);
  Serial.setTimeout(50);
  «goster¦show»("0.5");
  «goster¦show»("0.1");
  float t = 0;
  for (int i = 0; i < 10; i++) t += 0.1;
  Serial.println(t == 1.0f ? "\n10 x 0.1 == 1" : "\n10 x 0.1 != 1");
}

void loop() {
  if (!Serial.available()) return;
  char «satir¦line»[20];
  byte n = Serial.readBytesUntil('\n', «satir¦line», sizeof(«satir¦line») - 1);
  if (n && «satir¦line»[n - 1] == '\r') n--;
  «satir¦line»[n] = 0;
  if (isDigit(«satir¦line»[0]) || «satir¦line»[0] == '-') «goster¦show»(«satir¦line»);
}
