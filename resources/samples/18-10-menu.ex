name: «Seri_Menu_Py¦Serial_Menu_Py»
title: «Seri monitörde menü¦A menu in the serial monitor»
cat: python
lang: python
boards: pico
about: «input() bir satır yazılana kadar bekler ve yazıyı verir. Menü bir sözlüktür: anahtar yazılan sayı, değer ise açıklama ile çağrılacak işlevdir. İşlevler de sayılar gibi bir sözlükte durabildiği için uzun bir if zinciri gerekmez.¦input() waits until a line has been typed and gives you the text. The menu is a dictionary: the key is the number you type, the value is a text and the function to call. Functions can live in a dictionary just like numbers, so no long chain of ifs is needed.»
try: «Kendi komutunu ekle: bir işlev yaz ve MENU içine 5 numarayla koy. Sayı sorulan yerde abc yaz: program hata vermek yerine yeniden sorar.¦Add a command of your own: write a function and put it into MENU as number 5. Type abc where a number is asked for: the program asks again instead of stopping with an error.»
---
import gc
import os
import time
from machine import Pin

led = Pin("LED", Pin.OUT)


def «sayi_sor¦ask_number»(«soru¦question», «en_az¦low», «en_cok¦high»):
    while True:
        try:
            n = int(input(f"{«soru¦question»} ({«en_az¦low»}-{«en_cok¦high»}): "))
            if «en_az¦low» <= n <= «en_cok¦high»:
                return n
        except ValueError:  # «int() yazıyı sayıya çeviremedi.¦int() could not turn the text into a number.»
            pass
        print("«Olmadi, yeniden dene.¦That does not work, try again.»")


def «yak¦switch»():
    led.toggle()
    print("LED:", "«acik¦on»" if led.value() else "«kapali¦off»")


def «yanip_son¦blink»():
    for _ in range(«sayi_sor¦ask_number»("«Kac kez¦How many times»", 1, 10)):
        led.on()
        time.sleep_ms(150)
        led.off()
        time.sleep_ms(150)


def «bellek¦memory»():
    gc.collect()
    print("«Bos bellek¦Free memory»:", gc.mem_free(), "«bayt¦bytes»")
    print("«Dosyalar¦Files»:", ", ".join(os.listdir()))


def «sure¦uptime»():
    print("«Calisma suresi¦Running for»:", time.ticks_ms() // 1000, "s")


MENU = {
    "1": ("«LED'i ac ya da kapat¦Switch the LED on or off»", «yak¦switch»),
    "2": ("«Yanip son¦Blink»", «yanip_son¦blink»),
    "3": ("«Bellek ve dosyalar¦Memory and files»", «bellek¦memory»),
    "4": ("«Calisma suresi¦Uptime»", «sure¦uptime»),
}

while True:
    print()
    for «no¦key» in sorted(MENU):
        print(«no¦key», "-", MENU[«no¦key»][0])
    «secim¦choice» = input("«Secimin (bitirmek icin q)¦Your choice (q to end)»: ").strip()
    if «secim¦choice» == "q":
        break
    if «secim¦choice» in MENU:
        MENU[«secim¦choice»][1]()  # «Tablodaki işlevi çağırır.¦Calls the function from the table.»
    else:
        print("«Boyle bir secim yok¦There is no such choice»:", «secim¦choice»)
