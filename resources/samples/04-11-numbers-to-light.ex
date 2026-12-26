name: «Sayilardan_Isiga¦Numbers_To_Light»
title: «Bilgisayardan üç sayı, bir renk¦Three numbers from the computer, one colour»
cat: serial
parts: «Ortak katotlu RGB LED, 3 adet 220 Ω direnç¦Common-cathode RGB LED, 3 resistors of 220 Ω»
wiring: «Pin 9, 10, 11 → direnç → kırmızı, yeşil, mavi; ortak uç → GND. Ortak anotlu LED'de ortak uç → 5V ve ORTAK_ANOT = true¦Pins 9, 10, 11 → resistor → red, green, blue; common pin → GND. With a common-anode LED: common pin → 5V and COMMON_ANODE = true»
about: «Virgülle ayrılmış üç sayıyı okur ve LED'in rengini yapar. Satırın tamamı doğru değilse hiçbiri uygulanmaz: yarım bir satır yüzünden renk ya da motor beklenmedik bir değere atlamaz.¦Reads three numbers separated by commas and sets the colour of the LED. If any part of the line is wrong, none of it is used: half a line can never make a colour or a motor jump to an unexpected value.»
try: «255,80,0 gönder. Sonra 255,80 ve 255,80,300 gönder: renk değişmez ve nedeni yazılır.¦Send 255,80,0. Then send 255,80 and 255,80,300: the colour stays and you see why.»
---
const int PIN[] = {9, 10, 11}, N = 3;
const bool «ORTAK_ANOT¦COMMON_ANODE» = false;

// «Satırda tam N sayı varsa hepsini doldurur ve nullptr döndürür; yoksa nedenini.¦Fills in all N numbers and returns nullptr if the line is right; otherwise it returns the reason.»
const char *«coz¦parse»(const char *p, int *«sonuc¦result») {
  for (int i = 0; i < N; i++) {
    char *«son¦end»;
    long x = strtol(p, &«son¦end», 10);
    if («son¦end» == p) return "«uc sayi gerekli¦three numbers needed»";
    if (x < 0 || x > 255) return "«sayilar 0 ile 255 arasinda olmali¦numbers must be from 0 to 255»";
    «sonuc¦result»[i] = x;
    p = «son¦end»;
    while (*p == ' ') p++;
    if (i < N - 1 && *p++ != ',') return "«sayilarin arasina virgul koy¦put a comma between the numbers»";
  }
  return *p ? "«ucten fazla deger var¦more than three values»" : nullptr;
}

void setup() {
  for (int p : PIN) {
    pinMode(p, OUTPUT);
    analogWrite(p, «ORTAK_ANOT¦COMMON_ANODE» ? 255 : 0);  // «İkisinde de: açılışta sönük¦Off at the start in either case»
  }
  Serial.begin(115200);
  Serial.println("«kirmizi,yesil,mavi gonder: 255,80,0¦send red,green,blue: 255,80,0»");
}

void loop() {
  static char «satir¦line»[24];
  static byte n = 0;
  static bool «uzun¦tooLong» = false;
  if (!Serial.available()) return;
  char c = Serial.read();
  if (c == '\r') return;
  if (c != '\n') {
    if (n < sizeof(«satir¦line») - 1) «satir¦line»[n++] = c;
    else «uzun¦tooLong» = true;
    return;
  }
  «satir¦line»[n] = 0;
  n = 0;

  int «yeni¦values»[N];  // «Önce buraya, hepsi doğruysa pinlere¦First in here, and to the pins only if all of them are right»
  const char *«neden¦reason» = «uzun¦tooLong» ? "«satir cok uzun¦line too long»" : «coz¦parse»(«satir¦line», «yeni¦values»);
  «uzun¦tooLong» = false;
  if («neden¦reason») {
    Serial.print("«olmadi¦refused»: ");
    Serial.println(«neden¦reason»);
  } else {
    for (int i = 0; i < N; i++) analogWrite(PIN[i], «ORTAK_ANOT¦COMMON_ANODE» ? 255 - «yeni¦values»[i] : «yeni¦values»[i]);  // «Ortak anotta pin LOW iken yanar.¦With a common anode the LED is lit while the pin is LOW.»
    Serial.println("«tamam¦ok»");
  }
}
