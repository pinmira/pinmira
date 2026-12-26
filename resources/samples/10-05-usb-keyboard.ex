name: «USB_Klavye¦USB_Keyboard»
title: «Kart klavye gibi davransın¦Let the board act as a keyboard»
cat: pico
boards: leonardo,pico
lib: Keyboard
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «Düğmeye basınca bilgisayara tuş gönderir. Program hataya düşerse durdurabilmek için yalnız düğmeyle ve en çok iki saniyede bir yazar.¦Sends keys to the computer when the button is pressed. It types only on a press and at most every two seconds, so you can always stop it.»
try: «Yazdırılan metni kendi sık kullandığın cümleyle değiştir. Türkçe klavyede bazı işaretler farklı çıkabilir.¦Replace the text with a sentence you often need. Some signs differ with other keyboard layouts.»
---
#include <Keyboard.h>

const int «DUGME¦BUTTON» = 2;

void setup() {
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Keyboard.begin();
}

void loop() {
  if (digitalRead(«DUGME¦BUTTON») == LOW) {
    Keyboard.println("«Merhaba, ben bir kartim.¦Hello, I am a board.»");
    delay(2000);
  }
}
