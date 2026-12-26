name: «R4_Lamba_Titresimi¦R4_Lamp_Flicker»
title: «UNO R4: Lamban titriyor mu? (içteki işlemsel yükselteç)¦UNO R4: Does your lamp flicker? (built-in operational amplifier)»
cat: families
boards: renesas_uno
parts: «Saydam kırmızı LED (algılayıcı), 1 MΩ, 100 kΩ ve 10 kΩ direnç, 100 pF kondansatör¦Clear red LED (as sensor), 1 MΩ, 100 kΩ and 10 kΩ resistor, 100 pF capacitor»
wiring: «LED'in uzun bacağı → GND, kısa bacağı → A2. 1 MΩ ile 100 pF paralel, A2 ile A3 arasında. 5V → 100 kΩ → A1 → 10 kΩ → GND¦Long leg of the LED → GND, short leg → A2. 1 MΩ and 100 pF in parallel between A2 and A3. 5V → 100 kΩ → A1 → 10 kΩ → GND»
about: «Işık gören bir LED ters yönde çok küçük bir akım verir: analogRead() için fazla küçük. UNO R4'ün içinde bir işlemsel yükselteç vardır; 1 MΩ ile her mikroamperi 1 volta çevirir. Program 14 bitle saniyede binlerce ölçüm alır ve şebekeyle yanan lambaların gözün göremediği 100 Hz'lik (60 Hz ülkelerinde 120 Hz) titremesini yüzde olarak yazar.¦An LED that sees light gives a tiny current in the reverse direction, too small for analogRead(). The UNO R4 has an operational amplifier inside; with 1 MΩ it turns every microampere into 1 volt. The program takes thousands of 14-bit readings a second and prints the flicker of mains lamps, 100 Hz (120 Hz in 60 Hz countries) and too fast for the eye, as a percentage.»
try: «Gün ışığını, ucuz bir LED ampulü ve telefonun fenerini karşılaştır. “tasti” yazarsa LED'i lambadan uzaklaştır, “karanlik” yazarsa yaklaştır; ampule ve duya değdirme.¦Compare daylight, a cheap LED bulb and the light of your phone. If it says “too bright”, move the LED away from the lamp; if it says “too dark”, move it closer, but do not touch the bulb or its socket.»
---
#include <OPAMP.h>

const int N = 1500;
float «karanlik¦dark» = 0;  // «Işıksız çıkış: A1'deki gerilim ve yükseltecin kendi kayması¦Output without light: the voltage on A1 plus the offset of the amplifier»

struct «Olcum¦Reading» {
  float «ortalama¦mean», «enAz¦lowest», «enCok¦highest», hz;
};

«Olcum¦Reading» «olc¦measure»() {
  static uint16_t v[N];
  uint32_t t = micros();
  for (uint16_t &x : v) {
    x = analogRead(A3);
    delayMicroseconds(100);
  }
  float «saniye¦seconds» = (micros() - t) / 1e6f, «toplam¦sum» = 0;
  for (uint16_t x : v) «toplam¦sum» += x;
  «Olcum¦Reading» o = {«toplam¦sum» / N, 16383, 0, 0};
  int «gecis¦crossings» = 0;
  bool «ustte¦above» = false;
  float «yay¦band» = 20;  // «Gürültü geçiş sayılmasın.¦Keep noise from counting as a crossing.»
  for (int i = 2; i < N; i++) {
    float x = (v[i] + v[i - 1] + v[i - 2]) / 3.0f;
    o.«enAz¦lowest» = min(o.«enAz¦lowest», x);
    o.«enCok¦highest» = max(o.«enCok¦highest», x);
    if (!«ustte¦above» && x > o.«ortalama¦mean» + «yay¦band») {
      «ustte¦above» = true;
      «gecis¦crossings»++;
    } else if («ustte¦above» && x < o.«ortalama¦mean» - «yay¦band») {
      «ustte¦above» = false;
    }
  }
  o.hz = «gecis¦crossings» / «saniye¦seconds»;
  return o;
}

void setup() {
  Serial.begin(115200);
  analogReadResolution(14);
  if (!OPAMP.begin(OPAMP_SPEED_HIGHSPEED)) Serial.println("«yukseltec baslamadi¦the amplifier did not start»");  // A1: +, A2: −, A3: «çıkış¦output»
  delay(100);
  «karanlik¦dark» = analogRead(A1);  // «Yaklaşık değer; k komutu tamını ölçer.¦Roughly; the command d measures it exactly.»
  Serial.println("«LED'i elinle ort ve k gonder¦cover the LED with your hand and send d»");
}

void loop() {
  «Olcum¦Reading» o = «olc¦measure»();
  if (Serial.read() == '«k¦d»') {
    «karanlik¦dark» = o.«ortalama¦mean»;
    Serial.println("«karanlik kaydedildi¦dark level stored»");
  }
  float «isik¦light» = o.«ortalama¦mean» - «karanlik¦dark»;
  Serial.print("«isik¦light» ");
  Serial.print(«isik¦light» * 5 / 16384, 3);  // «1 V = 1 µA¦1 V = 1 µA»
  Serial.print(" uA  ");
  if (o.«enCok¦highest» > 15500) {
    Serial.println("«tasti¦too bright»");
  } else if («isik¦light» < 100) {
    Serial.println("«karanlik¦too dark»");
  } else {
    float «yuzde¦percent» = 100 * (o.«enCok¦highest» - o.«enAz¦lowest») / (o.«enCok¦highest» + o.«enAz¦lowest» - 2 * «karanlik¦dark»);
    Serial.print("«titreme¦flicker» (%) ");
    Serial.print(«yuzde¦percent», 0);
    Serial.print(", ");
    Serial.print(o.hz, 0);
    Serial.println(" Hz");
  }
  delay(500);
}
