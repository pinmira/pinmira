name: «LCD_Kendi_Sembolun¦LCD_Own_Symbol»
title: «LCD ekranda kendi sembolün¦Your own symbol on an LCD»
cat: display
boards: avr
lib: LiquidCrystal
parts: «16×2 LCD (HD44780), 10 kΩ potansiyometre, 220 Ω direnç; değer için ikinci bir potansiyometre¦16×2 LCD (HD44780), 10 kΩ potentiometer, 220 Ω resistor; a second potentiometer for the value»
wiring: «VSS, RW ve K → GND, VDD → 5V, 5V → 220 Ω → A. V0 → 10 kΩ'luk potansiyometrenin ortası, iki ucu 5V ve GND. RS → pin 12, E → 11, D4-D7 → 7, 6, 5, 4. İkinci potansiyometrenin ortası → A0¦VSS, RW and K → GND, VDD → 5V, 5V → 220 Ω → A. V0 → middle of the 10 kΩ potentiometer, its ends to 5V and GND. RS → pin 12, E → 11, D4 to D7 → 7, 6, 5, 4. Middle of the second potentiometer → A0»
about: «Ekran, kendi çizdiğin sekiz sembolü saklayabilir; her biri 5×8 noktadır. Burada bir pil çizilir; doluluk değişince yalnız desen yenilenir ve ekrandaki pil kendiliğinden değişir.¦The display can store eight symbols of your own, 5×8 dots each. This one draws a battery; when the charge changes, only its pattern is sent again and the battery on the screen changes by itself.»
try: «Bir kalp çiz: 01010, 11111, 11111, 01110, 00100. Ekran boşsa önce V0'daki potansiyometreyi çevir; kontrast ayarıdır.¦Draw a heart: 01010, 11111, 11111, 01110, 00100. If the screen looks empty, first turn the potentiometer at V0; it sets the contrast.»
---
#include <LiquidCrystal.h>

LiquidCrystal lcd(12, 11, 7, 6, 5, 4);  // RS, E, D4, D5, D6, D7
const byte «PIL¦BATTERY» = 0;           // «Sembol numarası, 0-7¦Number of the symbol, 0 to 7»
int «oncekiYuzde¦lastPercent» = -1, «oncekiDolu¦lastFilled» = -1;

// «Her satır 5 nokta. 0b11111 dolu satır, 0b10001 yalnız kenarlar. dolu: 0-5¦Each row has 5 dots. 0b11111 is a full row, 0b10001 only the edges. filled: 0 to 5»
void «pilCiz¦drawBattery»(int «dolu¦filled») {
  byte «desen¦pattern»[8];
  «desen¦pattern»[0] = 0b01110;
  «desen¦pattern»[1] = 0b11111;
  for (int i = 0; i < 5; i++) «desen¦pattern»[2 + i] = 5 - i <= «dolu¦filled» ? 0b11111 : 0b10001;
  «desen¦pattern»[7] = 0b11111;
  lcd.createChar(«PIL¦BATTERY», «desen¦pattern»);
}

void setup() {
  Serial.begin(115200);
  Serial.println("«Ekran cevap veremez; asagidaki yazi onda da gorunmeli¦A display cannot answer; it should show the same as below»");
  lcd.begin(16, 2);
  «pilCiz¦drawBattery»(0);
  lcd.setCursor(0, 0);
  lcd.write(«PIL¦BATTERY»);
  lcd.print(" «Pil¦Battery»");
}

void loop() {
  int «yuzde¦percent» = map(analogRead(A0), 0, 1023, 0, 100);
  int «dolu¦filled» = («yuzde¦percent» + 10) / 20;

  if («dolu¦filled» != «oncekiDolu¦lastFilled») «pilCiz¦drawBattery»(«oncekiDolu¦lastFilled» = «dolu¦filled»);
  if («yuzde¦percent» != «oncekiYuzde¦lastPercent») {
    «oncekiYuzde¦lastPercent» = «yuzde¦percent»;
    char «yazi¦text»[6];
    snprintf(«yazi¦text», sizeof(«yazi¦text»), "%3d%%", «yuzde¦percent»);
    // «Hep aynı genişlikte yazınca eskinin üstünü örter. Her seferinde clear() çağırsaydın ekran titrerdi.¦Always the same width, so it covers the old text. Calling clear() every time would make the screen flicker.»
    lcd.setCursor(12, 0);
    lcd.print(«yazi¦text»);
    Serial.println(«yazi¦text»);
  }
  delay(100);
}
