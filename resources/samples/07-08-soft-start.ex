name: «Yumusak_Kalkis¦Soft_Start»
title: «Motorda yumuşak kalkış ve akım sınırı¦Motor with soft start and current limit»
cat: motors
boards: avr
parts: «DC motor, L298N sürücü, ACS712 5 A akım algılayıcısı, düğme, motor beslemesi¦DC motor, L298N driver, ACS712 5 A current sensor, button, motor supply»
wiring: «Pin 9 → ENA (takılıysa üstündeki köprüyü çıkar), IN1 → 5V, IN2 → GND, motor → OUT1 ve OUT2. Motor beslemesinin + ucu → ACS712'nin vidalı uçları → L298N'in 12V ucu. ACS712: VCC → 5V, GND → GND, OUT → A0. Pin 2 → düğme → GND. Besleme, sürücü ve kartın GND'leri birleşik.¦Pin 9 → ENA (remove its jumper), IN1 → 5V, IN2 → GND, motor → OUT1 and OUT2. + of the motor supply → screw terminals of the ACS712 → 12V of the L298N. ACS712: VCC → 5V, GND → GND, OUT → A0. Pin 2 → button → GND. Connect the GND of supply, driver and board.»
about: «Kalkış anında motor birkaç kat fazla akım çeker; gücü yavaşça artırmak bu darbeyi keser. Akım yine de sınırı 200 ms'den uzun aşarsa motor sıkışmış demektir: durur ve sen düğmeyle onaylamadan yeniden başlamaz.¦At the start a motor draws several times its normal current; raising the power slowly removes this peak. If the current still stays above the limit for more than 200 ms, the motor is stuck: it stops and does not start again until you confirm with the button.»
try: «SINIR değerini motorun boşta çektiği akımın biraz altına indir: kısa süre sonra durur. Sonra SINIR'ı geri al ve SURE değerini 0 yap: kalkış darbesi bile durdurmaya yeter.¦Set LIMIT a little below the current of the motor without load: it stops after a moment. Then restore LIMIT and set DURATION to 0: even the peak at the start is enough to stop it.»
---
const int MOTOR = 9, «DUGME¦BUTTON» = 2, «AKIM¦CURRENT» = A0;
const float «SINIR¦LIMIT» = 1.5;                               // «Amper; motorun normal akımının biraz üstü¦Ampere; a little above the normal current of the motor»
const unsigned long «KALKIS¦RAMP» = 1500, «SURE¦DURATION» = 200;  // ms

enum «Durum¦State» { «DURUYOR¦STOPPED», «DONUYOR¦RUNNING», «ARIZA¦FAULT» };
«Durum¦State» «durum¦state» = «DURUYOR¦STOPPED»;
unsigned long «giris¦entered» = 0, «sonNormal¦lastGood» = 0;
float «sifir¦zero»;

// «PWM motoru saniyede 490 kez açıp kapatır. Doğru akım için birkaç dalganın ortalaması gerekir.¦PWM switches the motor 490 times a second. The true current is the average over several of these waves.»
float «ortalama¦average»(unsigned int «sure¦length») {
  unsigned long «bas¦start» = millis(), «toplam¦sum» = 0;
  unsigned int n = 0;
  while (millis() - «bas¦start» < «sure¦length») {
    «toplam¦sum» += analogRead(«AKIM¦CURRENT»);
    n++;
  }
  return «toplam¦sum» * 1.0 / n;
}

void «gec¦enter»(«Durum¦State» «yeni¦next», const char *«yazi¦text») {
  «durum¦state» = «yeni¦next»;
  «giris¦entered» = «sonNormal¦lastGood» = millis();
  Serial.println(«yazi¦text»);
}

void setup() {
  pinMode(MOTOR, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
  «sifir¦zero» = «ortalama¦average»(100);  // «Motor dururken algılayıcının sıfırı¦Zero of the sensor while the motor stands»
  Serial.println("«Baslatmak icin dugmeye bas¦Press the button to start»");
}

void loop() {
  static bool «basiliydi¦wasPressed» = false;
  static unsigned long «sonYazi¦lastPrint» = 0;
  float «amper¦ampere» = abs(«ortalama¦average»(10) - «sifir¦zero») * 5 / 1024 / 0.185;  // «ACS712-05B: amper başına 0,185 V¦ACS712-05B: 0.185 V per ampere»

  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«basiliydi¦wasPressed») {
    if («durum¦state» == «DURUYOR¦STOPPED») «gec¦enter»(«DONUYOR¦RUNNING», "«Calisiyor¦Running»");
    else «gec¦enter»(«DURUYOR¦STOPPED», "«Durdu¦Stopped»");  // «Arızadan sonra da önce buraya dönülür.¦A fault also leads here first.»
  }
  «basiliydi¦wasPressed» = «basili¦pressed»;

  int «guc¦power» = 0;
  if («durum¦state» == «DONUYOR¦RUNNING») {
    unsigned long t = millis() - «giris¦entered»;
    «guc¦power» = t < «KALKIS¦RAMP» ? t * 255 / «KALKIS¦RAMP» : 255;
    if («amper¦ampere» < «SINIR¦LIMIT») «sonNormal¦lastGood» = millis();
    if (millis() - «sonNormal¦lastGood» > «SURE¦DURATION») {
      «guc¦power» = 0;
      «gec¦enter»(«ARIZA¦FAULT», "«Akim cok yuksek: motor sikismis olabilir. Onay icin dugmeye bas¦Current too high: the motor may be stuck. Press the button to confirm»");
    }
  }
  analogWrite(MOTOR, «guc¦power»);  // «Motora yalnız burası dokunur; başka hiçbir yol onu açık bırakamaz.¦Only this line touches the motor, so nothing else can leave it on.»

  if («durum¦state» == «DONUYOR¦RUNNING» && millis() - «sonYazi¦lastPrint» >= 200) {
    «sonYazi¦lastPrint» = millis();
    Serial.print("«guc¦power»:");
    Serial.print(«guc¦power»);
    Serial.print(" «amper¦ampere»:");
    Serial.println(«amper¦ampere», 2);
  }
}
