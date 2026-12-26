name: «Asyncio_Cok_Is¦Asyncio_Many_Jobs»
title: «Aynı anda çok iş: asyncio¦Many jobs at once: asyncio»
cat: python
lang: python
boards: pico
parts: «Düğme, LED, 220 Ω direnç¦Push button, LED, 220 Ω resistor»
wiring: «GP14 → düğme → GND. GP15 → direnç → LED → GND¦GP14 → button → GND. GP15 → resistor → LED → GND»
about: «Her görev kendi başına çalışan bir program gibi yazılır. await yazan satırda görev bekler, o sırada ötekiler çalışır; saat hesabı yapman gerekmez. Düğme görevi, öteki göreve bir olayla (Event) haber verir.¦Every task is written like a program of its own. At a line with await the task waits and the others run meanwhile; you do not have to calculate with times. The button task tells the other one with an event.»
try: «yanip_son içindeki await asyncio.sleep_ms(300) satırını time.sleep_ms(300) yap ve en üste import time ekle: await kalmadığı için bu görev sırayı hiç bırakmaz ve öteki işler durur.¦Change await asyncio.sleep_ms(300) in blink to time.sleep_ms(300) and add import time at the top: without an await this task never hands over, and all the others stop.»
---
import asyncio
from machine import Pin

«kart_led¦board_led» = Pin("LED", Pin.OUT)
led = Pin(15, Pin.OUT)
«dugme¦button» = Pin(14, Pin.IN, Pin.PULL_UP)


async def «yanip_son¦blink»():
    while True:
        «kart_led¦board_led».toggle()
        await asyncio.sleep_ms(300)


async def «dugmeyi_izle¦watch_button»(«olay¦event»):
    while True:
        while «dugme¦button».value():
            await asyncio.sleep_ms(10)
        «olay¦event».set()
        await asyncio.sleep_ms(30)  # «Sıçramalar geçsin.¦Let the bouncing pass.»
        while not «dugme¦button».value():
            await asyncio.sleep_ms(10)
        await asyncio.sleep_ms(30)


async def «selam¦greet»(«olay¦event»):
    while True:
        await «olay¦event».wait()  # «Basılana kadar hiç işlem gücü harcamaz.¦Costs no computing time until somebody presses.»
        «olay¦event».clear()
        print("«dugme: uc kez yanip sonuyor¦button: blinking three times»")
        for _ in range(3):
            led.on()
            await asyncio.sleep_ms(80)
            led.off()
            await asyncio.sleep_ms(80)


async def «ana¦main»():
    «olay¦event» = asyncio.Event()
    asyncio.create_task(«yanip_son¦blink»())
    asyncio.create_task(«dugmeyi_izle¦watch_button»(«olay¦event»))
    asyncio.create_task(«selam¦greet»(«olay¦event»))
    «saniye¦seconds» = 0
    while True:  # «Bu işlev biterse bütün görevler de biter.¦When this function ends, all tasks end.»
        print("«saniye¦second»", «saniye¦seconds»)
        «saniye¦seconds» += 1
        await asyncio.sleep(1)


asyncio.run(«ana¦main»())
