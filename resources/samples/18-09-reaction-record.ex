name: «Rekorlu_Tepki_Oyunu¦Reaction_Record»
title: «Tepki oyunu: rekor kartta kalır¦Reaction game: the record stays on the board»
cat: python
lang: python
boards: pico
parts: «Düğme¦Push button»
wiring: «GP14 → düğme → GND¦GP14 → button → GND»
about: «Işık yanınca düğmeye bas. Basış anını bir kesme mikrosaniye sayacından okuyup saklar; ölçüm bu yüzden döngünün hızına bağlı değildir. En iyi süre küçük bir dosyada durur ve kart kapanınca kaybolmaz.¦Press the button when the light comes on. An interrupt reads the moment of the press from the microsecond counter and keeps it, so the measurement does not depend on the speed of the loop. The best time is kept in a small file and is still there after a power cut.»
try: «Bir arkadaşınla sırayla oyna. Rekoru silmek için Dosyalar > Karttaki dosyalar bölümünden rekor.txt dosyasını sil.¦Take turns with a friend. To clear the record, delete record.txt under Files > Files on the board.»
---
import random
import time
from machine import Pin

«DOSYA¦FILE» = "«rekor¦record».txt"
led = Pin("LED", Pin.OUT)
«dugme¦button» = Pin(14, Pin.IN, Pin.PULL_UP)
«basis¦pressed_at» = None


def «basildi¦on_press»(pin):
    global «basis¦pressed_at»
    if «basis¦pressed_at» is None:  # «Yalnız ilk basış sayılır, sıçramalar değil.¦Only the first press counts, not the bouncing.»
        «basis¦pressed_at» = time.ticks_us()


«dugme¦button».irq(«basildi¦on_press», Pin.IRQ_FALLING)


def «rekoru_oku¦load_record»():
    try:
        with open(«DOSYA¦FILE») as file:
            return int(file.read())
    except (OSError, ValueError):  # «Dosya yok ya da içi bozuk¦No file, or nonsense in it»
        return None


def «bekle¦wait_press»(ms):
    """«Basılana ya da süre dolana kadar bekler; basıldıysa True¦Waits for a press or the end of the time; True when pressed»"""
    «bas¦start» = time.ticks_ms()
    while «basis¦pressed_at» is None and time.ticks_diff(time.ticks_ms(), «bas¦start») < ms:
        time.sleep_ms(1)
    return «basis¦pressed_at» is not None


«rekor¦record» = «rekoru_oku¦load_record»()
print("«Rekor¦Record»:", «rekor¦record» or "«yok¦none»")
while True:
    print("«Hazir ol...¦Get ready...»")
    «basis¦pressed_at» = None
    if «bekle¦wait_press»(random.randint(1000, 4000)):
        print("«Cok erken!¦Too early!»")
        time.sleep(1)
        continue
    led.on()
    «isik¦light_at» = time.ticks_us()
    «oldu¦done» = «bekle¦wait_press»(2000)
    led.off()
    if not «oldu¦done»:
        print("«Uyudun mu?¦Are you asleep?»")
        continue
    ms = time.ticks_diff(«basis¦pressed_at», «isik¦light_at») // 1000
    if ms < 100:
        print(ms, "«ms: bu bir tahmindi, sayilmaz¦ms: that was a guess, it does not count»")
    elif «rekor¦record» is None or ms < «rekor¦record»:
        «rekor¦record» = ms
        with open(«DOSYA¦FILE», "w") as file:
            file.write(str(ms))
        print(ms, "«ms: yeni rekor!¦ms: new record!»")
    else:
        print(ms, "ms, «rekor¦record»:", «rekor¦record»)
    time.sleep(1)
