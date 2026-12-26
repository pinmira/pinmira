name: «LCD_Menu¦LCD_Menu»
title: «LCD ekranda kayan menü¦Scrolling menu on an LCD»
cat: display
lib: LiquidCrystal
parts: «16×2 LCD (HD44780), 10 kΩ potansiyometre, 220 Ω direnç, iki düğme¦16×2 LCD (HD44780), 10 kΩ potentiometer, 220 Ω resistor, two buttons»
wiring: «VSS, RW ve K → GND, VDD → 5V, 5V → 220 Ω → A, V0 → potansiyometrenin ortası (iki ucu 5V ve GND). RS → pin 12, E → 11, D4-D7 → 7, 6, 5, 4. Pin 2 ve pin 3 → düğme → GND¦VSS, RW and K → GND, VDD → 5V, 5V → 220 Ω → A, V0 → middle of the potentiometer (ends to 5V and GND). RS → pin 12, E → 11, D4 to D7 → 7, 6, 5, 4. Pin 2 and pin 3 → button → GND»
about: «Menü altı satır, ekran iki satırdır. Ekran, listenin üstünde kayan bir pencere gibidir: imleç pencereden çıkınca pencere bir satır kayar.¦The menu has six lines, the screen only two. The screen is a window that slides over the list: when the cursor leaves the window, the window moves by one line.»
try: «Tabloya yeni bir satır ekle. Başka hiçbir yeri değiştirmen gerekmez.¦Add a line to the table. Nothing else has to be changed.»
---
#include <LiquidCrystal.h>

struct «Satir¦Entry» {
  const char *«ad¦name»;
  int «deger¦value», «enCok¦maximum»;
};
«Satir¦Entry» menu[] = {
  {"«Isik¦Light»", 5, 10}, {"«Ses¦Sound»", 3, 10}, {"«Hiz¦Speed»", 1, 5}, {"«Kontrast¦Contrast»", 7, 15}, {"«Dil¦Language»", 0, 1}, {"«Uyku (dk)¦Sleep (min)»", 10, 60},
};
const int N = sizeof(menu) / sizeof(menu[0]), «SATIR¦ROWS» = 2;
const int «ILERI¦NEXT» = 2, «ARTIR¦RAISE» = 3;
LiquidCrystal lcd(12, 11, 7, 6, 5, 4);  // RS, E, D4, D5, D6, D7
int «secili¦selected» = 0, «ust¦top» = 0;

void «ciz¦draw»() {
  // «Seçili satır pencerede kalacak kadar kaydır, fazlasını değil.¦Slide just far enough to keep the selected line in the window.»
  if («secili¦selected» < «ust¦top») «ust¦top» = «secili¦selected»;
  if («secili¦selected» >= «ust¦top» + «SATIR¦ROWS») «ust¦top» = «secili¦selected» - «SATIR¦ROWS» + 1;

  for (int i = 0; i < «SATIR¦ROWS»; i++) {
    const «Satir¦Entry» &m = menu[«ust¦top» + i];
    char «yazi¦text»[24];
    snprintf(«yazi¦text», sizeof(«yazi¦text»), "%c%-12s%3d", «ust¦top» + i == «secili¦selected» ? '>' : ' ', m.«ad¦name», m.«deger¦value»);
    lcd.setCursor(0, i);
    lcd.print(«yazi¦text»);
    Serial.println(«yazi¦text»);
  }
  Serial.println();
}

// «Yalnız basıldığı anda doğru döner. 20 ms'de bir bakıldığı için sıçrama sayılmaz.¦True only at the moment of the press. Looking every 20 ms skips the bounce.»
bool «basildi¦pressed»(int pin, bool &«onceki¦before») {
  bool «simdi¦now» = digitalRead(pin) == LOW, «yeni¦fresh» = «simdi¦now» && !«onceki¦before»;
  «onceki¦before» = «simdi¦now»;
  return «yeni¦fresh»;
}

void setup() {
  pinMode(«ILERI¦NEXT», INPUT_PULLUP);
  pinMode(«ARTIR¦RAISE», INPUT_PULLUP);
  Serial.begin(115200);
  lcd.begin(16, 2);
  «ciz¦draw»();
}

void loop() {
  static bool «ileri¦next» = false, «artir¦change» = false;
  if («basildi¦pressed»(«ILERI¦NEXT», «ileri¦next»)) {
    «secili¦selected» = («secili¦selected» + 1) % N;
    «ciz¦draw»();
  }
  if («basildi¦pressed»(«ARTIR¦RAISE», «artir¦change»)) {
    «Satir¦Entry» &m = menu[«secili¦selected»];
    m.«deger¦value» = (m.«deger¦value» + 1) % (m.«enCok¦maximum» + 1);
    «ciz¦draw»();
  }
  delay(20);
}
