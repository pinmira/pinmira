name: «Seri_Menu¦Serial_Menu»
title: «Alt menülü ayar menüsü¦Settings menu with a submenu»
cat: serial
parts: «LED, 220 Ω direnç¦LED, 220 Ω resistor»
wiring: «Pin 13 → direnç → LED → GND (Uno'da kart üstünde hazır)¦Pin 13 → resistor → LED → GND (already on an Uno)»
about: «Menü koda değil tabloya yazılır: her satır ya bir iş yapar ya da başka bir menü açar. Yeni bir satır eklemek için menüyü çizen ve tuşu okuyan koda hiç dokunulmaz.¦The menu is written as a table and not as code: each line either does a job or opens another menu. To add a line you never touch the code that draws the menu and reads the key.»
try: «Monitörden 2, sonra 3 gönder: LED hızlanır ve menü açıkken de yanıp söner. Sonra HIZ_SATIR tablosuna kendi satırını ekle.¦Send 2 and then 3 from the monitor: the LED gets faster and keeps blinking while the menu is open. Then add a line of your own to SPEED_LINES.»
---
const int LED = 13;
bool «acik¦on» = true;
unsigned int «sure¦period» = 500;

struct Menu;
struct «Satir¦Line» {
  const char *«ad¦name»;
  void (*«is¦job»)();  // «Yapılacak iş ya da nullptr¦A job to do, or nullptr»
  const Menu *«alt¦sub»;  // «Açılacak menü ya da nullptr¦A menu to open, or nullptr»
};
struct Menu {
  const char *«baslik¦title»;
  const «Satir¦Line» *«satirlar¦lines»;
  byte «sayi¦count»;
};

void «acKapat¦toggle»() { «acik¦on» = !«acik¦on»; }
void «yavas¦slow»() { «sure¦period» = 1000; }
void «orta¦medium»() { «sure¦period» = 500; }
void «hizli¦fast»() { «sure¦period» = 100; }
void «durum¦status»() {
  Serial.print("LED ");
  Serial.print(«acik¦on» ? "«acik¦on»" : "«kapali¦off»");
  Serial.print(", ");
  Serial.print(«sure¦period»);
  Serial.println(" ms");
}

const «Satir¦Line» «HIZ_SATIR¦SPEED_LINES»[] = {
  {"«Yavas¦Slow»", «yavas¦slow», nullptr},
  {"«Orta¦Medium»", «orta¦medium», nullptr},
  {"«Hizli¦Fast»", «hizli¦fast», nullptr}
};
const Menu «HIZ_MENU¦SPEED_MENU» = {"«HIZ¦SPEED»", «HIZ_SATIR¦SPEED_LINES», sizeof(«HIZ_SATIR¦SPEED_LINES») / sizeof(«Satir¦Line»)};
const «Satir¦Line» «ANA_SATIR¦MAIN_LINES»[] = {
  {"«LED ac/kapat¦LED on/off»", «acKapat¦toggle», nullptr},
  {"«Hiz >¦Speed >»", nullptr, &«HIZ_MENU¦SPEED_MENU»},
  {"«Durum¦Status»", «durum¦status», nullptr}
};
const Menu «ANA_MENU¦MAIN_MENU» = {"«ANA MENU¦MAIN MENU»", «ANA_SATIR¦MAIN_LINES», sizeof(«ANA_SATIR¦MAIN_LINES») / sizeof(«Satir¦Line»)};

const Menu *menu = &«ANA_MENU¦MAIN_MENU»;

void «goster¦show»() {
  Serial.println();
  Serial.println(menu->«baslik¦title»);
  for (byte i = 0; i < menu->«sayi¦count»; i++) {
    Serial.print(i + 1);
    Serial.print("  ");
    Serial.println(menu->«satirlar¦lines»[i].«ad¦name»);
  }
  if (menu != &«ANA_MENU¦MAIN_MENU») Serial.println("0  «Geri¦Back»");
}

void «sec¦choose»(char c) {
  int i = c - '1';
  if (c == '0') {
    menu = &«ANA_MENU¦MAIN_MENU»;
  } else if (i < 0 || i >= menu->«sayi¦count») {
    Serial.println("«Boyle bir secenek yok.¦There is no such choice.»");
    return;
  } else if (menu->«satirlar¦lines»[i].«alt¦sub») {
    menu = menu->«satirlar¦lines»[i].«alt¦sub»;
  } else {
    menu->«satirlar¦lines»[i].«is¦job»();
    menu = &«ANA_MENU¦MAIN_MENU»;
  }
  «goster¦show»();
}

void setup() {
  Serial.begin(115200);
  pinMode(LED, OUTPUT);
  «goster¦show»();
}

void loop() {
  digitalWrite(LED, «acik¦on» && millis() / «sure¦period» % 2);
  if (Serial.available()) {
    char c = Serial.read();
    if (c > ' ') «sec¦choose»(c);  // «Boşluk ve satır sonlarını atla.¦Skip spaces and line ends.»
  }
}
