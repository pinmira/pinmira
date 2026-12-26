name: «Role_Koruma¦Relay_Protection»
title: «Röle: en kısa açık ve kapalı süre¦Relay with minimum on and off times»
cat: motors
parts: «Tek kanallı 5 V röle modülü, düğme, ayrı 5 V besleme¦5 V relay module with one channel, button, separate 5 V supply»
wiring: «IN → pin 7, modülün VCC'si → ayrı 5 V besleme, GND'ler birleşik. Pin 2 → düğme → GND. Yük COM ile NO uçlarından geçer: denerken pil ya da adaptörle çalışan bir lamba kullan, şebekeyi bir elektrikçiye bırak. İki bobinli mandallı rölede: KUR bobini pin 7'den, SIL bobini pin 8'den, her biri kendi transistörü ve diyoduyla sürülür.¦IN → pin 7, VCC of the module → separate 5 V supply, all GND connected. Pin 2 → button → GND. The load goes through COM and NO: for a test use a lamp that runs on a battery or an adapter, and leave mains wiring to an electrician. For a latching relay with two coils: pin 7 drives the coil that sets and pin 8 (RESET_COIL) the one that resets, each through its own transistor and diode.»
about: «Buzdolabı ya da klima kompresörü kısa aralıklarla açılıp kapanırsa bozulur, rölenin kontağı da çabuk aşınır. Program isteği hemen not eder ama röleyi ancak en kısa süre dolunca değiştirir.¦The compressor of a fridge or air conditioner breaks when it is switched on and off too quickly, and the contact of the relay wears out. The program notes the request at once, but switches the relay only when the shortest time has passed.»
try: «Düğmeye arka arkaya bas ve “istek” ile “röle” satırlarını karşılaştır. Rölen ters çalışıyorsa ROLE_ACIK ile ROLE_KAPALI değerlerini değiş tokuş et.¦Press the button several times in a row and compare the “request” and “relay” lines. If your relay works the other way round, swap RELAY_ON and RELAY_OFF.»
---
const int «ROLE¦RELAY» = 7, «DUGME¦BUTTON» = 2;
const int «ROLE_ACIK¦RELAY_ON» = LOW, «ROLE_KAPALI¦RELAY_OFF» = HIGH;  // «Çoğu röle modülü LOW ile çeker.¦Most relay modules switch on with LOW.»
const bool «MANDALLI¦LATCHING» = false;       // «true: iki bobinli röle. Konumunu akımsız korur, yalnız değişirken 30 ms akım çeker; pilli işler için iyidir.¦true: a relay with two coils. It keeps its position without current and takes some for 30 ms only when it changes; good on batteries.»
const int «SIL¦RESET_COIL» = 8;
const unsigned long «EN_AZ_ACIK¦MIN_ON» = 2000, «EN_AZ_KAPALI¦MIN_OFF» = 4000;  // «Gerçek bir kompresörde dakikalar: ürünün kitapçığına bak.¦Minutes for a real compressor: see its manual.»

bool «istek¦wanted» = false, «calisiyor¦running» = false, «basiliydi¦wasPressed» = false;
unsigned long «degisim¦changedAt» = 0;  // «0: açılıştan sonra da beklenir; elektrik kesintisi de bir kapanmadır.¦0: it also waits after power-up, because a power cut is a switch-off, too.»

void «roleYaz¦setRelay»(bool «acik¦on») {
  if (!«MANDALLI¦LATCHING») {
    digitalWrite(«ROLE¦RELAY», «acik¦on» ? «ROLE_ACIK¦RELAY_ON» : «ROLE_KAPALI¦RELAY_OFF»);
    return;
  }
  int «bobin¦coil» = «acik¦on» ? «ROLE¦RELAY» : «SIL¦RESET_COIL»;
  digitalWrite(«bobin¦coil», HIGH);
  delay(30);
  digitalWrite(«bobin¦coil», LOW);  // «İki bobine birden asla akım verme.¦Never power both coils at once.»
}

void setup() {
  digitalWrite(«ROLE¦RELAY», «MANDALLI¦LATCHING» ? LOW : «ROLE_KAPALI¦RELAY_OFF»);  // «Önce değer, sonra çıkış: röle açılışta çekip bırakmaz.¦First the value, then the output: the relay does not click at start-up.»
  pinMode(«ROLE¦RELAY», OUTPUT);
  if («MANDALLI¦LATCHING») pinMode(«SIL¦RESET_COIL», OUTPUT);
  «roleYaz¦setRelay»(false);  // «Mandallı röle kesintiden önceki konumunda kalmıştır; ESP32 de pinMode() öncesinde yazılan değeri yok sayar. İkisi de bilinen bir yerden başlasın.¦A latching relay is still where it was before the power cut, and an ESP32 ignores a value written before pinMode(). Let both start from a known position.»
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
}

void loop() {
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«basiliydi¦wasPressed») {
    «istek¦wanted» = !«istek¦wanted»;
    Serial.println(«istek¦wanted» ? "«istek: ac¦request: on»" : "«istek: kapat¦request: off»");
  }
  «basiliydi¦wasPressed» = «basili¦pressed»;

  unsigned long «gecen¦elapsed» = millis() - «degisim¦changedAt»;
  if («istek¦wanted» != «calisiyor¦running» && «gecen¦elapsed» >= («calisiyor¦running» ? «EN_AZ_ACIK¦MIN_ON» : «EN_AZ_KAPALI¦MIN_OFF»)) {
    «calisiyor¦running» = «istek¦wanted»;
    «degisim¦changedAt» = millis();
    «roleYaz¦setRelay»(«calisiyor¦running»);
    Serial.print(«calisiyor¦running» ? "  «role ACIK¦relay ON»" : "  «role KAPALI¦relay OFF»");
    Serial.print(" (");
    Serial.print(«gecen¦elapsed»);
    Serial.println(" ms)");
  }
  delay(20);
}
