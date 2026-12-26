name: «Yazilim_Zamanlayici¦Software_Timer»
title: «“Üç saniye sonra şunu yap”¦“Do this in three seconds”»
cat: design
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «sonra() bir işlevi bir kez, surekli() düzenli olarak çağırır; iptal() vazgeçer. Merdiven ışığı böyle birkaç satıra iner: düğme ışığı yakar ve söndürme işini üç saniye sonraya yazar.¦after() calls a function once, every() calls it again and again, cancel() changes its mind. A staircase light then takes a few lines: the button switches it on and books the switching off for three seconds later.»
try: «Işık yanarken düğmeye yeniden bas: eski zamanlayıcı iptal olur, süre baştan başlar. iptal satırını sil ve farkı gör.¦Press the button again while the light is on: the old timer is cancelled and the time starts over. Delete the cancel line and see the difference.»
---
#ifndef LED_BUILTIN
#define LED_BUILTIN 2  // «Bazı ESP32 kartlarında tanımlı değildir.¦Some ESP32 boards do not define it.»
#endif

typedef void (*«Is¦Job»)();
struct «Zamanlayici¦Timer» {
  «Is¦Job» «is¦job»;                    // «Boş yer: nullptr¦Free slot: nullptr»
  unsigned long «bas¦start», «sure¦length»;
  bool «surekli¦repeat»;
} «yerler¦slots»[6];

const int «DUGME¦BUTTON» = 2;
int «sonduren¦offTimer» = -1;

int «kur¦book»(unsigned long ms, «Is¦Job» «is¦job», bool «surekli¦repeat») {
  for (int i = 0; i < 6; i++) {
    if («yerler¦slots»[i].«is¦job») continue;
    «yerler¦slots»[i] = {«is¦job», millis(), ms, «surekli¦repeat»};
    return i;
  }
  return -1;  // «Yer kalmadı.¦No free slot.»
}
int «sonra¦after»(unsigned long ms, «Is¦Job» «is¦job») { return «kur¦book»(ms, «is¦job», false); }
int «surekli¦every»(unsigned long ms, «Is¦Job» «is¦job») { return «kur¦book»(ms, «is¦job», true); }

void «iptal¦cancel»(int &«no¦id») {
  if («no¦id» >= 0) «yerler¦slots»[«no¦id»].«is¦job» = nullptr;
  «no¦id» = -1;  // «Eski numara, yeri sonra alan başka bir işi silmesin.¦An old number must not cancel whoever gets the slot next.»
}

void «zamanlayicilariYurut¦runTimers»() {
  for («Zamanlayici¦Timer» &z : «yerler¦slots») {
    if (!z.«is¦job» || millis() - z.«bas¦start» < z.«sure¦length») continue;
    «Is¦Job» «is¦job» = z.«is¦job»;
    if (z.«surekli¦repeat») z.«bas¦start» += z.«sure¦length»;
    else z.«is¦job» = nullptr;  // «Yer önce boşalır; işlev yeni bir zamanlayıcı kurabilir.¦Free the slot first: the function may book a new timer.»
    «is¦job»();
  }
}

void «isigiSondur¦lightOff»() {
  «sonduren¦offTimer» = -1;
  digitalWrite(LED_BUILTIN, LOW);
  Serial.println("«isik sondu¦light off»");
}
void «isigiYak¦lightOn»() {
  «iptal¦cancel»(«sonduren¦offTimer»);
  «sonduren¦offTimer» = «sonra¦after»(3000, «isigiSondur¦lightOff»);
  digitalWrite(LED_BUILTIN, HIGH);
  Serial.println("«isik yandi¦light on»");
}
void «saniyeYaz¦showSeconds»() {
  Serial.println(millis() / 1000);
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  «surekli¦every»(1000, «saniyeYaz¦showSeconds»);
}

void loop() {
  static bool «onceki¦last» = false;
  «zamanlayicilariYurut¦runTimers»();
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«onceki¦last») «isigiYak¦lightOn»();
  «onceki¦last» = «basili¦pressed»;
  delay(10);  // «Düğme titreşimini atlar.¦Skips the bounce of the button.»
}
