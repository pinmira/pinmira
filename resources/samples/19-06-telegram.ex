name: «Telegram_Lamba_Kapi¦Telegram_Lamp_Door»
title: «Telegram'dan lambayı yak, kapı açılınca haber al¦Switch a lamp from Telegram and hear when the door opens»
cat: network
boards: esp32, esp8266
lib: UniversalTelegramBot, ArduinoJson
parts: «Reed kontak ve mıknatıs (denerken düğme de olur), LED, 220 Ω direnç; Telegram hesabı¦Reed switch and magnet (a push button will do for a test), LED, 220 Ω resistor; a Telegram account»
wiring: «Pin 4 (NodeMCU'da D2) → kontak → GND (kapı kapalıyken kontak kapalı). Pin 5 (NodeMCU'da D1) → 220 Ω → LED → GND¦Pin 4 (D2 on a NodeMCU) → switch → GND (closed while the door is shut). Pin 5 (D1 on a NodeMCU) → 220 Ω → LED → GND»
about: «Kart Telegram'a kendisi sorar, bu yüzden modemde kapı açman gerekmez ve her yerden ulaşırsın. Komutu yalnız listedeki kişi verebilir; botunu bulan bir yabancı lambanı yakamaz. Kart kapalıyken yazılmış eski komutlar da atılır: gece uyanan kart akşamki “aç”ı yerine getirmemelidir.¦The board itself asks Telegram for news, so you need not open a port on your router and can reach it from anywhere. Only the person on the list may give orders: a stranger who finds your bot cannot switch your lamp. Commands written while the board was off are dropped, too: a board that wakes up at night must not carry out an “on” from the evening.»
try: «Telegram'da @BotFather'a /newbot yaz, verdiği anahtarı aşağıya koy. Botuna bir şey yaz: monitör senin numaranı gösterir, onu SAHIP satırına yaz ve yeniden yükle. Sonra /ac, /kapat ve /durum dene.¦Write /newbot to @BotFather in Telegram and put the token it gives you below. Write anything to your bot: the monitor shows your number; put it into the OWNER line and upload again. Then try /on, /off and /status.»
---
#ifdef ESP8266
#include <ESP8266WiFi.h>
#else
#include <WiFi.h>
#endif
#include <UniversalTelegramBot.h>
#include <WiFiClientSecure.h>
#include <time.h>

// «DİKKAT: Bu satırlar gizlidir. Dosyayı paylaşmadan ya da GitHub'a koymadan önce sil. Anahtarı bilen botunu yönetir; sızdıysa @BotFather'da /revoke ile değiştir.¦CAREFUL: These lines are secret. Remove them before you share the file or put it on GitHub. Whoever has the token controls your bot; if it leaked, replace it with /revoke at @BotFather.»
const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
const char *«ANAHTAR¦TOKEN» = "123456789:«BotFather'in-verdigi-anahtar¦the-token-from-BotFather»";
const char *«SAHIP¦OWNER» = "0";  // «Senin Telegram numaran¦Your number at Telegram»

const int «KAPI¦DOOR» = 4, «LAMBA¦LAMP» = 5;

WiFiClientSecure «istemci¦client»;
UniversalTelegramBot bot(«ANAHTAR¦TOKEN», «istemci¦client»);
#ifdef ESP8266
X509List «kok¦root»(TELEGRAM_CERTIFICATE_ROOT);
#endif

// «Telegram'a sorarken kart bir iki saniye bekler. Kesme, o arada açılıp kapanan kapıyı da kaçırmaz.¦While it asks Telegram, the board waits for a second or two. The interrupt catches a door that opens and closes in the meantime.»
// «Kontak kapanırken de titrer. Yalnız 50 ms kıpırdamadan durduktan sonraki açılma sayılır; yoksa kapanan kapı “açıldı” haberi yollardı.¦The contact bounces when it closes, too. Only an opening after 50 ms of quiet counts, or a closing door would send the news “opened”.»
volatile bool «acildi¦opened» = false;
void IRAM_ATTR «kapiKesmesi¦doorInterrupt»() {
  static unsigned long «son¦last» = 0;
  unsigned long «simdi¦now» = millis();
  if (digitalRead(«KAPI¦DOOR») == HIGH && «simdi¦now» - «son¦last» > 50) «acildi¦opened» = true;
  «son¦last» = «simdi¦now»;
}

void «mesaj¦handle»(telegramMessage &m) {
  Serial.printf("%s (%s): %s\n", m.from_name.c_str(), m.from_id.c_str(), m.text.c_str());
  if (m.from_id != «SAHIP¦OWNER») return;  // «Yabancıya cevap bile verme.¦Do not even answer a stranger.»
  if (time(nullptr) - m.date.toInt() > 60) return;  // «Bir dakikadan eski komut¦A command older than a minute»

  String «cevap¦answer»;
  if (m.text == "«/ac¦/on»" || m.text == "«/kapat¦/off»") {
    digitalWrite(«LAMBA¦LAMP», m.text == "«/ac¦/on»" ? HIGH : LOW);
    «cevap¦answer» = m.text == "«/ac¦/on»" ? "«Lamba yandı.¦The lamp is on.»" : "«Lamba söndü.¦The lamp is off.»";
  } else if (m.text == "«/durum¦/status»") {
    «cevap¦answer» = digitalRead(«KAPI¦DOOR») ? "«Kapı açık, ¦The door is open, »" : "«Kapı kapalı, ¦The door is shut, »";
    «cevap¦answer» += digitalRead(«LAMBA¦LAMP») ? "«lamba yanıyor.¦the lamp is on.»" : "«lamba sönük.¦the lamp is off.»";
  } else {
    «cevap¦answer» = "«/ac  /kapat  /durum¦/on  /off  /status»";
  }
  bot.sendMessage(m.chat_id, «cevap¦answer»);
}

void setup() {
  Serial.begin(115200);
  digitalWrite(«LAMBA¦LAMP», LOW);
  pinMode(«LAMBA¦LAMP», OUTPUT);
  pinMode(«KAPI¦DOOR», INPUT_PULLUP);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  // «Karşıdakinin gerçekten Telegram olduğu, bu kök sertifikayla anlaşılır. Sertifikanın tarihi için saat gerekir.¦This root certificate proves that the other side really is Telegram. Its dates can only be checked with the right time.»
  configTime(0, 0, "pool.ntp.org");
  while (time(nullptr) < 1700000000) delay(200);
#ifdef ESP8266
  «istemci¦client».setTrustAnchors(&«kok¦root»);
#else
  «istemci¦client».setCACert(TELEGRAM_CERTIFICATE_ROOT);
#endif
  attachInterrupt(digitalPinToInterrupt(«KAPI¦DOOR»), «kapiKesmesi¦doorInterrupt», CHANGE);
  bot.maxMessageLength = 30000;  // «Kütüphane cevabı 1500 bayttan sonra keser. Kesik bir mesaj çözülemez ve kuyruktan çıkmaz: bir yabancının uzun yazısı botu kilitlerdi.¦The library cuts an answer after 1500 bytes. A message that was cut cannot be read and never leaves the queue: a long text from a stranger would block the bot.»
  Serial.println("\n«hazir¦ready»");
}

void loop() {
  static unsigned long «sonSoru¦lastPoll» = 0, «sonHaber¦lastNews» = -60000UL;
  if (WiFi.status() != WL_CONNECTED) return;  // «Bağlantı kendiliğinden yenilenir.¦The connection comes back by itself.»

  if («acildi¦opened») {
    // «Kimse dakikada on mesaj istemez.¦Nobody wants ten messages a minute.»
    if (millis() - «sonHaber¦lastNews» < 60000 || bot.sendMessage(«SAHIP¦OWNER», "«Kapı açıldı!¦The door was opened!»")) {
      if (millis() - «sonHaber¦lastNews» >= 60000) «sonHaber¦lastNews» = millis();
      «acildi¦opened» = false;
    }
  }
  if (millis() - «sonSoru¦lastPoll» >= 2000) {
    «sonSoru¦lastPoll» = millis();
    int n = bot.getUpdates(bot.last_message_received + 1);  // «“Şu numaradan sonrakileri ver”: öncekiler sunucudan silinir.¦“Give me those after this number”: the server forgets the earlier ones.»
    for (int i = 0; i < n; i++) «mesaj¦handle»(bot.messages[i]);
  }
}
