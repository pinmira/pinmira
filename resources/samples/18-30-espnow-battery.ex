name: «Pilli_ESPNOW_Algilayici¦ESPNOW_Battery_Sensor»
title: «Pilli algılayıcı: uyan, ESP-NOW ile gönder, uyu¦Battery sensor: wake up, send by ESP-NOW, sleep»
cat: python
lang: python
boards: esp32
parts: «2 ESP32 kartı, pil, 2 adet 100 kΩ direnç, 100 nF kondansatör¦2 ESP32 boards, battery, 2 resistors of 100 kΩ, 100 nF capacitor»
wiring: «Gönderen kart: pilin + ucu → 100 kΩ → GPIO34 → 100 kΩ → GND, kondansatör GPIO34 ile GND arasına, pilin - ucu → GND. Pil en çok 4,2 V olsun. Denerken kartı USB besler.¦Sending board: + of the battery → 100 kΩ → GPIO34 → 100 kΩ → GND, capacitor between GPIO34 and GND, - of the battery → GND. The battery may have at most 4.2 V. While you try it, the USB supplies the board.»
about: «Kart 30 saniyede bir uyanır, pil gerilimini ölçer, modeme gerek kalmadan doğrudan öteki karta yollar ve yeniden uyur. Derin uyku bütün değişkenleri siler; sayaç bu yüzden uykuda da beslenen RTC belleğinde durur. İkinci dosya alıcı kart içindir ve kaçırılan mesajları sayaçtan anlar.¦The board wakes up every 30 seconds, measures its battery, sends the value straight to the other board without any router, and sleeps again. Deep sleep wipes all variables, so the counter lives in the RTC memory, which stays powered. The second file is for the receiving board, which sees from the counter how many messages it missed.»
try: «Gönderene Karta yaz komutunu kullan. Öteki kartı bağla, alici.py dosyasını aç ve Çalıştır'a bas. Alıcıyı uzaklaştır ve kaybolan mesajların sayısını izle.¦Use Write to board for the sender. Connect the other board, open receiver.py and press Run. Carry the receiver away and watch the number of lost messages.»
---
import struct
import time
import espnow
import machine
import network
from machine import ADC, RTC, Pin

«HERKES¦EVERYBODY» = b"\xff" * 6  # «Yayın adresi: dinleyen her karta gider.¦Broadcast address: goes to every board that listens.»
«UYKU_S¦SLEEP_S» = 30

if machine.reset_cause() != machine.DEEPSLEEP_RESET:
    print("«5 saniye: programi degistirmek icin simdi durdur.¦5 seconds: stop the board now if you want to change the program.»")
    time.sleep(5)  # «Uyuyan karta bilgisayardan ulaşılamaz.¦The computer cannot reach a board that sleeps.»

rtc = RTC()
«kayit¦stored» = rtc.memory()
«sayac¦counter» = struct.unpack("<I", «kayit¦stored»)[0] + 1 if len(«kayit¦stored») == 4 else 1
rtc.memory(struct.pack("<I", «sayac¦counter»))

adc = ADC(Pin(34), atten=ADC.ATTN_11DB)  # «Klasik ESP32 için; S3 ve C3'te ölçebilen bir pin seç, örneğin 4.¦For the classic ESP32; on S3 and C3 choose a pin that can measure, such as 4.»
«milivolt¦millivolts» = adc.read_uv() * 2 // 1000  # «İki eşit direnç gerilimi yarıya böler.¦Two equal resistors cut the voltage in half.»

wlan = network.WLAN(network.WLAN.IF_STA)
wlan.active(True)  # «Radyo açılır ama bir ağa bağlanılmaz.¦Switches the radio on without joining a network.»
«radyo¦radio» = espnow.ESPNow()
«radyo¦radio».active(True)
«radyo¦radio».add_peer(«HERKES¦EVERYBODY»)
for _ in range(3):  # «Yayına alındı yanıtı gelmez; bu yüzden üç kez yollanır.¦Nobody confirms a broadcast, so it is sent three times.»
    «radyo¦radio».send(«HERKES¦EVERYBODY», struct.pack("<IH", «sayac¦counter», «milivolt¦millivolts»))

«radyo¦radio».active(False)
wlan.active(False)  # «Uykudan önce kapatılmalı, yoksa uyanınca radyo bozuk açılabilir.¦Must be off before sleeping, or the radio may not start properly afterwards.»
print(«sayac¦counter», «milivolt¦millivolts», "mV")
machine.deepsleep(«UYKU_S¦SLEEP_S» * 1000)  # «Uyanınca program baştan başlar.¦After waking up the program starts from the top.»
---«alici¦receiver».py
import struct
import espnow
import network

wlan = network.WLAN(network.WLAN.IF_STA)
wlan.active(True)
«radyo¦radio» = espnow.ESPNow()
«radyo¦radio».active(True)
«son¦latest» = {}  # «Gönderen adresi: son sayaç¦Address of the sender: latest counter»

print("«Bekliyor...¦Waiting...»")
while True:
    mac, «veri¦data» = «radyo¦radio».recv(60_000)
    if «veri¦data» is None:
        print("«Bir dakikadir mesaj yok¦No message for a minute»")
        continue
    if len(«veri¦data») != struct.calcsize("<IH"):
        continue  # «Başka bir cihazın mesajı¦A message of some other device»
    «sayac¦counter», «milivolt¦millivolts» = struct.unpack("<IH", «veri¦data»)
    «onceki¦before» = «son¦latest».get(mac)
    if «sayac¦counter» == «onceki¦before»:
        continue  # «Aynı mesajın ikinci ya da üçüncü kopyası¦The second or third copy of the same message»
    «kayip¦lost» = «sayac¦counter» - «onceki¦before» - 1 if «onceki¦before» and «sayac¦counter» > «onceki¦before» else 0
    «son¦latest»[mac] = «sayac¦counter»
    print(f"{mac.hex()}  no {«sayac¦counter»}  {«milivolt¦millivolts» / 1000:.2f} V  «kayip¦lost» {«kayip¦lost»}")
