name: «LCD_Ince_Cubuk¦LCD_Fine_Bar»
title: «LCD'de 80 adımlı çubuk¦A bar with 80 steps on an LCD»
cat: display
boards: avr
lib: LiquidCrystal
parts: «16×2 LCD (HD44780), 2 adet 10 kΩ potansiyometre, 220 Ω direnç¦16×2 LCD (HD44780), 2 potentiometers of 10 kΩ, 220 Ω resistor»
wiring: «VSS, RW ve K → GND, VDD → 5V, 5V → 220 Ω → A, V0 → kontrast potansiyometresinin ortası. RS → pin 12, E → 11, D4-D7 → 7, 6, 5, 4. İkinci potansiyometrenin ortası → A0. İki potansiyometrenin uçları 5V ve GND¦VSS, RW and K → GND, VDD → 5V, 5V → 220 Ω → A, V0 → middle of the contrast potentiometer. RS → pin 12, E → 11, D4 to D7 → 7, 6, 5, 4. Middle of the second potentiometer → A0. Ends of both potentiometers to 5V and GND»
about: «16 kutuyla çubuk 16 adımda, yani kaba kaba ilerler. Her kutu 5 sütundur: 1, 2, 3, 4 ve 5 dolu sütunluk beş sembolle aynı satır 80 adıma çıkar. Yalnız değişen kutular yazılır.¦With 16 boxes, a bar moves in 16 coarse steps. Every box has 5 columns: with five symbols of 1, 2, 3, 4 and 5 filled columns the same line gets 80 steps. Only the boxes that changed are written.»
try: «Sembolleri tersine çevir (0b00001, 0b00011 ...) ve çubuğu sağdan sola büyüt.¦Mirror the symbols (0b00001, 0b00011 ...) and let the bar grow from right to left.»
---
#include <LiquidCrystal.h>

LiquidCrystal lcd(12, 11, 7, 6, 5, 4);  // RS, E, D4, D5, D6, D7
const int «KUTU¦BOXES» = 16, «SUTUN¦COLUMNS» = 5;

void setup() {
  Serial.begin(115200);
  Serial.println("«Ekran cevap veremez; asagidaki sayi onda da gorunmeli¦A display cannot answer; it should show the number below»");
  lcd.begin(16, 2);
  for (int k = 1; k <= «SUTUN¦COLUMNS»; k++) {  // «k. sembol: soldan k sütun dolu¦Symbol k: k columns filled from the left»
    byte «desen¦pattern»[8];
    memset(«desen¦pattern», 0b11111 << («SUTUN¦COLUMNS» - k) & 0b11111, 8);
    lcd.createChar(k, «desen¦pattern»);
  }
}

void «cubukCiz¦drawBar»(int «dolu¦filled») {  // «0-80 sütun¦0 to 80 columns»
  static byte «onceki¦last»[«KUTU¦BOXES»];    // «Ekranda duranlar; 0: boş¦What is on the screen; 0: empty»
  for (int i = 0; i < «KUTU¦BOXES»; i++) {
    byte «yeni¦next» = constrain(«dolu¦filled» - i * «SUTUN¦COLUMNS», 0, «SUTUN¦COLUMNS»);
    if («yeni¦next» == «onceki¦last»[i]) continue;
    «onceki¦last»[i] = «yeni¦next»;
    lcd.setCursor(i, 1);
    lcd.write(«yeni¦next» ? «yeni¦next» : ' ');
  }
}

void loop() {
  static int «oncekiDolu¦lastFilled» = -1;
  int x = analogRead(A0);
  int «dolu¦filled» = (x * (long)«KUTU¦BOXES» * «SUTUN¦COLUMNS» + 512) / 1023;
  «cubukCiz¦drawBar»(«dolu¦filled»);

  if («dolu¦filled» != «oncekiDolu¦lastFilled») {
    «oncekiDolu¦lastFilled» = «dolu¦filled»;
    char «yazi¦text»[17];
    snprintf(«yazi¦text», sizeof(«yazi¦text»), "A0 %4d   %2d/80", x, «dolu¦filled»);
    lcd.setCursor(0, 0);
    lcd.print(«yazi¦text»);
    Serial.println(«yazi¦text»);
  }
  delay(30);
}
