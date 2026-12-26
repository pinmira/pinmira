name: «Sicakliga_Gore_Fan¦Fan_by_Temperature»
title: «Sıcaklığa göre fan hızı¦Fan speed by temperature»
cat: motors
boards: avr
parts: «12 V fan ve beslemesi, IRLZ44N MOSFET, 1N5819 diyot, 220 Ω direnç, 10 kΩ NTC (B = 3950), 2 adet 10 kΩ direnç¦12 V fan and its supply, IRLZ44N MOSFET, 1N5819 diode, 220 Ω resistor, 10 kΩ NTC (B = 3950), 2 resistors of 10 kΩ»
wiring: «Besleme + → fan → MOSFET D; S → GND; pin 9 → 220 Ω → G; 10 kΩ G ile GND arasında; diyot fana paralel, çizgili ucu + tarafında. 5V → 10 kΩ → A0 → NTC → GND. 12 V beslemenin ve kartın GND'leri birleşik.¦Supply + → fan → MOSFET D; S → GND; pin 9 → 220 Ω → G; 10 kΩ between G and GND; diode across the fan, striped end to +. 5V → 10 kΩ → A0 → NTC → GND. Connect the GND of the 12 V supply and the board.»
about: «Fan 35 °C'de başlar, 55 °C'de tam hıza çıkar ve ancak 30 °C'nin altında durur; böylece sınırda durup kalkmaz. Düşük güçte dönmeye başlayamadığı için ilk an tam güç alır. NTC koparsa tam hızda döner: soğutma, sessizlikten önemlidir.¦The fan starts at 35 °C, reaches full speed at 55 °C and stops only below 30 °C, so it does not keep starting and stopping at the limit. It cannot start at low power, so it gets full power for a moment. If the NTC breaks it runs at full speed: cooling matters more than silence.»
try: «ILK_ITIS değerini 0 yap ve NTC'yi yavaşça ısıt: birçok fan yalnız vızıldar, dönmez.¦Set KICK to 0 and warm the NTC slowly: many fans only hum and do not turn.»
---
const int FAN = 9;
const float «DUR¦STOP» = 30, «BASLA¦START» = 35, «TAM¦FULL» = 55;  // °C
const int «EN_DUSUK¦SLOWEST» = 90;           // «Fanın durmadan dönebildiği en küçük PWM; kendi fanında dene.¦The smallest PWM at which the fan keeps turning; find it for your own.»
const unsigned long «ILK_ITIS¦KICK» = 300;   // ms

// «NTC'den sıcaklık. Kopuk ya da kısa devre ise NAN¦Temperature from the NTC. NAN if it is broken or shorted»
float «sicaklik¦temperature»() {
  int x = analogRead(A0);
  if (x < 8 || x > 1015) return NAN;
  float r = 10000.0 * x / (1024 - x);
  return 1 / (1 / 298.15 + log(r / 10000) / 3950) - 273.15;
}

int «hizSec¦chooseSpeed»(float t) {
  static bool «doner¦running» = false;
  if (isnan(t)) return 255;
  if (t >= «BASLA¦START») «doner¦running» = true;
  if (t <= «DUR¦STOP») «doner¦running» = false;
  if (!«doner¦running») return 0;
  float «oran¦share» = constrain((t - «BASLA¦START») / («TAM¦FULL» - «BASLA¦START»), 0.0, 1.0);
  return «EN_DUSUK¦SLOWEST» + «oran¦share» * (255 - «EN_DUSUK¦SLOWEST»);
}

void setup() {
  pinMode(FAN, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  static int «onceki¦last» = 0;
  float t = «sicaklik¦temperature»();
  int pwm = «hizSec¦chooseSpeed»(t);

  if («onceki¦last» == 0 && pwm > 0) {  // «Duruyordu, kalkacak.¦It stood still and is about to start.»
    analogWrite(FAN, 255);
    delay(«ILK_ITIS¦KICK»);
  }
  analogWrite(FAN, pwm);
  «onceki¦last» = pwm;

  if (isnan(t)) {
    Serial.println("«NTC kopuk ya da kisa devre: fan tam hizda¦NTC broken or shorted: fan at full speed»");
  } else {
    Serial.print("«sicaklik¦temperature»:");
    Serial.print(t, 1);
    Serial.print(" fan:");
    Serial.println(pwm);
  }
  delay(500);
}
