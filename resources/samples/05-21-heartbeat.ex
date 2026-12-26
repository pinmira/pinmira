name: «Nabiz¦Heartbeat»
title: «Nabız bul (uyum sağlayan eşik)¦Find the heartbeat (adaptive threshold)»
cat: sensors
boards: avr
parts: «Analog çıkışlı parmak nabız algılayıcısı¦Finger pulse sensor with analog output»
wiring: «Modülün + ucu → modülün istediği gerilim (en çok 5V), - ucu → GND, S ucu → A0. Uçların sırası için modülünün sayfasına bak.¦+ of the module → the voltage it needs (5V at most), - → GND, S → A0. For the order of the pins, see the page of your module.»
about: «Nabız sinyalinin yüksekliği parmağa ve baskıya göre değişir; sabit bir eşik bu yüzden çalışmaz. Program son tepeyi ve çukuru izler, eşiği aralarına koyar ve ikisini yavaşça birbirine yaklaştırır. Tıbbi bir ölçüm değildir.¦The height of the pulse signal depends on the finger and its pressure, so a fixed limit does not work. The program follows the last peak and valley, puts the threshold between them and lets both slowly close in. This is not a medical measurement.»
try: «Grafiği aç ve parmağını daha az bastır: sinyal küçülür, eşik birkaç saniyede ona uyar.¦Open the plotter and press less hard: the signal gets smaller and the threshold follows within a few seconds.»
---
const unsigned long «ORNEK¦SAMPLE» = 5;       // ms
const unsigned long «ARA¦REFRACTORY» = 300;  // «ms. Dakikada 200'den hızlı atım beklenmez; ikinci tepecik sayılmasın.¦ms. No more than 200 beats a minute are expected; the second small peak must not count.»
const int «EN_AZ¦SMALLEST» = 20;              // «Bundan küçük dalga gürültüdür.¦A wave smaller than this is noise.»

float «tepe¦peak» = 0, «cukur¦valley» = 1023;
bool «ustunde¦above» = false;
unsigned long «sonAtim¦lastBeat» = 0;
int «sure¦gap»[4] = {0, 0, 0, 0}, «adet¦count» = 0;

// «Son dört aralığın ortalamasından dakikadaki atım; henüz yoksa 0¦Beats per minute from the mean of the last four gaps; 0 if there are not enough yet»
int «nabiz¦rate»() {
  if («adet¦count» < 4) return 0;
  return 60000L * 4 / ((long)«sure¦gap»[0] + «sure¦gap»[1] + «sure¦gap»[2] + «sure¦gap»[3]);
}

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  static unsigned long «sonraki¦next» = 0;
  static byte n = 0;
  unsigned long t = millis();
  if (t - «sonraki¦next» < «ORNEK¦SAMPLE») return;
  «sonraki¦next» = t;
  int x = analogRead(A0);

  // «Zarf: dışarı taşan değere hemen uyar, yoksa her ölçümde farkın 1/400'ü kadar içeri çekilir.¦The envelope: it follows a value outside at once, otherwise it closes in by 1/400 of the difference each time.»
  float «fark¦height» = «tepe¦peak» - «cukur¦valley»;
  «tepe¦peak» = max((float)x, «tepe¦peak» - «fark¦height» / 400);
  «cukur¦valley» = min((float)x, «cukur¦valley» + «fark¦height» / 400);
  «fark¦height» = «tepe¦peak» - «cukur¦valley»;
  int «esik¦threshold» = «cukur¦valley» + «fark¦height» * 0.6;

  if («fark¦height» < «EN_AZ¦SMALLEST» || t - «sonAtim¦lastBeat» > 2500) «adet¦count» = 0;  // «Parmak yok ya da kaydı¦No finger, or it has moved»

  if (!«ustunde¦above» && x > «esik¦threshold» && «fark¦height» >= «EN_AZ¦SMALLEST» && t - «sonAtim¦lastBeat» > «ARA¦REFRACTORY») {
    «ustunde¦above» = true;
    if (t - «sonAtim¦lastBeat» < 2500) «sure¦gap»[«adet¦count»++ % 4] = t - «sonAtim¦lastBeat»;
    if («adet¦count» >= 400) «adet¦count» = 4;  // «4'ün katından 4'e: sıra bozulmaz.¦From a multiple of 4 to 4, so the order stays.»
    «sonAtim¦lastBeat» = t;
  } else if (x < «esik¦threshold» - «fark¦height» / 10) {
    «ustunde¦above» = false;
  }
  digitalWrite(LED_BUILTIN, «ustunde¦above» && t - «sonAtim¦lastBeat» < 100);

  if (++n < 10) return;  // «Her 50 ms'de bir yaz.¦Print every 50 ms.»
  n = 0;
  Serial.print("«sinyal¦signal»:");
  Serial.print(x);
  Serial.print(" «esik¦threshold»:");
  Serial.print(«esik¦threshold»);
  Serial.print(" «nabiz¦rate»:");
  Serial.println(«nabiz¦rate»());  // «0: henüz bulunamadı, parmağını koy ve kıpırdatma.¦0: not found yet, put your finger on it and keep still.»
}
