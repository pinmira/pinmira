name: «MQTT_Ile_Yayinla¦Publish_With_MQTT»
title: «Ölçümü MQTT ile yayınla¦Publish readings with MQTT»
cat: python
lang: python
boards: pico,esp32
parts: «Ağındaki bir MQTT sunucusu (örneğin bir bilgisayarda Mosquitto)¦An MQTT server in your network (for example Mosquitto on a computer)»
wiring: «Kablo gerekmez¦No wires needed»
about: «Kart durumunu her 10 saniyede bir JSON olarak yayınlar; isteyen her program aynı konuyu dinler. Bağlanırken sunucuya bir “son söz” bırakır: kartın elektriği giderse sunucu bunu onun yerine yayınlar. Pico W'de MQTT modülü hazır gelmez; program onu ilk çalışmada bir kez indirir.¦The board publishes its state as JSON every 10 seconds, and any program can listen to the same topic. When it connects it leaves a last will with the server: if the board loses power, the server publishes that on its behalf. On a Pico W the MQTT module is not built in; the program downloads it once, the first time it runs.»
try: «secrets.py dosyasını ve SUNUCU satırını doldur. Mosquitto 2 başta yalnız kendi bilgisayarından gelen bağlantıyı kabul eder: ayar dosyasına listener 1883 ve allow_anonymous true satırlarını ekle. Bilgisayarda mosquitto_sub -h SUNUCU_ADRESI -v -t "kart/#" komutuyla dinle, sonra kartın fişini çek: yaklaşık 90 saniye sonra “kapali” haberi gelir. Bağlantı şifresizdir, yalnız ev ağında kullan.¦Fill in secrets.py and the line SERVER. At first Mosquitto 2 accepts connections from its own computer only: add the lines listener 1883 and allow_anonymous true to its settings file. Listen on a computer with mosquitto_sub -h SERVER_ADDRESS -v -t "board/#", then unplug the board: about 90 seconds later the news "offline" arrives. The connection is not encrypted, so use it in your home network only.»
---
import gc
import json
import time
import machine
from wifi import «baglan¦connect»

«SUNUCU¦SERVER» = "192.168.1.10"
«KULLANICI¦USER», «PAROLA¦PASSWORD» = None, None  # «Sunucun istiyorsa yaz.¦Fill in if your server asks for it.»
«KIMLIK¦IDENTITY» = machine.unique_id().hex()  # «Her kartta başkadır; aynı kimlikli iki kart birbirini düşürür.¦Different on every board; two boards with the same one would throw each other out.»
«KONU¦TOPIC» = "«kart¦board»/" + «KIMLIK¦IDENTITY»


def «ac¦open_client»():
    try:
        from umqtt.simple import MQTTClient
    except ImportError:
        import mip

        mip.install("umqtt.simple")
        from umqtt.simple import MQTTClient
    mqtt = MQTTClient(«KIMLIK¦IDENTITY», «SUNUCU¦SERVER», user=«KULLANICI¦USER», password=«PAROLA¦PASSWORD», keepalive=60)
    mqtt.set_last_will(«KONU¦TOPIC» + "/«durum¦status»", "«kapali¦offline»", retain=True)
    mqtt.connect(timeout=10)  # «Sınır olmasa susan bir sunucu programı burada sonsuza kadar tutardı.¦Without a limit a silent server would hold the program here for ever.»
    mqtt.publish(«KONU¦TOPIC» + "/«durum¦status»", "«acik¦online»", retain=True)  # «retain: sonradan bağlanan da görür.¦retain: those who connect later see it too.»
    return mqtt


while True:
    if «baglan¦connect»():
        try:
            mqtt = «ac¦open_client»()
            while True:
                «veri¦data» = json.dumps({"«sure¦uptime»": time.ticks_ms() // 1000, "«bellek¦memory»": gc.mem_free()})
                mqtt.publish(«KONU¦TOPIC» + "/«olcum¦readings»", «veri¦data»)
                print(«KONU¦TOPIC», «veri¦data»)
                time.sleep(10)
        except Exception as «hata¦error»:  # «Sunucu yok, bağlantı koptu ya da parola yanlış¦No server, connection lost or wrong password»
            print("MQTT:", repr(«hata¦error»))
    time.sleep(5)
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
