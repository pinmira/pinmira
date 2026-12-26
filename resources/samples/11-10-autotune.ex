name: «PID_Kendini_Ayarlar¦PID_Tunes_Itself»
title: «Kendini ayarlayan PID¦A PID that tunes itself»
cat: math
about: «Kp, Ki ve Kd değerlerini deneyerek aramak saatler alır. Burada ısıtıcı bir süre yalnız aç-kapa çalıştırılır; sıcaklık hedefin çevresinde salınır ve bu salınımın boyu ile süresi üç değer için iyi bir başlangıç verir. Isıtıcı bir modeldir.¦Looking for Kp, Ki and Kd by trial takes hours. Here the heater is first just switched on and off for a while; the temperature swings around the target, and the height and the period of this swing give a good start for the three values. The heater is a model.»
try: «GECIKME değerini 16 yap: ısı algılayıcıya daha geç varır. Program bunu ölçer ve kendine daha yumuşak değerler bulur.¦Set DELAY to 16, so the heat takes longer to reach the sensor. The program measures this and finds gentler values for itself.»
---
const float DT = 0.5;                  // «Denetim adımı, saniye¦Control step in seconds»
float «hedef¦target» = 60;              // °C
const int «GECIKME¦DELAY» = 8;         // «Isının algılayıcıya varması 4 saniye sürer.¦The heat takes 4 seconds to reach the sensor.»

// --- «Isıtıcının modeli; gerçek bir ısıtıcıda guc PWM'e, dönen değer algılayıcıya bağlanır.¦Model of the heater; with a real one, power goes to a PWM pin and the result comes from the sensor.»
float «isitici¦heater» = 20, «yolda¦onTheWay»[«GECIKME¦DELAY»];

float «calistir¦run»(float «guc¦power») {  // «0-100 %¦0 to 100 %»
  static int k = 0;
  «isitici¦heater» += («guc¦power» * 0.02 - («isitici¦heater» - 20) * 0.02) * DT;
  float «okunan¦measured» = «yolda¦onTheWay»[k];
  «yolda¦onTheWay»[k] = «isitici¦heater»;
  k = (k + 1) % «GECIKME¦DELAY»;
  return «okunan¦measured»;
}
// ---

const float D = 40, «ORTA¦MIDDLE» = 40;  // «Denemede güç 0 ile 80 arasında gidip gelir.¦In the experiment the power goes back and forth between 0 and 80.»
float t = 20;                             // «Ölçülen sıcaklık¦Measured temperature»

void «goster¦show»(float «guc¦power») {
  static int n = 0;
  if (++n % 4) return;
  Serial.print("«hedef¦target»:");
  Serial.print(«hedef¦target», 0);
  Serial.print(" «sicaklik¦temperature»:");
  Serial.print(t, 1);
  Serial.print(" «guc¦power»:");
  Serial.println(«guc¦power», 0);
  delay(20);  // «Model gerçek zamandan yüz kat hızlı akar.¦The model runs a hundred times faster than real time.»
}

// «Güç ±D kadar değişsin; salınımın boyu a ve süresi Tu olsun. Sınır kazancı Ku = 4D / (pi * a)¦The power goes up and down by D; the swing has the height a and the period Tu. The ultimate gain is Ku = 4D / (pi * a)»
void «dene¦experiment»(float &Ku, float &Tu) {
  bool «acik¦on» = true;
  float «enAz¦low» = 1000, «enCok¦high» = -1000, «saat¦clock_» = 0, «ilk¦first» = 0;
  float a = 0;
  for (int «acilis¦turnedOn» = 0; «acilis¦turnedOn» < 7;) {
    float «guc¦power» = «acik¦on» ? «ORTA¦MIDDLE» + D : «ORTA¦MIDDLE» - D;
    t = «calistir¦run»(«guc¦power»);
    «saat¦clock_» += DT;
    «enAz¦low» = min(«enAz¦low», t);
    «enCok¦high» = max(«enCok¦high», t);
    if («acik¦on» && t > «hedef¦target») {
      «acik¦on» = false;
    } else if (!«acik¦on» && t < «hedef¦target») {
      «acik¦on» = true;
      «acilis¦turnedOn»++;
      if («acilis¦turnedOn» == 3) «ilk¦first» = «saat¦clock_»;  // «İlk salınımlar ısınmadan kalmadır; sayılmaz.¦The first swings still come from warming up and do not count.»
      if («acilis¦turnedOn» > 3) a += («enCok¦high» - «enAz¦low») / 2 / 4;  // «Dört salınımın ortalaması¦Mean of four swings»
      «enAz¦low» = 1000;
      «enCok¦high» = -1000;
    }
    «goster¦show»(«guc¦power»);
  }
  Tu = («saat¦clock_» - «ilk¦first») / 4;
  Ku = 4 * D / (PI * a);
}

float Kp, Ki, Kd, «toplam¦integral» = 0;

void setup() {
  Serial.begin(115200);
  for (float &«deger¦value» : «yolda¦onTheWay») «deger¦value» = 20;
  float Ku, Tu;
  «dene¦experiment»(Ku, Tu);
  Kp = 0.6 * Ku;  // «Ziegler ve Nichols'un kuralı: 0,6 Ku; Ti = Tu / 2; Td = Tu / 8¦The rule by Ziegler and Nichols: 0.6 Ku; Ti = Tu / 2; Td = Tu / 8»
  Ki = Kp / (0.5 * Tu);
  Kd = Kp * (0.125 * Tu);
  «toplam¦integral» = «ORTA¦MIDDLE» / Ki;  // «PID, denemenin bıraktığı güçten devralır; sıçrama olmaz.¦The PID takes over at the power where the experiment stopped, without a jump.»
  Serial.print("Ku ");
  Serial.print(Ku);
  Serial.print("  Tu ");
  Serial.print(Tu);
  Serial.print(" s  ->  Kp ");
  Serial.print(Kp);
  Serial.print("  Ki ");
  Serial.print(Ki, 3);
  Serial.print("  Kd ");
  Serial.println(Kd);
}

void loop() {
  static float «onceki¦last» = t;
  static int «adim¦steps» = 0;
  if (++«adim¦steps» % 200 == 0) «hedef¦target» = «hedef¦target» == 60 ? 50 : 60;  // «Bulunan değerleri 100 saniyede bir yeni bir hedefle sına.¦Test the values with a new target every 100 seconds.»
  float «hata¦error» = «hedef¦target» - t, d = (t - «onceki¦last») / DT;
  «onceki¦last» = t;
  float «guc¦power» = Kp * «hata¦error» + Ki * «toplam¦integral» - Kd * d;
  if ((«guc¦power» < 100 || «hata¦error» < 0) && («guc¦power» > 0 || «hata¦error» > 0)) «toplam¦integral» += «hata¦error» * DT;  // «Güç sınırdayken biriktirme.¦Do not add up while the power is at its limit.»
  «guc¦power» = constrain(«guc¦power», 0, 100);
  t = «calistir¦run»(«guc¦power»);
  «goster¦show»(«guc¦power»);
}
