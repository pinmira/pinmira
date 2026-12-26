name: «Uc_Pinle_Sekiz_Dugme¦Eight_Buttons_Three_Pins»
title: «Üç pinle sekiz, on altı, yirmi dört düğme (74HC165)¦Eight, sixteen or twenty-four buttons on three pins (74HC165)»
cat: digital
parts: «74HC165 çipi, 8 düğme, 8 adet 10 kΩ direnç, 100 nF kondansatör¦74HC165 chip, 8 push buttons, 8 resistors of 10 kΩ, 100 nF capacitor»
wiring: «Çip: 16 → 5V, 8, 15 ve 10 → GND, 1 (SH/LD) → pin 5, 2 (CLK) → pin 4, 9 (QH) → pin 2. Girişler A-H = bacak 11, 12, 13, 14, 3, 4, 5, 6: her biri 10 kΩ → 5V ve düğme → GND; boşta giriş bırakma. 100 nF, 16 ile 8 arasına.¦Chip: 16 → 5V, 8, 15 and 10 → GND, 1 (SH/LD) → pin 5, 2 (CLK) → pin 4, 9 (QH) → pin 2. Inputs A-H = pins 11, 12, 13, 14, 3, 4, 5, 6: each with 10 kΩ → 5V and a button → GND; leave no input open. 100 nF between 16 and 8.»
about: «Çip sekiz girişi aynı anda fotoğraf gibi yakalar, sonra tek telden sırayla okutur. Her yeni çip sekiz düğme daha ekler ama yeni pin istemez. Hazır shiftIn() burada ilk düğmeyi kaçırır: o önce saat verir, oysa bu çipte ilk bit saatten önce hazırdır. Bu yüzden önce okuyup sonra saat veriyoruz.¦The chip catches eight inputs at the same moment, like a photo, and then hands them over one by one on a single wire. Every further chip adds eight buttons and no pin. The ready-made shiftIn() would miss the first button here: it gives a clock pulse first, but on this chip the first bit is there before any clock. So we read first and clock afterwards.»
try: «İkinci çipi zincirle: ilk çipin 10. bacağını (SER) GND'den ayır ve ikincinin QH ucuna bağla; ikincinin 10. bacağı GND'ye gider. Saat ve yükleme telleri ortaktır. CIP değerini 2 yap.¦Chain a second chip: take pin 10 (SER) of the first chip off GND and connect it to QH of the second; pin 10 of the second goes to GND. Both share the clock and load wires. Set CHIPS to 2.»
---
const int «YUKLE¦LOAD» = 5, «SAAT¦CLOCK» = 4, «VERI¦DATA» = 2;
const byte «CIP¦CHIPS» = 1;  // «En çok 4: sonuç 32 bitlik bir sayıya sığar.¦4 at most: the result fits into a 32-bit number.»

uint32_t «oku¦readAll»() {
  digitalWrite(«YUKLE¦LOAD», LOW);  // «Fotoğrafı çek.¦Take the photo.»
  delayMicroseconds(1);
  digitalWrite(«YUKLE¦LOAD», HIGH);
  uint32_t «bitler¦bits_» = 0;
  for (byte i = 0; i < 8 * «CIP¦CHIPS»; i++) {
    // «Basılı düğme GND'ye çeker: 1 sayılır. Her çip H'den A'ya doğru anlatır; i ^ 7 sırayı A'dan başlatır.¦A pressed button pulls to GND: counted as 1. Each chip reports from H down to A; i ^ 7 makes the order start at A.»
    if (digitalRead(«VERI¦DATA») == LOW) «bitler¦bits_» |= 1UL << (i ^ 7);
    digitalWrite(«SAAT¦CLOCK», HIGH);  // «Yükselen kenarda sıradaki bit gelir.¦The rising edge brings the next bit.»
    delayMicroseconds(1);
    digitalWrite(«SAAT¦CLOCK», LOW);
  }
  return «bitler¦bits_»;
}

void setup() {
  Serial.begin(115200);
  pinMode(«YUKLE¦LOAD», OUTPUT);
  pinMode(«SAAT¦CLOCK», OUTPUT);
  pinMode(«VERI¦DATA», INPUT);
  digitalWrite(«YUKLE¦LOAD», HIGH);
}

void loop() {
  static uint32_t «durum¦state» = 0, «onceki¦before» = 0;
  uint32_t «simdi¦now» = «oku¦readAll»();
  // «Titremeyi hepsi için birden siler: yalnız arka arkaya iki kez aynı okunan geçerlidir.¦Removes the bounce of all buttons at once: only what reads the same twice in a row counts.»
  if («simdi¦now» == «onceki¦before») {
    uint32_t «degisen¦changed» = «simdi¦now» ^ «durum¦state»;  // «XOR: yalnız değişenler 1 kalır.¦XOR: only those that changed stay 1.»
    «durum¦state» = «simdi¦now»;
    for (byte i = 0; «degisen¦changed»; i++, «degisen¦changed» >>= 1) {
      if (!(«degisen¦changed» & 1)) continue;
      Serial.print("«dugme¦button» ");
      Serial.print(i + 1);  // «1 = ilk çipin A girişi¦1 = input A of the first chip»
      Serial.println(«durum¦state» >> i & 1 ? " «basildi¦pressed»" : " «birakildi¦released»");
    }
  }
  «onceki¦before» = «simdi¦now»;
  delay(10);
}
