name: «Konum_Denetimi¦Position_Control»
title: «Enkoderli motorla konum denetimi (model)¦Position control of an encoder motor (model)»
cat: motors
about: «Enkoder kaç adım dönüldüğünü sayar; program hedefe olan uzaklığa göre güç verir ve yaklaştıkça frenler. Motor burada küçük bir modeldir, bu yüzden hiçbir şey bağlamadan deneyebilirsin. Gerçek motorda yalnız iki fonksiyon değişir: enkoderOku() ve motorSur().¦The encoder counts how far the motor has turned; the program gives power according to the distance left and brakes on the way. The motor is a small model here, so you can try it without any parts. For a real one only two functions change: readEncoder() and driveMotor().»
try: «Grafiği aç. Kd değerini 0 yap: hedefi aşıp geri döner. Kd'yi geri al ve KALKIS_GUCU değerini 0 yap: son adımlarda sürtünmeyi yenemez ve hedefin biraz yanında takılır.¦Open the plotter. Set Kd to 0: it runs past the target and comes back. Restore Kd and set START_POWER to 0: over the last steps it cannot beat the friction and gets stuck close to the target.»
---
const float DT = 0.01;               // «Denetim adımı: 10 ms¦Control step: 10 ms»
const float Kp = 0.5, Kd = 0.03;     // «Adım başına güç; hıza karşı fren¦Power per step of distance; brake against speed»
const float «KALKIS_GUCU¦START_POWER» = 10;  // «Sürtünmeyi yenen en küçük güç, %¦The smallest power that beats the friction, in %»
const long «TOLERANS¦TOLERANCE» = 3;         // «Bu kadar yakınsa dur; yoksa motor boşuna vızıldar.¦Close enough: stop here, or the motor hums for nothing.»

// --- «Model: %100 güçte saniyede 2000 adım, hızlanması yaklaşık 0,1 s, %8'in altında kıpırdamaz¦Model: 2000 steps per second at 100 % power, about 0.1 s to speed up, does not move below 8 %»
float «hiz¦speed» = 0, «konum¦position» = 0;

long «enkoderOku¦readEncoder»() {
  return lround(«konum¦position»);
}

void «motorSur¦driveMotor»(float «guc¦power») {
  if (fabs(«guc¦power») < 8) «guc¦power» = 0;
  «hiz¦speed» += («guc¦power» * 20 - «hiz¦speed») * DT / 0.1;
  «konum¦position» += «hiz¦speed» * DT;
}
// ---

float «denetle¦control»(long «hedef¦target») {
  static long «onceki¦last» = 0;
  long «simdi¦now» = «enkoderOku¦readEncoder»();
  float v = («simdi¦now» - «onceki¦last») / DT;  // «Saniyede adım¦Steps per second»
  «onceki¦last» = «simdi¦now»;

  long «kalan¦left» = «hedef¦target» - «simdi¦now»;
  if (labs(«kalan¦left») <= «TOLERANS¦TOLERANCE») return 0;
  float «guc¦power» = Kp * «kalan¦left» - Kd * v;
  «guc¦power» += «guc¦power» > 0 ? «KALKIS_GUCU¦START_POWER» : -«KALKIS_GUCU¦START_POWER»;
  return constrain(«guc¦power», -100, 100);
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  static unsigned long «son¦last» = 0;
  static int n = 0;
  if (millis() - «son¦last» < 10) return;
  «son¦last» += 10;  // «Adım hep aynı uzunlukta olmalı; hız hesabı buna dayanır.¦The step must always have the same length; the speed depends on it.»

  long «hedef¦target» = (millis() / 2000) % 2 ? 1000 : 0;
  float «guc¦power» = «denetle¦control»(«hedef¦target»);
  «motorSur¦driveMotor»(«guc¦power»);

  if (++n % 5) return;  // «Her 50 ms'de bir yaz.¦Print every 50 ms.»
  Serial.print("«hedef¦target»:");
  Serial.print(«hedef¦target»);
  Serial.print(" «konum¦position»:");
  Serial.print(«enkoderOku¦readEncoder»());
  Serial.print(" «guc¦power»:");
  Serial.println(«guc¦power», 0);
}
