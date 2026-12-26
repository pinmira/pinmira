name: «Tus_Takimi¦Keypad»
title: «Tuş takımı (satır ve sütun)¦Keypad (rows and columns)»
cat: display
parts: «4×4 tuş takımı¦4×4 keypad»
wiring: «Satırlar → pin 2-5, sütunlar → pin 6-9¦Rows → pins 2 to 5, columns → pins 6 to 9»
about: «16 tuş yalnız 8 pinle okunur: satırlar sırayla 0'a çekilir ve hangi sütunun 0 olduğuna bakılır.¦Reads 16 keys with 8 pins: each row is set to 0 in turn, then the columns tell which key is pressed.»
try: «Dört haneli bir şifre denetimi ekle.¦Add a check for a four-digit code.»
---
const byte «SATIR¦ROW»[] = {2, 3, 4, 5}, «SUTUN¦COLUMN»[] = {6, 7, 8, 9};
const char «TUS¦KEYS»[4][5] = {"123A", "456B", "789C", "*0#D"};
char «onceki¦last» = 0;

void setup() {
  Serial.begin(115200);
  for (byte p : «SATIR¦ROW») pinMode(p, INPUT);
  for (byte p : «SUTUN¦COLUMN») pinMode(p, INPUT_PULLUP);
}

char «tara¦scan»() {
  char «bulunan¦found» = 0;
  for (int r = 0; r < 4; r++) {
    pinMode(«SATIR¦ROW»[r], OUTPUT);
    digitalWrite(«SATIR¦ROW»[r], LOW);
    delayMicroseconds(5);
    for (int c = 0; c < 4; c++)
      if (digitalRead(«SUTUN¦COLUMN»[c]) == LOW) «bulunan¦found» = «TUS¦KEYS»[r][c];
    pinMode(«SATIR¦ROW»[r], INPUT);  // «Boşta bırak; iki tuş kısa devre yapmasın.¦Let go, so two keys cannot short the pins.»
  }
  return «bulunan¦found»;
}

void loop() {
  char «tus¦key» = «tara¦scan»();
  if («tus¦key» && «tus¦key» != «onceki¦last») Serial.println(«tus¦key»);
  «onceki¦last» = «tus¦key»;
  delay(20);
}
