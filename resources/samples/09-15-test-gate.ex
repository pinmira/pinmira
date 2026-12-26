name: «Kapi_Testi¦Gate_Test»
title: «Birim test: garaj kapısının durum makinesi¦Unit tests for a driveway gate»
cat: design
boards: avr,pico
parts: «Düğme, ışık bariyeri ve 2 sınır anahtarı (yerine 3 düğme de olur), 2 LED, 2 adet 220 Ω direnç¦Push button, light barrier and 2 limit switches (3 buttons will do), 2 LEDs, 2 resistors of 220 Ω»
wiring: «Pin 2 → düğme, 3 → bariyer, 4 → açık anahtarı, 5 → kapalı anahtarı, her birinin öbür ucu GND. Pin 8 → direnç → yukarı LED'i → GND, pin 9 → direnç → aşağı LED'i → GND¦Pin 2 → button, 3 → barrier, 4 → open switch, 5 → closed switch, all others ends to GND. Pin 8 → resistor → up LED → GND, pin 9 → resistor → down LED → GND»
about: «Kapının kuralları pinlere ve millis() işlevine dokunmaz; girişleri ve saati dışarıdan alır. Bu yüzden “30 saniye sonra kapanır” ve “önüne biri geçerse geri açılır” gibi kurallar kapı olmadan, bir an içinde sınanır.¦The rules of the gate never touch pins or millis(); inputs and time are handed in. So rules like “closes after 30 seconds” and “opens again when somebody is in the way” are tested in an instant, without a gate.»
try: «“Simülatör ve testler” panelinde testleri çalıştır. Sonra .cpp dosyasındaki engel kuralını sil: hangi testin haber verdiğine bak.¦Run the tests in the “Simulator and tests” panel. Then delete the rule for the obstacle in the .cpp file and see which test tells you.»
---
#include "«kapi¦gate».h"

«Kapi¦Gate» «kapi¦gate»;
const int «DUGME¦BUTTON» = 2, «BARIYER¦BARRIER» = 3, «ACIK_ANAHTARI¦OPEN_SWITCH» = 4, «KAPALI_ANAHTARI¦CLOSED_SWITCH» = 5, «YUKARI¦UP» = 8, «ASAGI¦DOWN» = 9;
const char *const «AD¦NAME»[] = {"«kapali¦closed»", "«aciliyor¦opening»", "«acik¦open»", "«kapaniyor¦closing»", "«ariza¦fault»"};

void setup() {
  Serial.begin(115200);
  pinMode(«YUKARI¦UP», OUTPUT);
  pinMode(«ASAGI¦DOWN», OUTPUT);
  for (int pin = «DUGME¦BUTTON»; pin <= «KAPALI_ANAHTARI¦CLOSED_SWITCH»; pin++) pinMode(pin, INPUT_PULLUP);
}

void loop() {
  static bool «onceki¦last» = false;
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  «Girisler¦Inputs» g;
  g.«dugme¦button» = «basili¦pressed» && !«onceki¦last»;  // «Yalnız basıldığı an¦Only the moment of the press»
  g.«engel¦obstacle» = digitalRead(«BARIYER¦BARRIER») == LOW;
  g.«tamAcik¦fullyOpen» = digitalRead(«ACIK_ANAHTARI¦OPEN_SWITCH») == LOW;
  g.«tamKapali¦fullyClosed» = digitalRead(«KAPALI_ANAHTARI¦CLOSED_SWITCH») == LOW;
  «onceki¦last» = «basili¦pressed»;

  «Durum¦State» «eski¦before» = «kapi¦gate».«durum¦state»();
  «kapi¦gate».«guncelle¦update»(g, millis());
  digitalWrite(«YUKARI¦UP», «kapi¦gate».motor() > 0);
  digitalWrite(«ASAGI¦DOWN», «kapi¦gate».motor() < 0);
  if («kapi¦gate».«durum¦state»() != «eski¦before») Serial.println(«AD¦NAME»[(byte)«kapi¦gate».«durum¦state»()]);
  delay(20);
}
--- «kapi¦gate».h
#pragma once
#include <Arduino.h>

enum class «Durum¦State» : byte { «KAPALI¦CLOSED», «ACILIYOR¦OPENING», «ACIK¦OPEN», «KAPANIYOR¦CLOSING», «ARIZA¦FAULT» };

struct «Girisler¦Inputs» {
  bool «dugme¦button» = false, «engel¦obstacle» = false, «tamAcik¦fullyOpen» = false, «tamKapali¦fullyClosed» = false;
};

class «Kapi¦Gate» {
 public:
  static const unsigned long «YOL_SURESI¦TRAVEL_LIMIT» = 20000, «ACIK_KALMA¦STAY_OPEN» = 30000;  // ms
  void «guncelle¦update»(const «Girisler¦Inputs» &g, unsigned long «simdi¦now»);
  «Durum¦State» «durum¦state»() const { return _«durum¦state»; }
  int motor() const;  // «1 yukarı, -1 aşağı, 0 dur¦1 up, -1 down, 0 stop»

 private:
  void «gec¦enter»(«Durum¦State» «yeni¦next», unsigned long «simdi¦now»);
  «Durum¦State» _«durum¦state» = «Durum¦State»::«KAPALI¦CLOSED»;
  unsigned long _«giris¦entered» = 0;
};
--- «kapi¦gate».cpp
#include "«kapi¦gate».h"

void «Kapi¦Gate»::«gec¦enter»(«Durum¦State» «yeni¦next», unsigned long «simdi¦now») {
  _«durum¦state» = «yeni¦next»;
  _«giris¦entered» = «simdi¦now»;
}

int «Kapi¦Gate»::motor() const {
  if (_«durum¦state» == «Durum¦State»::«ACILIYOR¦OPENING») return 1;
  if (_«durum¦state» == «Durum¦State»::«KAPANIYOR¦CLOSING») return -1;
  return 0;
}

void «Kapi¦Gate»::«guncelle¦update»(const «Girisler¦Inputs» &g, unsigned long «simdi¦now») {
  unsigned long «gecen¦passed» = «simdi¦now» - _«giris¦entered»;
  switch (_«durum¦state») {
    case «Durum¦State»::«KAPALI¦CLOSED»:
    case «Durum¦State»::«ARIZA¦FAULT»:
      if (g.«dugme¦button») «gec¦enter»(«Durum¦State»::«ACILIYOR¦OPENING», «simdi¦now»);
      break;
    case «Durum¦State»::«ACILIYOR¦OPENING»:
      if (g.«tamAcik¦fullyOpen») «gec¦enter»(«Durum¦State»::«ACIK¦OPEN», «simdi¦now»);
      else if («gecen¦passed» > «YOL_SURESI¦TRAVEL_LIMIT») «gec¦enter»(«Durum¦State»::«ARIZA¦FAULT», «simdi¦now»);
      break;
    case «Durum¦State»::«ACIK¦OPEN»:
      if (g.«engel¦obstacle») _«giris¦entered» = «simdi¦now»;  // «Önünde biri varken süre işlemez.¦Time stands still while somebody is in the way.»
      else if (g.«dugme¦button» || «gecen¦passed» > «ACIK_KALMA¦STAY_OPEN») «gec¦enter»(«Durum¦State»::«KAPANIYOR¦CLOSING», «simdi¦now»);
      break;
    case «Durum¦State»::«KAPANIYOR¦CLOSING»:
      // «Güvenlik kuralı ilk sırada: engel, sınır anahtarından önce gelir.¦The safety rule comes first: an obstacle counts before the limit switch.»
      if (g.«engel¦obstacle» || g.«dugme¦button») «gec¦enter»(«Durum¦State»::«ACILIYOR¦OPENING», «simdi¦now»);
      else if (g.«tamKapali¦fullyClosed») «gec¦enter»(«Durum¦State»::«KAPALI¦CLOSED», «simdi¦now»);
      else if («gecen¦passed» > «YOL_SURESI¦TRAVEL_LIMIT») «gec¦enter»(«Durum¦State»::«ARIZA¦FAULT», «simdi¦now»);
      break;
  }
}
--- tests/«kapi_testi¦gate_test»/«kapi_testi¦gate_test».ino
#include "pinmira_test.h"
#include "«kapi¦gate».h"

const «Girisler¦Inputs» «HICBIRI¦NOTHING»;
«Girisler¦Inputs» «dugme¦button»() { «Girisler¦Inputs» g; g.«dugme¦button» = true; return g; }
«Girisler¦Inputs» «engel¦obstacle»() { «Girisler¦Inputs» g; g.«engel¦obstacle» = true; return g; }
«Girisler¦Inputs» «tamAcik¦fullyOpen»() { «Girisler¦Inputs» g; g.«tamAcik¦fullyOpen» = true; return g; }
«Girisler¦Inputs» «tamKapali¦fullyClosed»() { «Girisler¦Inputs» g; g.«tamKapali¦fullyClosed» = true; return g; }

// «Verilen anda tam açılmış bir kapı¦A gate that is fully open at the given time»
«Kapi¦Gate» «acikKapi¦openGate»(unsigned long t) {
  «Kapi¦Gate» k;
  k.«guncelle¦update»(«dugme¦button»(), t);
  k.«guncelle¦update»(«tamAcik¦fullyOpen»(), t);
  return k;
}

TEST(«dugme_kapiyi_acar_ve_anahtarda_durur¦button_opens_and_switch_stops») {
  «Kapi¦Gate» k;
  k.«guncelle¦update»(«HICBIRI¦NOTHING», 0);
  CHECK_EQ(k.motor(), 0);
  k.«guncelle¦update»(«dugme¦button»(), 100);
  CHECK_EQ(k.motor(), 1);
  k.«guncelle¦update»(«tamAcik¦fullyOpen»(), 9000);
  CHECK(k.«durum¦state»() == «Durum¦State»::«ACIK¦OPEN»);
  CHECK_EQ(k.motor(), 0);
}

TEST(«otuz_saniye_sonra_kapanir¦closes_after_thirty_seconds») {
  «Kapi¦Gate» k = «acikKapi¦openGate»(0);
  k.«guncelle¦update»(«HICBIRI¦NOTHING», 30000);
  CHECK_EQ(k.motor(), 0);
  k.«guncelle¦update»(«HICBIRI¦NOTHING», 30001);
  CHECK_EQ(k.motor(), -1);
  k.«guncelle¦update»(«tamKapali¦fullyClosed»(), 38000);
  CHECK(k.«durum¦state»() == «Durum¦State»::«KAPALI¦CLOSED»);
}

TEST(«engel_kapanan_kapiyi_geri_acar¦obstacle_reverses_a_closing_gate») {
  «Kapi¦Gate» k = «acikKapi¦openGate»(0);
  k.«guncelle¦update»(«dugme¦button»(), 1000);
  CHECK_EQ(k.motor(), -1);
  k.«guncelle¦update»(«engel¦obstacle»(), 2000);
  CHECK_EQ(k.motor(), 1);
}

TEST(«onunde_biri_varken_kapanmaz¦does_not_close_on_somebody») {
  «Kapi¦Gate» k = «acikKapi¦openGate»(0);
  k.«guncelle¦update»(«engel¦obstacle»(), 29000);
  k.«guncelle¦update»(«HICBIRI¦NOTHING», 31000);
  CHECK_EQ(k.motor(), 0);
}

TEST(«anahtar_gelmezse_motor_durur¦motor_stops_when_a_switch_never_comes») {
  «Kapi¦Gate» k;
  k.«guncelle¦update»(«dugme¦button»(), 0);
  k.«guncelle¦update»(«HICBIRI¦NOTHING», 20001);
  CHECK(k.«durum¦state»() == «Durum¦State»::«ARIZA¦FAULT»);
  CHECK_EQ(k.motor(), 0);
}

TEST(«millis_basa_donunce_sasirmaz¦survives_millis_starting_over») {
  «Kapi¦Gate» k = «acikKapi¦openGate»(0xFFFFFF00);  // «Başa dönmeden 256 ms önce¦256 ms before it starts over»
  k.«guncelle¦update»(«HICBIRI¦NOTHING», 0xFFFFFFF0);
  CHECK_EQ(k.motor(), 0);
  k.«guncelle¦update»(«HICBIRI¦NOTHING», 1000);
  CHECK_EQ(k.motor(), 0);
  k.«guncelle¦update»(«HICBIRI¦NOTHING», 30000);
  CHECK_EQ(k.motor(), -1);
}

void setup() {
  Serial.begin(115200);
  pinmira::run();
}

void loop() {}
