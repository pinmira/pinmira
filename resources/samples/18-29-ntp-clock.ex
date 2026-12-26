name: «NTP_Saati¦NTP_Clock»
title: «İnternetten ayarlanan saat¦A clock set from the internet»
cat: python
lang: python
boards: pico,esp32
about: «Kart saati bir zaman sunucusundan alır (NTP), sonra kendi saatiyle sayar ve saatte bir düzeltir. NTP dünya saatini (UTC) verir; yerel saate program çevirir. Saat henüz ayarlanmadıysa yanında soru işareti görürsün: yanlış saati doğru gibi göstermez.¦The board gets the time from a time server (NTP), then counts with its own clock and corrects it once an hour. NTP gives world time (UTC); the program turns it into local time, summer time included. As long as the clock is not set you see a question mark: it never shows a wrong time as a right one.»
try: «Modemi kapat: saat işlemeyi sürdürür, çünkü kartın kendi saati vardır. Başka bir ülke için SAAT_FARKI ve YAZ_SAATI değerlerini değiştir. Avrupa Birliği'nde yaz saati mart ve ekimin son pazarında değişir.¦Switch the router off: the clock goes on, because the board has a clock of its own. For another country change HOURS and SUMMER_TIME. In the European Union summer time changes on the last Sunday of March and October.»
---
import time
from wifi import «baglan¦connect»

«SAAT_FARKI¦HOURS» = «3¦0»  # «UTC'den fark: Türkiye 3, Berlin 1¦Difference to UTC: London 0, Berlin 1, Istanbul 3»
«YAZ_SAATI¦SUMMER_TIME» = «False¦True»  # «Türkiye'de yok, Berlin'de True¦Set to False where there is none»
«GUNLER¦DAYS» = "«Pzt Sal Car Per Cum Cmt Paz¦Mon Tue Wed Thu Fri Sat Sun»".split()


def «son_pazar¦last_sunday»(«yil¦year», «ay¦month»):
    """«31 günlük bir ayın son pazarı, saat 01.00 UTC¦Last Sunday of a month with 31 days, 01:00 UTC»"""
    «ay_sonu¦month_end» = time.mktime((«yil¦year», «ay¦month», 31, 1, 0, 0, 0, 0))
    return «ay_sonu¦month_end» - (time.gmtime(«ay_sonu¦month_end»)[6] + 1) % 7 * 86400  # «6 pazardır.¦6 is Sunday.»


def «yerel¦local»(utc):
    «saat¦hours» = «SAAT_FARKI¦HOURS»
    «yil¦year» = time.gmtime(utc)[0]
    if «YAZ_SAATI¦SUMMER_TIME» and «son_pazar¦last_sunday»(«yil¦year», 3) <= utc < «son_pazar¦last_sunday»(«yil¦year», 10):
        «saat¦hours» += 1
    return time.gmtime(utc + «saat¦hours» * 3600)


def «ayarla¦set_clock»():
    if not «baglan¦connect»():
        return False
    import ntptime  # «WiFi'li kartlarda hazır gelir.¦Built in on boards with WiFi.»

    try:
        ntptime.settime()
        return True
    except OSError as «hata¦error»:  # «Yanıt bir saniyede gelmediyse¦When no answer came within a second»
        print("NTP:", repr(«hata¦error»))
        return False


«dogru¦is_set» = False
«siradaki¦due» = time.ticks_ms()
while True:
    if time.ticks_diff(time.ticks_ms(), «siradaki¦due») >= 0:
        «oldu¦done» = «ayarla¦set_clock»()
        «dogru¦is_set» = «dogru¦is_set» or «oldu¦done»
        «siradaki¦due» = time.ticks_add(time.ticks_ms(), 3_600_000 if «oldu¦done» else 60_000)
    y, «ay¦month», «gun¦day», s, «dk¦minute», «sn¦second», «hafta¦weekday», _ = «yerel¦local»(time.time())
    print(f"{«GUNLER¦DAYS»[«hafta¦weekday»]} {y}-{«ay¦month»:02}-{«gun¦day»:02} {s:02}:{«dk¦minute»:02}:{«sn¦second»:02}{'' if «dogru¦is_set» else ' ?'}")
    time.sleep(1)
---lib/wifi.py
"""«WiFi'ye bağlanır. Ağ adı ve parola secrets.py dosyasındadır.¦Connects to WiFi. Network name and password are in secrets.py.»"""
import time

try:
    import network
except ImportError:
    network = None  # «WiFi'siz bir Pico ya da simülatör¦A Pico without WiFi, or the simulator»


def «baglan¦connect»(«saniye¦seconds»=20):
    """«Bağlantı varsa arayüzü, yoksa None verir¦Gives the interface when there is a connection, else None»"""
    if network is None:
        print("«Bu kartta WiFi yok.¦This board has no WiFi.»")
        return None
    import secrets

    wlan = network.WLAN(network.WLAN.IF_STA)
    wlan.active(True)
    if wlan.isconnected():
        return wlan
    wlan.disconnect()  # «ESP32 kopan ağı arkada kendisi arar; o sırada connect() hata verirdi.¦An ESP32 looks for a lost network by itself; connect() would fail meanwhile.»
    wlan.connect(secrets.«AG¦NETWORK», secrets.«PAROLA¦PASSWORD»)
    «bas¦start» = time.ticks_ms()
    while not wlan.isconnected():
        if time.ticks_diff(time.ticks_ms(), «bas¦start») > «saniye¦seconds» * 1000:
            wlan.disconnect()  # «Denemeyi bitirir; bir sonraki çağrı baştan başlar.¦Ends the attempt; the next call starts afresh.»
            print("«Baglanamadi: ag adi ve parola dogru mu, ag 2,4 GHz mi?¦Not connected: are name and password right, is it a 2.4 GHz network?»")
            return None
        time.sleep_ms(200)
    return wlan
---secrets.py
# «Bu dosyayı kimseyle paylaşma ve bir depoya yükleme.¦Do not share this file or put it into a repository.»
«AG¦NETWORK» = "«ag-adi¦network-name»"
«PAROLA¦PASSWORD» = "«parola¦password»"
