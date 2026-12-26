name: «Modemle_Konus¦Talk_To_A_Modem»
title: «AT komutlu modülle konuş, SMS yolla¦Talk to a module with AT commands, send a text message»
cat: serial
boards: avr, megaavr, samd, renesas_uno, pico, esp32
parts: «Deneme için hiçbir şey. Gerçekte: AT komutlu GSM ya da 4G modülü ve anteni, PIN sorusu kapatılmış SIM kart, modülün akımını verebilen ayrı besleme (örneğin SIM800L: 3,4-4,4 V, kısa süreli 2 A), düğme¦Nothing for the test. For real: a GSM or 4G module with AT commands and its antenna, a SIM card with the PIN question switched off, a supply of its own that can give the current (a SIM800L, for example: 3.4-4.4 V, 2 A for short moments), a push button»
wiring: «Modül TX → kartın RX'i, modül RX → kartın TX'i (Uno R3 ve klasik Nano'da pin 4 ve 3, ESP32'de 16 ve 17, Mega'da 19 ve 18, Pico'da GP1 ve GP0, ötekilerde RX ve TX yazan pinler), GND'ler birleşik. Modülü kartın 5 V ya da 3,3 V pininden besleme. Modülün mantık gerilimine bak: 5 V kartın TX'i çoğu modüle 10 kΩ + 20 kΩ bölücüyle girer. Pin 2 → düğme → GND¦Module TX → RX of the board, module RX → TX of the board (pins 4 and 3 on an Uno R3 or a classic Nano, 16 and 17 on an ESP32, 19 and 18 on a Mega, GP1 and GP0 on a Pico, the pins marked RX and TX on the others), all GND connected. Do not power the module from the 5 V or 3.3 V pin of the board. Check the logic voltage of the module: the TX of a 5 V board needs a divider of 10 kΩ + 20 kΩ for most of them. Pin 2 → button → GND»
about: «Modemler, bazı WiFi ve Bluetooth modülleri aynı dili konuşur: AT ile başlayan bir satır yollarsın, birkaç satır bilgi ve sonunda OK ya da ERROR gelir. Zor yanı cevabı beklemektir: ağ işleri dakikalar sürebilir, araya istenmemiş haberler girer, bazen hiç cevap gelmez. Bu yüzden her komutun kendi süresi vardır ve program hiçbirinde sonsuza dek kalmaz.¦Modems and some WiFi and Bluetooth modules speak the same language: you send a line that starts with AT, and a few lines of information come back, with OK or ERROR at the end. Waiting for the answer is the hard part: network jobs can take minutes, news you did not ask for comes in between, and sometimes there is no answer at all. So every command has its own time limit, and the program never waits for ever.»
try: «DENEME true iken modem sensin: monitörde AT görünce OK yaz. AT+CREG? sorusuna önce +CREG: 0,1 sonra OK, AT+CSQ sorusuna +CSQ: 18,0 ve OK yaz. Bir kez hiç cevap verme ve 30 saniye sonra ne olduğunu gör. Gerçek modülle SMS ücretlidir.¦While TEST is true, you are the modem: when AT appears in the monitor, type OK. Answer AT+CREG? with +CREG: 0,1 and then OK, and AT+CSQ with +CSQ: 18,0 and OK. Once, do not answer at all and see what happens after 30 seconds. With a real module, text messages cost money.»
---
const bool «DENEME¦TEST» = true;
const char *«NUMARA¦NUMBER» = "+905000000000";  // «Ülke koduyla. Dosyayı paylaşmadan önce sil.¦With country code. Remove it before you share the file.»
const int «DUGME¦BUTTON» = 2;

#if defined(ESP32)
#define «HAT¦LINE» Serial2
#elif defined(__AVR_ATmega328P__)
#include <SoftwareSerial.h>
SoftwareSerial «HAT¦LINE»(4, 3);  // RX, TX
#else
#define «HAT¦LINE» Serial1
#endif
Stream &modem = «DENEME¦TEST» ? (Stream &)Serial : (Stream &)«HAT¦LINE»;

char «satir¦line»[80];

// «Bir satır gelince true. '>' işaretinden sonra satır sonu gelmez; o yüzden tek başına da satır sayılır.¦True when a line has arrived. No line end follows the sign '>', so it counts as a line on its own.»
bool «satirOku¦readLine»() {
  static byte n = 0;
  while (modem.available()) {
    char c = modem.read();
    bool «bitti¦done» = c == '\n' || (c == '>' && n == 0);
    if (c == '\r' || c == '\n') c = 0;
    if (c && n < sizeof(«satir¦line») - 1) «satir¦line»[n++] = c;
    if (!«bitti¦done» || n == 0) continue;
    «satir¦line»[n] = 0;
    n = 0;
    return true;
  }
  return false;
}

// «Komutu yollar, beklenen satırı bekler. '+' ile başlayan bilgi satırı istenirse saklanır.¦Sends the command and waits for the expected line. An information line that starts with '+' is kept if you ask for it.»
bool «sor¦ask»(const char *«komut¦command», const char *«beklenen¦expected», unsigned long «sure¦limit», char *«bilgi¦info» = nullptr, size_t «boy¦size» = 0) {
  if («DENEME¦TEST») «sure¦limit» = 30000;  // «İnsan modemden yavaştır.¦A person is slower than a modem.»
  if («bilgi¦info») «bilgi¦info»[0] = 0;
  modem.print(«komut¦command»);
  modem.print('\r');  // «AT komutu yalnız \r ile biter.¦An AT command ends with \r alone.»
  if («DENEME¦TEST») Serial.println();
  for (unsigned long «bas¦start» = millis(); millis() - «bas¦start» < «sure¦limit»;) {
    if (!«satirOku¦readLine»()) continue;
    if (strcmp(«satir¦line», «beklenen¦expected») == 0) return true;
    if (strstr(«satir¦line», "ERROR")) {
      Serial.print("# ");
      Serial.println(«satir¦line»);
      return false;
    }
    if («bilgi¦info» && «satir¦line»[0] == '+') snprintf(«bilgi¦info», «boy¦size», "%s", «satir¦line»);
    // «Komutun yankısı ve “RING” gibi haberler atlanır.¦The echo of the command and news such as “RING” are skipped.»
  }
  Serial.print("# «cevap yok¦no answer»: ");
  Serial.println(«komut¦command»);
  return false;
}

// «“+CSQ: 18,0” içinde virgülden önceki (0) ya da sonraki (1) sayı¦The number before (0) or after (1) the comma in “+CSQ: 18,0”»
int «sayi¦number»(const char *s, byte «sira¦index») {
  const char *p = strchr(s, «sira¦index» ? ',' : ':');
  return p ? atoi(p + 1) : -1;
}

bool «hazirMi¦isReady»() {
  char b[32] = "";
  if (!«sor¦ask»("AT", "OK", 2000)) return false;
  if (!«sor¦ask»("AT+CREG?", "OK", 5000, b, sizeof(b))) return false;
  int «kayit¦registered» = «sayi¦number»(b, 1);  // «1: kendi ağında, 5: başka ağda (dolaşım)¦1: home network, 5: another network (roaming)»
  if («kayit¦registered» != 1 && «kayit¦registered» != 5) {
    Serial.println("# «sebekeye kayitli degil: SIM, anten, kapsama?¦not registered in a network: SIM, antenna, coverage?»");
    return false;
  }
  if («sor¦ask»("AT+CSQ", "OK", 5000, b, sizeof(b))) {
    int q = «sayi¦number»(b, 0);  // «0 ... 31; 99 bilinmiyor¦0 ... 31; 99 unknown»
    Serial.print("# «sinyal¦signal» ");
    if (q >= 0 && q <= 31) {
      Serial.print(-113 + 2 * q);
      Serial.println(" dBm");
    } else {
      Serial.println("?");
    }
  }
  return true;
}

bool «smsYolla¦sendText»(const char *«metin¦text») {
  char k[32];
  snprintf(k, sizeof(k), "AT+CMGS=\"%s\"", «NUMARA¦NUMBER»);
  if (!«sor¦ask»("AT+CMGF=1", "OK", 3000)) return false;  // «Metin kipi¦Text mode»
  if (!«sor¦ask»(k, ">", 5000)) {                         // «Modem metni bekliyor¦The modem waits for the text»
    modem.write(27);  // «Esc: vazgeç. Yoksa modem bundan sonraki komutları SMS metni sanabilir.¦Esc: cancel. Or the modem might take the next commands for the text.»
    return false;
  }
  modem.print(«metin¦text»);
  modem.write(26);  // «Ctrl+Z: bitti, yolla¦Ctrl+Z: finished, send it»
  return «sor¦ask»("", "OK", 60000);
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
#ifdef ESP32
  if (!«DENEME¦TEST») «HAT¦LINE».begin(9600, SERIAL_8N1, 16, 17);
#else
  if (!«DENEME¦TEST») «HAT¦LINE».begin(9600);  // «Modülünün hızı; çoğunda AT+IPR=9600 ile sabitlenir.¦The speed of your module; on many it is fixed with AT+IPR=9600.»
#endif
}

void loop() {
  static bool «hazir¦ready» = false;
  static unsigned long «son¦last» = -30000UL;
  if (!«hazir¦ready» && millis() - «son¦last» >= 10000) {
    «hazir¦ready» = «hazirMi¦isReady»();
    «son¦last» = millis();
    if («hazir¦ready») Serial.println("# «hazir: dugme SMS yollar¦ready: the button sends a text message»");
  }
  if («hazir¦ready» && digitalRead(«DUGME¦BUTTON») == LOW) {
    Serial.println(«smsYolla¦sendText»("«Sera soguyor!¦The greenhouse is getting cold!»") ? "# «gonderildi¦sent»" : "# «gonderilemedi¦not sent»");
    delay(5000);  // «Takılı bir düğme faturayı şişirmesin.¦A stuck button must not run up your bill.»
  }
}
