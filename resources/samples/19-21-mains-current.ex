name: «Sebeke_Akimi¦Mains_Current»
title: «Bir cihaz ne kadar akım çekiyor? (teli kesmeden, SCT-013 kıskacıyla)¦How much current does an appliance draw? (without cutting a wire, SCT-013 clamp)»
cat: sensors
parts: «SCT-013-030 akım kıskacı (30 A, 1 V çıkışlı, yük direnci içinde), 3,5 mm jak soketi, 2 adet 10 kΩ direnç, 10 µF kondansatör; iki teli ayrılmış hazır bir uzatma kablosu¦SCT-013-030 current clamp (30 A, 1 V output, with its load resistor inside), 3.5 mm jack socket, 2 resistors of 10 kΩ, 10 µF capacitor; an extension lead whose two wires can be reached separately»
wiring: «DİKKAT, ŞEBEKE: Kıskaç yalnız YALITILMIŞ bir telin çevresine takılır. Hiçbir kabloyu soyma, kesme, prizi ya da panoyu açma; tek teli dışarıda olan bir ara kabloyu elektrikçiye yaptır. Kıskaçtan TEK tel geçer: iki tel birden geçerse sonuç sıfırdır. 5V → 10 kΩ → ORTA → 10 kΩ → GND; 10 µF (+ ucu ORTA'da) ORTA ile GND arasına. Jakın bir ucu → ORTA, öbür ucu → A0. Önce bu devreyi kur ve fişi jaka tak; kıskacı telin çevresine en son kapat.¦CAREFUL, MAINS: The clamp only goes round an INSULATED wire. Do not strip or cut any cable and do not open a socket or a fuse box; let an electrician make a lead with one wire on the outside. Only ONE wire goes through the clamp: with both of them the result is zero. 5V → 10 kΩ → MIDDLE → 10 kΩ → GND; 10 µF (+ at MIDDLE) between MIDDLE and GND. One contact of the jack → MIDDLE, the other → A0. Build this circuit and plug in the clamp first; close it round the wire last of all.»
about: «Kıskaç, telin çevresindeki manyetik alanı toplar; devreye hiç dokunmaz. Çıkışı artı ve eksiye sallanır, bu yüzden iki direnç sıfır noktasını beslemenin ortasına taşır. Şebeke akımının ortalaması hep sıfırdır; ısıtan değeri karelerin ortalaması (RMS) verir. 200 ms, hem 50 hem 60 Hz'te tam sayıda dalga eder.¦The clamp collects the magnetic field around the wire and never touches the circuit. Its output swings above and below zero, so two resistors move the zero point to the middle of the supply. The average of mains current is always zero; the mean of the squares (RMS) gives the value that does the heating. 200 ms hold a whole number of waves at 50 Hz and at 60 Hz.»
try: «Su ısıtıcısını, sonra bekleme hâlindeki bir televizyonu ölç: ikincide 0 görürsün, çünkü bu devre 0,2 A'in (50 VA) altını ayıramaz. Teli kıskaçtan iki tur geçirirsen okunan değer iki katına çıkar: küçük akımları böyle ölç ve sonucu ikiye böl. Kıskacı bağlı değilken telden çıkar.¦Measure a kettle, then a television on standby: you see 0 for the second, because this circuit cannot tell anything below 0.2 A (50 VA). Lead the wire through the clamp twice and the reading doubles: a trick for small currents; divide the result by two. Take the clamp off the wire while it is not connected.»
---
// «Kıskacın üstünde yazan oran: 1 V çıkış kaç amper?¦The ratio printed on the clamp: how many amperes for 1 V?»
// «100 A : 50 mA yazan SCT-013-000'ın içinde yük direnci yoktur: kıskaç telde değilken jakın iki ucuna 22 ohm lehimle, buraya 2000 / 22 = 90.9 yaz.¦The SCT-013-000, marked 100 A : 50 mA, has no load resistor inside: solder 22 ohm across the jack while the clamp is off the wire and put 2000 / 22 = 90.9 here.»
// «Kıskacı yük direnci olmadan ya da fişi çekiliyken hiçbir zaman telde bırakma: uçlarında yüksek gerilim oluşur.¦Never leave a clamp on a wire without its load resistor or while it is unplugged: a high voltage builds up at its ends.»
const float «AMPER_VOLT¦AMPS_PER_VOLT» = 30;
const float «BESLEME¦SUPPLY» = 5.0;    // «Kartının pin gerilimi: 5 ya da 3.3¦Pin voltage of your board: 5 or 3.3»
const float «SEBEKE¦MAINS» = 230;      // «V; ölçülmez, varsayılır.¦V; assumed, not measured.»

void setup() {
  Serial.begin(115200);
}

void loop() {
  static float kvah = 0;
  static unsigned long «son¦last» = millis();

  // «Karelerin ortalamasından ortalamanın karesi çıkarılır: sıfır noktasının tam nerede olduğunu bilmek gerekmez.¦Mean of the squares minus the square of the mean: no need to know exactly where the zero point is.»
  float «toplam¦sum» = 0, «kare¦squares» = 0;
  unsigned long n = 0, «bas¦start» = micros();
  while (micros() - «bas¦start» < 200000UL) {
    float x = analogRead(A0) - 512;
    «toplam¦sum» += x;
    «kare¦squares» += x * x;
    n++;
  }
  float «orta¦mean» = «toplam¦sum» / n;
  float «adimlar¦steps» = sqrt(max(«kare¦squares» / n - «orta¦mean» * «orta¦mean», 0.0f));
  if (fabs(«orta¦mean») > 100) {
    Serial.println("«orta nokta kaymis: iki 10 kohm direnc bagli mi?¦the middle is off: are the two 10 kohm resistors in place?»");
    delay(1000);
    return;
  }

  float «amper¦ampere» = «adimlar¦steps» * «BESLEME¦SUPPLY» / 1023 * «AMPER_VOLT¦AMPS_PER_VOLT»;
  if («adimlar¦steps» < 1.5) «amper¦ampere» = 0;  // «ADC'nin kendi titremesi; bunun altı ölçülemez.¦The trembling of the ADC itself; nothing below it can be measured.»

  unsigned long «simdi¦now» = millis();
  float «saat¦hours» = («simdi¦now» - «son¦last») / 3600000.0;
  «son¦last» = «simdi¦now»;
  kvah += «amper¦ampere» * «SEBEKE¦MAINS» / 1000 * «saat¦hours»;

  // «VA, watt değildir: motorda ve ucuz adaptörde watt daha düşüktür. Gerçek watt için gerilimi de ölçmek gerekir.¦VA is not the same as watts: motors and cheap adapters use fewer watts. True watts need the voltage to be measured as well.»
  Serial.print("A:");
  Serial.print(«amper¦ampere», 2);
  Serial.print(" VA:");
  Serial.print(«amper¦ampere» * «SEBEKE¦MAINS», 0);
  Serial.print(" kVAh:");
  Serial.println(kvah, 4);
  delay(800);
}
