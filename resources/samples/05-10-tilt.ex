name: «Egim_Olcer¦Tilt_Meter»
title: «Eğim ölçer (MPU6050, kütüphanesiz)¦Tilt meter (MPU6050, no library)»
cat: sensors
parts: «MPU6050 modülü (GY-521)¦MPU6050 module (GY-521)»
wiring: «VCC → 5V, GND → GND, SDA → SDA, SCL → SCL. Uno'da SDA A4, SCL A5'tir.¦VCC → 5V, GND → GND, SDA → SDA, SCL → SCL. On an Uno, SDA is A4 and SCL is A5.»
about: «Çip duruyorken yalnız yer çekimini ölçer. Yer çekiminin üç eksene nasıl dağıldığı eğimi verir. Sallanınca bu yanılır; çipin içindeki jiroskop ise sallanmadan etkilenmez ama yavaş yavaş kayar. “durgun” satırı ikisini birleştirir: kısa sürede jiroskopa, uzun sürede yer çekimine inanır.¦While it stands still, the chip measures gravity only. How gravity is shared between the three axes gives the tilt. Shaking spoils this; the gyroscope in the same chip does not mind shaking but drifts away slowly. The “steady” line joins the two: it trusts the gyroscope for a moment and gravity in the long run.»
try: «Modülü yana ve öne eğ. Sonra eğmeden hızlıca salla ve grafikte “yana” ile “durgun” çizgilerini karşılaştır. PAY değerini 0,9 ve 0,999 yap: biri titrer, öbürü geç kalır.¦Tilt the module sideways and forwards. Then shake it without tilting and compare “sideways” and “steady” in the plotter. Set SHARE to 0.9 and to 0.999: one trembles, the other comes late.»
---
#include <Wire.h>

const int «ADRES¦ADDRESS» = 0x68;      // «AD0 bacağı VCC'ye bağlıysa 0x69¦0x69 when the AD0 pin is connected to VCC»
const byte «GUC¦POWER» = 0x6B;         // PWR_MGMT_1
const byte «IVME¦ACCELERATION» = 0x3B; // «ACCEL_XOUT_H: X, Y ve Z buradan başlayarak arka arkaya durur.¦ACCEL_XOUT_H: X, Y and Z follow one another from here.»
const float «PAY¦SHARE» = 0.98;            // «Jiroskopun payı; kalanı yer çekimine düşer.¦Share of the gyroscope; the rest belongs to gravity.»
bool «uyanik¦awake» = false;

bool «uyandir¦wakeUp»() {
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  Wire.write(«GUC¦POWER»);
  Wire.write(0);  // «Çip açılınca uykudadır; 0 yazınca ölçmeye başlar.¦The chip starts asleep; writing 0 makes it measure.»
  return Wire.endTransmission() == 0;
}

// «Önce yüksek, sonra düşük bayt gelir. Tek satırda yazma: C++ hangisinin önce okunacağını söylemez.¦The high byte comes first. Do not put both reads in one line: C++ does not say which would run first.»
int16_t «oku16¦read16»() {
  byte «yuksek¦high» = Wire.read();
  byte «dusuk¦low» = Wire.read();
  return («yuksek¦high» << 8) | «dusuk¦low»;
}

// «İvme (g) ve X ekseni çevresindeki dönme hızı (derece/saniye)¦Acceleration (g) and the speed of rotation around X (degrees per second)»
bool «oku¦readAll»(float &x, float &y, float &z, float &«donme¦rate») {
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  Wire.write(«IVME¦ACCELERATION»);
  if (Wire.endTransmission(false) != 0 || Wire.requestFrom(«ADRES¦ADDRESS», 10) != 10) return false;
  x = «oku16¦read16»() / 16384.0;  // «Açılıştaki ±2 g aralığında 16384 = 1 g¦In the ±2 g range used after power-up, 16384 = 1 g»
  y = «oku16¦read16»() / 16384.0;
  z = «oku16¦read16»() / 16384.0;
  «oku16¦read16»();  // «Arada çipin sıcaklığı durur.¦The temperature of the chip sits in between.»
  «donme¦rate» = «oku16¦read16»() / 131.0;  // «±250 °/s aralığında 131 = 1 °/s¦In the ±250 °/s range, 131 = 1 °/s»
  return true;
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
}

void loop() {
  static float «durgun¦steady» = 0, «kayma¦drift» = 0;
  static unsigned long «son¦last» = 0;
  float x, y, z, «donme¦rate»;
  if (!«uyanik¦awake») «uyanik¦awake» = «uyandir¦wakeUp»();
  if (!«uyanik¦awake» || !«oku¦readAll»(x, y, z, «donme¦rate»)) {
    «uyanik¦awake» = false;  // «Kablosu çıktıysa takılınca yeniden uyandırılmalı.¦If the cable came loose, the chip must be woken again.»
    Serial.println("«MPU6050 cevap vermiyor: SDA, SCL ve beslemeyi kontrol et¦MPU6050 does not answer: check SDA, SCL and power»");
    delay(1000);
    return;
  }

  float «yana¦sideways» = atan2(y, z) * RAD_TO_DEG;
  float dt = (millis() - «son¦last») / 1000.0;
  «son¦last» = millis();
  if (dt > 0.5) {  // «İlk ölçüm ya da bir kesinti: yer çekiminden başla.¦First reading or a gap: start from gravity.»
    «durgun¦steady» = «yana¦sideways»;
    dt = 0;
  }
  // «Duran jiroskop da sıfır göstermez, “durgun” bu yüzden hep aynı yana kaçardı. Aradaki farkı azar azar biriktir ve çıkar.¦Even a gyroscope at rest does not read zero, so “steady” would always lean to the same side. Collect the difference little by little and take it away.»
  «kayma¦drift» -= («yana¦sideways» - «durgun¦steady») * 10 * (1 - «PAY¦SHARE») * (1 - «PAY¦SHARE»);
  «durgun¦steady» = «PAY¦SHARE» * («durgun¦steady» + («donme¦rate» - «kayma¦drift») * dt) + (1 - «PAY¦SHARE») * «yana¦sideways»;

  Serial.print("«yana¦sideways»:");
  Serial.print(«yana¦sideways», 1);
  Serial.print(" «durgun¦steady»:");
  Serial.print(«durgun¦steady», 1);
  Serial.print(" «one¦forwards»:");
  Serial.println(atan2(-x, sqrt(y * y + z * z)) * RAD_TO_DEG, 1);
  delay(20);
}
