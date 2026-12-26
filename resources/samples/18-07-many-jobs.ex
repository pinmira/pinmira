name: «Cok_Is_Tek_Dongu¦Many_Jobs_One_Loop»
title: «Beklemeden çok iş¦Many jobs without waiting»
cat: python
lang: python
boards: pico
parts: «Düğme¦Push button»
wiring: «GP14 → düğme → GND¦GP14 → button → GND»
about: «Hiçbir iş ötekini bekletmez: döngü sürekli saate bakar ve sırası geleni çağırır. İşlevin üstündeki @her satırı onu çağrı aralığıyla birlikte listeye yazar. Buna süsleyici (decorator) denir; yeni iş eklemek için döngüye dokunman gerekmez.¦No job keeps another one waiting: the loop looks at the clock all the time and calls whatever is due. The @every line above a function writes it into the list together with its interval. This is called a decorator; you can add a job without touching the loop.»
try: «rapor işinin içine time.sleep_ms(300) ekle: “en uzun tur” 300 ms'ye çıkar ve LED teklemeye başlar. Kısa tutulması gereken şey budur.¦Put time.sleep_ms(300) into the job report: the longest round grows to 300 ms and the LED starts to stumble. That is the number to keep small.»
---
import time
from machine import Pin

led = Pin("LED", Pin.OUT)
«dugme¦button» = Pin(14, Pin.IN, Pin.PULL_UP)
«isler¦jobs» = []  # «Her satır: [sırası, aralığı, işlevi]¦Each row: [when it is due, interval, function]»


def «her¦every»(ms):
    def «ekle¦add»(«islev¦function»):
        «isler¦jobs».append([time.ticks_ms(), ms, «islev¦function»])
        return «islev¦function»
    return «ekle¦add»


@«her¦every»(250)
def «yanip_son¦blink»():
    led.toggle()


@«her¦every»(20)
def «dugmeye_bak¦watch_button»():
    global «onceki¦before», «basis¦presses»
    «simdiki¦level» = «dugme¦button».value()
    if «onceki¦before» and not «simdiki¦level»:  # «1'den 0'a geçtiyse az önce basıldı.¦From 1 to 0: it was pressed just now.»
        «basis¦presses» += 1
    «onceki¦before» = «simdiki¦level»


@«her¦every»(1000)
def «rapor¦report»():
    global «en_uzun¦longest»
    print(f"«calisma¦running»: {time.ticks_ms() // 1000} s, «basis¦presses»: {«basis¦presses»}, «en uzun tur¦longest round»: {«en_uzun¦longest»} ms")
    «en_uzun¦longest» = 0


«onceki¦before», «basis¦presses», «en_uzun¦longest» = 1, 0, 0
while True:
    «bas¦start» = time.ticks_ms()
    for «is_¦job» in «isler¦jobs»:
        «sira¦due», ms, «islev¦function» = «is_¦job»
        if time.ticks_diff(«bas¦start», «sira¦due») >= 0:
            «is_¦job»[0] = time.ticks_add(«sira¦due», ms)  # «“Şimdi + ms” deseydik gecikmeler birikirdi.¦With "now + ms" the delays would add up.»
            «islev¦function»()
    «en_uzun¦longest» = max(«en_uzun¦longest», time.ticks_diff(time.ticks_ms(), «bas¦start»))
