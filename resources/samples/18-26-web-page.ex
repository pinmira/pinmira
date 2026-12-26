name: «Pico_Web_Sayfasi¦Pico_Web_Page»
title: «Web sayfası işini aksatmasın: asyncio sunucusu¦A web page that does not hold up the work: asyncio server»
cat: python
lang: python
boards: pico,esp32
about: «Kart küçük bir web sayfası sunar ve sayfadaki düğme LED'i açıp kapatır. Sayfayı asyncio verir: yavaş bir telefon bağlıyken bile ana görev saymayı sürdürür. Düğme POST isteği yollar ve yanıt tarayıcıyı ana sayfaya yöneltir; böylece sayfayı yenilemek LED'i yeniden değiştirmez.¦The board serves a small web page with a button that switches the LED. The page is handled by asyncio: the main task goes on counting even while a slow phone is connected. The button sends a POST request and the answer leads the browser back to the page, so reloading does not switch the LED again.»
try: «secrets.py dosyasını doldur, Karta yaz komutunu kullan ve monitörde çıkan adresi telefonunda aç. Yalnız ev ağında kullan: sayfada parola yoktur, adresi bilen herkes düğmeye basabilir.¦Fill in secrets.py, use Write to board and open the address from the monitor on your phone. Use it in your home network only: there is no password, and everybody who knows the address can press the button.»
---
import asyncio
import sys
import time
from machine import Pin
from wifi import «baglan¦connect»

led = Pin("LED" if sys.platform == "rp2" else 2, Pin.OUT)  # «ESP32'de LED başka pindeyse değiştir.¦Change this if the LED of your ESP32 is on another pin.»
«SAYFA¦PAGE» = """<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'>
<title>«Kart¦Board»</title><body style='font:24px sans-serif;text-align:center'>
<p>LED: {}<p>«Çalışma süresi¦Running for»: {} s
<form method=post><button style='font-size:32px'>«Değiştir¦Switch»</button></form>"""


async def «satir¦line»(«okur¦reader»):
    return await asyncio.wait_for_ms(«okur¦reader».readline(), 3000)  # «Susan bir tarayıcı burada kalmasın.¦A silent browser must not stay here.»


async def «sun¦serve»(«okur¦reader», «yazar¦writer»):
    try:
        «istek¦request» = await «satir¦line»(«okur¦reader»)  # b"GET / HTTP/1.1\r\n"
        while (await «satir¦line»(«okur¦reader»)).strip():
            pass  # «Öteki başlık satırları gerekmiyor; boş satırda biterler.¦The other header lines are not needed; they end with an empty one.»
        if «istek¦request».startswith(b"POST"):
            led.toggle()
            «yazar¦writer».write(b"HTTP/1.1 303 See Other\r\nLocation: /\r\nConnection: close\r\n\r\n")
        else:
            «sayfa¦page» = «SAYFA¦PAGE».format("«açık¦on»" if led.value() else "«kapalı¦off»", time.ticks_ms() // 1000)
            «yazar¦writer».write(b"HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nConnection: close\r\n\r\n")
            «yazar¦writer».write(«sayfa¦page».encode())
        await «yazar¦writer».drain()
    except (OSError, asyncio.TimeoutError):
        pass  # «Tarayıcı vazgeçti; sunucu sürer.¦The browser gave up; the server goes on.»
    finally:
        «yazar¦writer».close()
        await «yazar¦writer».wait_closed()


async def «ana¦main»():
    wlan = «baglan¦connect»()
    if not wlan:
        return
    await asyncio.start_server(«sun¦serve», "0.0.0.0", 80)
    print("http://" + wlan.ipconfig("addr4")[0])
    n = 0
    while True:  # «Asıl işin burada; sayfa onu durdurmaz.¦Your real work goes here; the page does not stop it.»
        n += 1
        print("«is¦work»", n)
        await asyncio.sleep(5)


asyncio.run(«ana¦main»())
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
