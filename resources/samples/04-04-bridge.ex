name: «Seri_Kopru¦Serial_Bridge»
title: «İki seri port arasında köprü¦Bridge between two serial ports»
cat: serial
boards: mega,esp32,pico
parts: «Seri haberleşen bir modül (GPS, Bluetooth)¦A module with a serial port (GPS, Bluetooth)»
wiring: «Modülün TX'i → kartın RX1'i, RX'i → TX1¦TX of the module → RX1 of the board, RX → TX1»
about: «Bilgisayardan geleni modüle, modülden geleni bilgisayara aktarır. Bir modülü denemenin ve ayarlamanın en hızlı yoludur.¦Passes everything from the computer to the module and back. The quickest way to try or set up a module.»
try: «Modülün yoksa TX1 ile RX1'i bir telle birleştir; yazdığın sana geri döner.¦Without a module, join TX1 and RX1 with a wire: what you type comes back.»
---
void setup() {
  Serial.begin(115200);
  Serial1.begin(9600);  // «Modülün hızı; kılavuzunda yazar.¦Speed of the module; see its manual.»
}

void loop() {
  while (Serial.available()) Serial1.write(Serial.read());
  while (Serial1.available()) Serial.write(Serial1.read());
}
