name: «Hava_Durumu_Py¦Weather_Py»
title: «İnternetten veri al: HTTP ve JSON¦Fetch data from the internet: HTTP and JSON»
cat: python
lang: python
boards: pico,esp32
about: «Bir hava durumu hizmetinden (open-meteo.com, üyelik istemez) anlık değerleri alır. requests yanıtı getirir, json() onu sözlüklere çevirir; program alan adlarını bilmese de hepsini yazdırabilir. Hata olursa bir dakika bekler ve yeniden dener.¦Gets the current values from a weather service (open-meteo.com, no account needed). requests fetches the answer and json() turns it into dictionaries, so the program can print every value without knowing the names. After an error it waits a minute and tries again.»
try: «Enlem ve boylamı kendi yerinle değiştir. DEGERLER listesine precipitation ekle: yağış da gelir, başka satıra dokunman gerekmez.¦Put in the latitude and longitude of your place. Add precipitation to the list VALUES: rain appears as well, and you do not have to touch another line.»
---
import time
from wifi import «baglan¦connect»

«ENLEM¦LATITUDE», «BOYLAM¦LONGITUDE» = «39.93, 32.86¦51.51, -0.13»
«DEGERLER¦VALUES» = ("temperature_2m", "relative_humidity_2m", "wind_speed_10m")
«ADRES¦ADDRESS» = "http://api.open-meteo.com/v1/forecast?latitude={}&longitude={}&current={}"


def «getir¦fetch»(«adres¦address»):
    import requests  # «Yalnız WiFi'li kartlarda vardır.¦Only boards with WiFi have it.»

    «yanit¦answer» = requests.get(«adres¦address», timeout=10)
    try:
        if «yanit¦answer».status_code != 200:
            raise OSError("HTTP " + str(«yanit¦answer».status_code))
        return «yanit¦answer».json()
    finally:
        «yanit¦answer».close()  # «Kapanmayan her yanıt bellekte yer tutar.¦Every answer that is not closed keeps memory.»


while True:
    «bekle¦wait» = 60
    if «baglan¦connect»():
        try:
            «veri¦data» = «getir¦fetch»(«ADRES¦ADDRESS».format(«ENLEM¦LATITUDE», «BOYLAM¦LONGITUDE», ",".join(«DEGERLER¦VALUES»)))
            print(«veri¦data»["current"]["time"], "UTC")
            for «ad¦name» in «DEGERLER¦VALUES»:
                print(f"  {«ad¦name»}: {«veri¦data»['current'][«ad¦name»]} {«veri¦data»['current_units'][«ad¦name»]}")
            «bekle¦wait» = 900  # «Hizmet değerleri 15 dakikada bir yeniler.¦The service has new values every 15 minutes.»
        except (OSError, ValueError, KeyError) as «hata¦error»:  # «Ağ, bozuk JSON, eksik alan¦Network, damaged JSON, missing value»
            print("«Olmadi¦No luck»:", repr(«hata¦error»))
    time.sleep(«bekle¦wait»)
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
