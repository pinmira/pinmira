name: «MIDI_Klavye¦MIDI_Keyboard»
title: «MIDI klavye: düğmelerin notaları çalsın¦MIDI keyboard: let your buttons play the notes»
cat: serial
boards: avr
lib: MIDIUSB
parts: «4 düğme, 10 kΩ potansiyometre; Uno ve Mega için 5 pinli DIN soketi, 2 adet 220 Ω direnç; ses çıkaran bir MIDI aygıtı ya da bilgisayar¦4 push buttons, 10 kΩ potentiometer; for an Uno or Mega a 5-pin DIN socket and 2 resistors of 220 Ω; a MIDI instrument or a computer to make the sound»
wiring: «Pin 2, 3, 4, 5 → birer düğme → GND. Potansiyometre: orta ucu → A0, yan uçları → 5V ve GND. DIN soketi: 5 numaralı uç → 220 Ω → pin 8, 4 numaralı uç → 220 Ω → 5V, 2 numaralı uç → GND. Leonardo ve Micro'da soket gerekmez, USB kablosu yeter.¦Pins 2, 3, 4, 5 → one button each → GND. Potentiometer: middle pin → A0, outer pins → 5V and GND. DIN socket: contact 5 → 220 Ω → pin 8, contact 4 → 220 Ω → 5V, contact 2 → GND. A Leonardo or Micro needs no socket, only the USB cable.»
about: «MIDI ses taşımaz, yalnız “şu notaya şu güçle basıldı” ve “bırakıldı” der; sesi karşıdaki aygıt üretir. Bir nota, bırakıldığı söylenene kadar çalar. Bu yüzden her düğmenin hangi notayı başlattığı saklanır: tuş basılıyken oktav değişse bile doğru nota susar.¦MIDI carries no sound; it only says “this note was pressed, this hard” and “released”, and the instrument at the other end makes the sound. A note plays until somebody says it was released. So the program remembers which note each button has started: even if the octave changes while a key is down, the right note stops.»
try: «Leonardo'yu bilgisayara tak ve tarayıcıda bir “online MIDI piano” sayfası aç. Bir tuşu basılı tutarken potansiyometreyi çevir. Sonra susturma satırında calan[i] yerine nota(i) yaz ve takılı kalan sesi duy.¦Plug in a Leonardo and open an “online MIDI piano” page in the browser. Turn the potentiometer while you hold a key. Then write note(i) instead of playing[i] in the line that stops the sound, and hear a note that never ends.»
---
#ifdef USBCON
#include <MIDIUSB.h>  // «Leonardo, Micro: kart bilgisayara MIDI aygıtı olarak görünür.¦Leonardo, Micro: the computer sees the board as a MIDI device.»
#else
#include <SoftwareSerial.h>
SoftwareSerial din(7, 8);  // «Çıkış pin 8'dedir, pin 7 boş kalır. Pin 1 monitörün işine yarar.¦The output is pin 8, and pin 7 stays empty. Pin 1 is needed for the monitor.»
#endif

const int «TUS¦KEY»[] = {2, 3, 4, 5};
const byte «ARALIK¦INTERVAL»[] = {0, 4, 7, 12};     // «do, mi, sol, ince do¦C, E, G, high C»
const byte N = 4, «NOTA_AC¦NOTE_ON» = 0x90, «NOTA_KAPAT¦NOTE_OFF» = 0x80, «DENETIM¦CONTROL» = 0xB0;  // «Alt dört bit kanaldır: 0 = 1. kanal¦The lower four bits are the channel: 0 = channel 1»
byte «calan¦playing»[N];  // «0: çalmıyor¦0: silent»

void «yolla¦send»(byte «durum¦status», byte «veri1¦data1», byte «veri2¦data2») {
#ifdef USBCON
  MidiUSB.sendMIDI({(uint8_t)(«durum¦status» >> 4), «durum¦status», «veri1¦data1», «veri2¦data2»});
  MidiUSB.flush();
#else
  const byte m[] = {«durum¦status», «veri1¦data1», «veri2¦data2»};
  din.write(m, 3);
#endif
  Serial.print(«durum¦status», HEX);
  Serial.print(' ');
  Serial.print(«veri1¦data1»);
  Serial.print(' ');
  Serial.println(«veri2¦data2»);
}

byte «nota¦note»(byte i) {
  return 36 + analogRead(A0) / 205 * 12 + «ARALIK¦INTERVAL»[i];  // «Beş oktav; 60 = orta do¦Five octaves; 60 = middle C»
}

void setup() {
  Serial.begin(115200);
#ifndef USBCON
  din.begin(31250);  // «DIN kablolu bütün MIDI aygıtlarının hızı¦The speed of every MIDI device with a DIN cable»
#endif
  for (int p : «TUS¦KEY») pinMode(p, INPUT_PULLUP);
  «yolla¦send»(«DENETIM¦CONTROL», 123, 0);  // «“Bütün notalar sussun”: kart nota çalarken yeniden başlamış olabilir.¦“All notes off”: the board may have restarted while a note was playing.»
}

void loop() {
  static unsigned long «an¦since»[N];
  for (byte i = 0; i < N; i++) {
    bool «basili¦pressed» = digitalRead(«TUS¦KEY»[i]) == LOW;
    if («basili¦pressed» == («calan¦playing»[i] != 0) || millis() - «an¦since»[i] < 10) continue;
    «an¦since»[i] = millis();
    if («basili¦pressed») {
      «calan¦playing»[i] = «nota¦note»(i);
      «yolla¦send»(«NOTA_AC¦NOTE_ON», «calan¦playing»[i], 100);  // «100: vuruş gücü, 1 ile 127 arası¦100: how hard it was hit, from 1 to 127»
    } else {
      «yolla¦send»(«NOTA_KAPAT¦NOTE_OFF», «calan¦playing»[i], 0);
      «calan¦playing»[i] = 0;
    }
  }
}
