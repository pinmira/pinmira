name: «Kisayol_Kutusu¦Shortcut_Box»
title: «Kısayol tuşları ve joystickle fare¦Shortcut keys and a joystick mouse»
cat: projects
boards: leonardo, pico, samd, renesas_uno
lib: Keyboard, Mouse
parts: «Joystick modülü, 3 düğme¦Joystick module, 3 push buttons»
wiring: «Joystick: + → 5V (3,3 V'luk kartta 3.3V), GND → GND, VRx → A0, VRy → A1, SW → pin 5. Pin 2, 3 ve 4 → birer düğme → GND¦Joystick: + → 5V (3.3V on a 3.3 V board), GND → GND, VRx → A0, VRy → A1, SW → pin 5. Pins 2, 3 and 4 → one button each → GND»
about: «Kart bilgisayara hem klavye hem fare olarak görünür. Ctrl+C gibi bir birleşimde önce Ctrl basılır, sonra harf, en sonunda hepsi bırakılır; bırakılmayan bir tuş bilgisayarda basılı kalır. İlk düğme her şeyi açıp kapatan ana şalterdir: böyle bir kart açılışta hep kapalı başlamalı ve kolayca durdurulabilmelidir.¦The computer sees the board as a keyboard and a mouse at once. For a combination such as Ctrl+C, Ctrl goes down first, then the letter, and in the end all are released; a key that is not released stays down on the computer. The first button is a master switch: such a board must always start switched off and be easy to stop.»
try: «Kopyala ve yapıştır yerine kendi kısayolunu koy: ekranı kilitlemek için KEY_LEFT_GUI ve 'l'. Sonra HIZ değerini büyüt ve küçük hareketlerin hâlâ ince kaldığını gör.¦Put your own shortcut in place of copy and paste: KEY_LEFT_GUI and 'l' lock the screen. Then raise TOP_SPEED and see that small movements stay fine.»
---
#include <Keyboard.h>
#include <Mouse.h>

const int «SALTER¦MASTER» = 2, «KOPYALA¦COPY» = 3, «YAPISTIR¦PASTE» = 4, «TIKLA¦CLICK» = 5;
const uint8_t «KOMUT_TUSU¦COMMAND_KEY» = KEY_LEFT_CTRL;  // «Mac'te KEY_LEFT_GUI¦KEY_LEFT_GUI on a Mac»
const float «HIZ¦TOP_SPEED» = 12;  // «Sonuna kadar itince her 10 ms'de kaç nokta¦Dots per 10 ms when pushed all the way»

int «ortaX¦centreX», «ortaY¦centreY»;
bool «acik¦enabled» = false;

struct «Dugme¦Button» {
  int pin;
  bool «basili¦down»;
  unsigned long «an¦since»;
  bool «degisti¦changed»() {
    bool «simdi¦now» = digitalRead(pin) == LOW;
    if («simdi¦now» == «basili¦down» || millis() - «an¦since» < 20) return false;  // «Titreme bir kez bile iki tıklama saydırmasın.¦Bounce must never count as two clicks.»
    «basili¦down» = «simdi¦now»;
    «an¦since» = millis();
    return true;
  }
};
«Dugme¦Button» «salter¦master» = {«SALTER¦MASTER», false, 0}, «kopyala¦copy» = {«KOPYALA¦COPY», false, 0}, «yapistir¦paste» = {«YAPISTIR¦PASTE», false, 0}, «tikla¦click» = {«TIKLA¦CLICK», false, 0};

void «kisayol¦shortcut»(uint8_t «yardimci¦modifier», uint8_t «tus¦key») {
  Keyboard.press(«yardimci¦modifier»);
  Keyboard.press(«tus¦key»);
  delay(20);  // «Bazı programlar daha kısa basışı kaçırır.¦Some programs miss a shorter press.»
  Keyboard.releaseAll();
}

// «Ortadaki ölü bölge joystickin titremesini yutar. Karesi alınınca küçük itişler ince, büyükler hızlı olur.¦The dead zone in the middle hides the trembling of the joystick. Squaring makes small pushes fine and big ones fast.»
int «adim¦step»(int «okuma¦reading», int «orta¦centre», float &«kalan¦rest») {
  float x = («okuma¦reading» - «orta¦centre») / 512.0;
  if (fabs(x) < 0.08) return 0;
  «kalan¦rest» += x * fabs(x) * «HIZ¦TOP_SPEED»;
  int «tam¦whole» = constrain((int)«kalan¦rest», -127, 127);
  «kalan¦rest» -= «tam¦whole»;  // «Bir noktadan küçük hareketler birikir, kaybolmaz.¦Movements of less than one dot add up instead of getting lost.»
  return «tam¦whole»;
}

void «kapat¦disable»() {
  «acik¦enabled» = false;
  Keyboard.releaseAll();
  Mouse.release(MOUSE_LEFT);
}

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  for (int p = «SALTER¦MASTER»; p <= «TIKLA¦CLICK»; p++) pinMode(p, INPUT_PULLUP);
  «ortaX¦centreX» = analogRead(A0);  // «Açılışta joysticke dokunma: ortası böyle öğrenilir.¦Do not touch the joystick at the start: this is how its centre is learned.»
  «ortaY¦centreY» = analogRead(A1);
  Keyboard.begin();
  Mouse.begin();
}

void loop() {
  if («salter¦master».«degisti¦changed»() && «salter¦master».«basili¦down») {
    if («acik¦enabled») «kapat¦disable»();
    else «acik¦enabled» = true;
    digitalWrite(LED_BUILTIN, «acik¦enabled» ? HIGH : LOW);
  }
  bool k = «kopyala¦copy».«degisti¦changed»(), y = «yapistir¦paste».«degisti¦changed»(), t = «tikla¦click».«degisti¦changed»();
  if («acik¦enabled») {
    if (k && «kopyala¦copy».«basili¦down») «kisayol¦shortcut»(«KOMUT_TUSU¦COMMAND_KEY», 'c');
    if (y && «yapistir¦paste».«basili¦down») «kisayol¦shortcut»(«KOMUT_TUSU¦COMMAND_KEY», 'v');
    if (t) {  // «Basma ve bırakma ayrı yollanır: böylece sürüklemek de çalışır.¦Press and release are sent separately, so dragging works, too.»
      if («tikla¦click».«basili¦down») Mouse.press(MOUSE_LEFT);
      else Mouse.release(MOUSE_LEFT);
    }
    static float «kalanX¦restX» = 0, «kalanY¦restY» = 0;
    int dx = «adim¦step»(analogRead(A0), «ortaX¦centreX», «kalanX¦restX»), dy = «adim¦step»(analogRead(A1), «ortaY¦centreY», «kalanY¦restY»);
    if (dx || dy) Mouse.move(dx, dy);
  }
  delay(10);
}
