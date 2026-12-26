name: «S_Egrisi¦S_Curve»
title: «Sarsmadan hızlan: S eğrisi¦Speed up without a jerk: the S curve»
cat: motors
boards: avr,pico
parts: «DC motor, L298N ya da TB6612 sürücü, motor beslemesi, düğme¦DC motor, L298N or TB6612 driver, motor supply, button»
wiring: «Pin 9 → ENA/PWMA, IN1 → 5V (Pico'da 3V3), IN2 → GND. Motorun ayrı beslemesi sürücüye; besleme, sürücü ve kartın GND'leri birleşik. Pin 2 → düğme → GND¦Pin 9 → ENA/PWMA, IN1 → 5V (3V3 on a Pico), IN2 → GND. Separate motor supply to the driver; connect the GND of supply, driver and board. Pin 2 → button → GND»
about: «Düz bir rampa başlarken ve biterken sarsar: hızlanma bir anda gelir, bir anda kesilir. S eğrisi yavaş başlar, ortada hızlanır ve hedefe yavaşça varır; asansörler böyle kalkar. Eğri açılışta bir kez hesaplanıp tabloya konur.¦A straight ramp jerks at its beginning and end: the acceleration comes all at once and stops all at once. An S curve starts gently, is fastest in the middle and arrives gently; lifts move like this. The curve is worked out once at the start and kept in a table.»
try: «Grafikte duz ile s çizgilerini karşılaştır. Rampanın ortasında düğmeye bas: motor o anki hızından geri döner, sıfırdan başlamaz.¦Compare the lines “straight” and “s” in the plotter. Press the button in the middle of a ramp: the motor turns back from its present speed and does not start from zero.»
---
const int MOTOR = 9, «DUGME¦BUTTON» = 2, N = 64;
const unsigned long «SURE¦TIME» = 2000;  // «Rampanın süresi, ms¦Length of the ramp in ms»
byte «egri¦curve»[N + 1];                 // «0-255 arası yol: ne kadarı tamamlandı¦The way from 0 to 255: how much of it is done»

int «nereden¦from» = 0, «nereye¦to» = 0;
unsigned long «baslangic¦started» = 0;

// «Rampanın içindeki hız. s doğruysa tablodan, değilse düz çizgi.¦Speed within the ramp. From the table if s is true, otherwise a straight line.»
int «hiz¦speedNow»(bool s) {
  unsigned long t = min(millis() - «baslangic¦started», «SURE¦TIME»);
  int «oran¦share» = s ? «egri¦curve»[t * N / «SURE¦TIME»] : t * 255 / «SURE¦TIME»;
  return «nereden¦from» + (long)(«nereye¦to» - «nereden¦from») * «oran¦share» / 255;
}

void setup() {
  pinMode(MOTOR, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
  for (int i = 0; i <= N; i++) {
    float t = (float)i / N;
    «egri¦curve»[i] = 255 * t * t * (3 - 2 * t) + 0.5;  // «3t² - 2t³: iki ucunda da eğimi sıfırdır.¦3t² - 2t³: its slope is zero at both ends.»
  }
  «baslangic¦started» = millis() - «SURE¦TIME»;
}

void loop() {
  static bool «basiliydi¦wasPressed» = false;
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«basiliydi¦wasPressed») {
    «nereden¦from» = «hiz¦speedNow»(true);
    «nereye¦to» = «nereye¦to» ? 0 : 255;
    «baslangic¦started» = millis();
  }
  «basiliydi¦wasPressed» = «basili¦pressed»;

  analogWrite(MOTOR, «hiz¦speedNow»(true));
  Serial.print("«duz¦straight»:");
  Serial.print(«hiz¦speedNow»(false));
  Serial.print(" s:");
  Serial.println(«hiz¦speedNow»(true));
  delay(20);
}
