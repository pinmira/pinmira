name: «Pin_Tablosu¦Pin_Table»
title: «Bütün pinler tek tabloda¦All pins in one table»
cat: basics
boards: avr
about: «Bir devre çalışmayınca ilk soru şudur: pinler gerçekten sandığın gibi mi? Program her pinin yönünü ve değerini yazmaçlardan okur; hiçbir pini değiştirmez, bu yüzden kendi programına da ekleyebilirsin.¦When a circuit does not work, the first question is: are the pins really as you think? The program reads direction and level of every pin from the registers. It changes none of them, so you can add it to your own program.»
try: «Simülatörde D2 kutusuna tıkla: tablo yeniden yazılır. Monitörden Enter gönderince de yazılır. Sonra setup içine pinMode(5, OUTPUT) ekle ve 5. sütuna bak.¦Click the D2 box in the simulator and the table is printed again; Enter in the monitor does the same. Then add pinMode(5, OUTPUT) to setup and look at column 5.»
---
// «C: çıkış, P: iç dirençli giriş, G: giriş¦O: output, P: input with pull-up, I: input»
char «kip¦modeOf»(byte pin) {
  byte port = digitalPinToPort(pin), «bit¦bit_» = digitalPinToBitMask(pin);
  if (*portModeRegister(port) & «bit¦bit_») return '«C¦O»';
  return *portOutputRegister(port) & «bit¦bit_» ? 'P' : '«G¦I»';
}

// «digitalRead() kullanılmaz: o, pindeki PWM'i kapatır ve bakarken durumu değiştirirdi.¦Not digitalRead(): that switches off PWM on the pin, so looking would change things.»
char «deger¦levelOf»(byte pin) {
  return *portInputRegister(digitalPinToPort(pin)) & digitalPinToBitMask(pin) ? '1' : '0';
}

void «hucre¦cell»(int «sayi¦number») {
  if («sayi¦number» < 10) Serial.print(' ');
  Serial.print(' ');
  Serial.print(«sayi¦number»);
}

void «tabloYaz¦printTable»() {
  Serial.print("pin  ");
  for (int p = 0; p < NUM_DIGITAL_PINS; p++) «hucre¦cell»(p);
  Serial.print("\n«kip  ¦mode »");
  for (int p = 0; p < NUM_DIGITAL_PINS; p++) {
    Serial.print("  ");
    Serial.print(«kip¦modeOf»(p));
  }
  Serial.print("\n«deger¦level»");
  for (int p = 0; p < NUM_DIGITAL_PINS; p++) {
    Serial.print("  ");
    Serial.print(«deger¦levelOf»(p));
  }
  Serial.println("\n");
}

void setup() {
  Serial.begin(115200);
  // «Kendi programının pin ayarları buraya gelir. Örnek olarak:¦The pin settings of your own program go here. For example:»
  pinMode(2, INPUT_PULLUP);
  pinMode(LED_BUILTIN, OUTPUT);
  digitalWrite(LED_BUILTIN, HIGH);
}

void loop() {
  // «Pinlerin hâlini tek bir sayıda özetle ve değişince yaz (0 ve 1 seri portundur, atla).¦Sum up the state of the pins in one number and print when it changes (0 and 1 belong to the serial port).»
  // «Boşta kalan bir giriş kendiliğinden titrer; bu yüzden G pinlerinin değeri özete girmez.¦An input that is not connected flickers by itself, so the level of I pins is left out.»
  static unsigned int «onceki¦last» = 0;
  unsigned int «ozet¦summary» = 1;
  for (int p = 2; p < NUM_DIGITAL_PINS; p++) {
    char k = «kip¦modeOf»(p);
    «ozet¦summary» = «ozet¦summary» * 31 + k * 2 + (k != '«G¦I»' && «deger¦levelOf»(p) == '1');
  }
  bool «istendi¦asked» = false;
  while (Serial.available()) «istendi¦asked» |= Serial.read() == '\n';
  if («ozet¦summary» != «onceki¦last» || «istendi¦asked») {
    «onceki¦last» = «ozet¦summary»;
    «tabloYaz¦printTable»();
  }
  delay(100);
}
