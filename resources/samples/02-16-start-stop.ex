name: «Baslat_Durdur¦Start_Stop»
title: «Başlat ve durdur düğmeleri¦Start and stop buttons»
cat: digital
parts: «Başlat düğmesi (basınca kapanan), durdur düğmesi (basınca açılan), LED, 220 Ω direnç¦Start button (closes when pressed), stop button (opens when pressed), LED, 220 Ω resistor»
wiring: «Pin 2 → başlat düğmesi → GND, pin 3 → durdur düğmesi → GND, pin 8 → direnç → LED → GND. Denerken durdur düğmesi yerine pin 3 ile GND arasına bir kablo tak ve çek.¦Pin 2 → start button → GND, pin 3 → stop button → GND, pin 8 → resistor → LED → GND. For a test, use a wire from pin 3 to GND instead of the stop button and pull it out.»
about: «Makinelerdeki kural şudur: başlat bir kez basılınca tutar, durdur her zaman kazanır ve elektrik kesilip gelince makine kendiliğinden çalışmaz. Durdur düğmesi dinlenirken kapalıdır; kablosu koparsa da makine durur.¦The rule on machines: start holds after one press, stop always wins, and after a power cut the machine does not start by itself. The stop button is closed at rest, so a broken wire stops the machine, too.»
try: «İki düğmeye birden bas. Sonra satırı (calisiyor && !durdur) || baslat yap: artık başlat kazanır ve makineyi durduramazsın.¦Press both buttons. Then change the line to (running && !stop) || start: now start wins and you cannot stop the machine.»
---
const int «BASLAT¦START» = 2, «DURDUR¦STOP» = 3, MOTOR = 8;
bool «calisiyor¦running» = false;

void setup() {
  pinMode(«BASLAT¦START», INPUT_PULLUP);
  pinMode(«DURDUR¦STOP», INPUT_PULLUP);
  pinMode(MOTOR, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  bool «baslat¦start» = digitalRead(«BASLAT¦START») == LOW;
  bool «durdur¦stop» = digitalRead(«DURDUR¦STOP») == HIGH;  // «Basıldı ya da kablo koptu¦Pressed, or the wire is broken»

  // «Bütün mantık bu satırda: çalışıyorsa ya da başlatıldıysa çalış, ama durdur varsa asla.¦All of the logic is in this line: run if it was running or is started, but never while stop is active.»
  bool «yeni¦next» = («calisiyor¦running» || «baslat¦start») && !«durdur¦stop»;

  static int «oncekiNeden¦lastReason» = -1;
  int «neden¦reason» = «yeni¦next» ? 0 : «durdur¦stop» ? 1 : 2;
  if («neden¦reason» != «oncekiNeden¦lastReason») {
    «oncekiNeden¦lastReason» = «neden¦reason»;
    const char *const «YAZI¦TEXT»[] = {"«calisiyor¦running»", "«durdu: durdur basili ya da kablosu kopuk¦stopped: stop is pressed or its wire is broken»", "«hazir, baslat bekleniyor¦ready, waiting for start»"};
    Serial.println(«YAZI¦TEXT»[«neden¦reason»]);
  }
  «calisiyor¦running» = «yeni¦next»;
  digitalWrite(MOTOR, «calisiyor¦running» ? HIGH : LOW);
  delay(5);
}
