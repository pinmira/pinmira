name: «Pico2_Muhurlu_Kayit¦Pico2_Sealed_Log»
title: «Pico 2: Değiştirilirse belli olan kayıt defteri (SHA-256)¦Pico 2: A log that shows when it was tampered with (SHA-256)»
cat: families
boards: pico2
about: «Her satırın mührü, satırın kendisinden ve bir önceki mühürden hesaplanır. Bir satır sonradan değişirse mührü tutmaz; sahtekâr o mührü de yenilerse bu kez bir sonraki satırınki tutmaz. Blok zinciri de aynı düşünceyle çalışır. SHA-256 hesabını RP2350'nin donanımı yapar, veriyi DMA taşır. Son mührü bir kâğıda yazman bütün defteri korur.¦The seal of each line is computed from the line itself and from the seal before it. If a line is changed later, its seal no longer fits; if the forger renews that seal as well, the one of the next line does not fit. A block chain works on the same idea. The hardware of the RP2350 does the SHA-256 and a DMA brings the data. Writing the last seal on a piece of paper protects the whole log.»
try: «Monitörden birkaç satır yaz, sonra “boz 2 baska metin” gönder ve “denetle” yaz: ikinci satırdan sonrası bozuk çıkar. Program değişen satırın yeni mührünü de yazar: tek bir harf bile onu tümüyle değiştirir.¦Type some lines in the monitor, then send “forge 2 another text” and “check”: everything from the second line on is broken. The program also prints the new seal of the changed line: even a single letter changes all of it.»
---
#include <pico/sha256.h>

struct «Satir¦Line» {
  uint32_t «saniye¦seconds»;
  char «metin¦text»[60];
  sha256_result_t «muhur¦seal»;
};
const int N = 50;
«Satir¦Line» «defter¦log_»[N];
int «sayi¦count» = 0;

// «Mühür = SHA-256(önceki mühür + zaman + metin)¦Seal = SHA-256(seal before + time + text)»
sha256_result_t «muhurle¦makeSeal»(int i) {
  static const sha256_result_t «ILK¦FIRST» = {};
  const «Satir¦Line» &s = «defter¦log_»[i];
  const sha256_result_t &«onceki¦before» = i > 0 ? «defter¦log_»[i - 1].«muhur¦seal» : «ILK¦FIRST»;
  pico_sha256_state_t «durum¦state»;
  sha256_result_t «sonuc¦result» = {};
  if (pico_sha256_start_blocking(&«durum¦state», SHA256_BIG_ENDIAN, true) != PICO_OK) return «sonuc¦result»;  // «true: veriyi DMA taşısın¦true: let a DMA bring the data»
  pico_sha256_update_blocking(&«durum¦state», «onceki¦before».bytes, sizeof(«onceki¦before».bytes));
  pico_sha256_update_blocking(&«durum¦state», (const uint8_t *)&s.«saniye¦seconds», sizeof(s.«saniye¦seconds»));
  pico_sha256_update_blocking(&«durum¦state», (const uint8_t *)s.«metin¦text», strlen(s.«metin¦text»));
  pico_sha256_finish(&«durum¦state», &«sonuc¦result»);
  return «sonuc¦result»;
}

void «muhurYaz¦printSeal»(const sha256_result_t &m) {
  for (int k = 0; k < 6; k++) Serial.printf("%02x", m.bytes[k]);  // «İlk 6 bayt gözle karşılaştırmaya yeter.¦The first 6 bytes are enough to compare by eye.»
}

void «yaz¦print»(int i) {
  const «Satir¦Line» &s = «defter¦log_»[i];
  Serial.printf("%2d  %6lu s  ", i + 1, (unsigned long)s.«saniye¦seconds»);
  «muhurYaz¦printSeal»(s.«muhur¦seal»);
  Serial.printf("..  %s\n", s.«metin¦text»);
}

void «denetle¦check»() {
  for (int i = 0; i < «sayi¦count»; i++) {
    sha256_result_t «olmali¦expected» = «muhurle¦makeSeal»(i);
    if (memcmp(«olmali¦expected».bytes, «defter¦log_»[i].«muhur¦seal».bytes, sizeof(«olmali¦expected».bytes)) == 0) continue;
    Serial.printf("«BOZUK: %d. satirdan sonrasina guvenme. Simdiki muhru: ¦BROKEN: do not trust line %d and what follows. Its seal now: »", i + 1);
    «muhurYaz¦printSeal»(«olmali¦expected»);
    Serial.println();
    return;
  }
  Serial.printf("«saglam, %d satir¦intact, %d lines»\n", «sayi¦count»);
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  if (!Serial.available()) return;
  String s = Serial.readStringUntil('\n');
  s.trim();
  if (s.length() == 0) return;

  if (s == "«denetle¦check»") {
    for (int i = 0; i < «sayi¦count»; i++) «yaz¦print»(i);
    «denetle¦check»();
  } else if (s.startsWith("«boz¦forge» ")) {
    int i = s.substring(s.indexOf(' ') + 1).toInt() - 1;
    if (i < 0 || i >= «sayi¦count») return;
    String «yeni¦text» = s.substring(s.indexOf(' ', s.indexOf(' ') + 1) + 1);
    strlcpy(«defter¦log_»[i].«metin¦text», «yeni¦text».c_str(), sizeof(«defter¦log_»[i].«metin¦text»));  // «Mühre dokunulmaz: sahtekâr böyle yapar.¦The seal is not touched: that is what a forger does.»
    Serial.println("«satir gizlice degistirildi¦line changed secretly»");
  } else if («sayi¦count» < N) {
    «Satir¦Line» &y = «defter¦log_»[«sayi¦count»];
    y.«saniye¦seconds» = millis() / 1000;
    strlcpy(y.«metin¦text», s.c_str(), sizeof(y.«metin¦text»));
    y.«muhur¦seal» = «muhurle¦makeSeal»(«sayi¦count»);
    «yaz¦print»(«sayi¦count»++);
  } else {
    Serial.println("«defter dolu¦the log is full»");
  }
}
