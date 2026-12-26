name: «Akim_Olcme¦Current_Meter»
title: «Akım ölçme (ACS712)¦Measure current (ACS712)»
cat: sensors
boards: avr
parts: «ACS712 modülü, 5 A'lik (05B); pilli bir devre¦ACS712 module, 5 A type (05B); a circuit with a battery»
wiring: «VCC → 5V, OUT → A0, GND → GND. Ölçülecek akım vidalı uçlardan geçer. Pil ya da adaptörle dene, şebeke gerilimine bağlama.¦VCC → 5V, OUT → A0, GND → GND. The current to be measured flows through the screw terminals. Test it with a battery or an adapter, never with mains voltage.»
about: «Algılayıcı akım yokken beslemenin yarısını verir; akım bu değeri yönüne göre yukarı ya da aşağı iter. Tam sıfır noktası parçadan parçaya değiştiği için açılışta ölçülür.¦Without current the sensor gives half of the supply; current pushes this up or down, depending on its direction. The exact zero point differs from part to part, so it is measured at the start.»
try: «Önce bir lamba, sonra ona paralel aynı lambadan bir tane daha bağla: akım iki katına çıkar.¦Connect one lamp, then a second one of the same kind in parallel: the current doubles.»
---
const float «DUYARLILIK¦SENSITIVITY» = 0.185;  // «Amper başına volt. 20 A'lik modülde 0.100, 30 A'likte 0.066¦Volts per ampere. 0.100 for the 20 A module, 0.066 for the 30 A one»
const float «EN_COK¦MAXIMUM» = 5;
float «sifir¦zero»;

// «100 ms boyunca ortalama alır; motorun hızlı dalgalanması kaybolur.¦Averages for 100 ms, which removes the fast ripple of a motor.»
float «ortalama¦average»() {
  unsigned long «bas¦start» = millis(), «toplam¦sum» = 0;
  unsigned int n = 0;
  while (millis() - «bas¦start» < 100) {
    «toplam¦sum» += analogRead(A0);
    n++;
  }
  return («toplam¦sum» * 1.0) / n;
}

void setup() {
  Serial.begin(115200);
  «sifir¦zero» = «ortalama¦average»();  // «Bu sırada akım geçmemeli.¦No current may flow at this moment.»
  if (abs(«sifir¦zero» - 512) > 50)
    Serial.println("«Sifir noktasi tuhaf: algilayici bagli mi, akim mi geciyor?¦Strange zero point: is the sensor connected, is current flowing?»");
}

void loop() {
  // «Besleme tam 5 V olmasa da sonuç doğrudur: algılayıcının çıkışı da ölçüm de beslemeyle birlikte değişir.¦Right even if the supply is not exactly 5 V: the output of the sensor and the measurement both follow the supply.»
  float «amper¦ampere» = («ortalama¦average»() - «sifir¦zero») * 5 / 1024 / «DUYARLILIK¦SENSITIVITY»;
  if (abs(«amper¦ampere») > «EN_COK¦MAXIMUM») {
    Serial.println("«Akim bu modulun olcu sinirinin disinda¦Current is beyond the range of this module»");
  } else {
    Serial.print("«amper¦ampere»:");
    Serial.println(«amper¦ampere», 2);
  }
  delay(150);
}
