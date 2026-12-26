name: «WiFi_Baglantisi¦WiFi_Connection»
title: «WiFi: parola ayrı dosyada¦WiFi: the password in a file of its own»
cat: python
lang: python
boards: pico,esp32
about: «Bağlanma işi lib/wifi.py içindedir ve süre sınırı vardır; ağ yoksa program sonsuza kadar beklemez. Ad ve parola secrets.py dosyasında durur: ana programı rahatça paylaşırsın. Aynı iki dosyayı bütün ağ programlarına kopyalayabilirsin. Pico'da WiFi yalnız “W” yazılı kartlarda vardır.¦Connecting is done in lib/wifi.py and has a time limit, so without the network the program does not wait for ever. Name and password live in secrets.py: you can share the main program freely. Copy the same two files into all your network programs. Among the Picos only the boards with a W in the name have WiFi.»
try: «secrets.py dosyasını doldur ve Karta yaz komutunu kullan. Sonra kartı modemden uzaklaştır: çubuk kısalır, -80 dBm'nin altında bağlantı kopmaya başlar. Modemi kapatıp aç: program kendi kendine geri bağlanır.¦Fill in secrets.py and use Write to board. Then carry the board away from the router: the bar gets shorter, and below -80 dBm the connection starts to fail. Switch the router off and on: the program comes back by itself.»
---
import time
from wifi import «baglan¦connect»

while True:
    wlan = «baglan¦connect»()  # «Bağlıysa hemen döner.¦Returns at once when it is connected.»
    if wlan:
        «adres¦address» = wlan.ipconfig("addr4")[0]
        dbm = wlan.status("rssi")  # «0'a yakın olan güçlüdür: -50 iyi, -80 zayıf.¦The closer to 0 the stronger: -50 is good, -80 is weak.»
        print(f"{«adres¦address»}  {dbm} dBm  {'#' * max(1, (dbm + 95) // 5)}")
    time.sleep(2 if wlan else 10)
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
