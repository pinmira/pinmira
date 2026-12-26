name: «Bekci_Kopegi_Py¦Watchdog_Py»
title: «Bekçi köpeği: takılan kart kendini kurtarsın¦Watchdog: a board that frees itself»
cat: python
lang: python
boards: pico
parts: «Düğme¦Push button»
wiring: «GP14 → düğme → GND¦GP14 → button → GND»
about: «Bekçi köpeği 3 saniye içinde beslenmezse çipi yeniden başlatır. Program onu ancak bütün işler çalıştığını bildirince besler. Bir iş takılırsa döngü dönse bile kart yeniden açılır. Bir kez başlayınca durdurulamaz.¦A watchdog restarts the chip unless it is fed within 3 seconds. The program feeds it only after every job has reported that it is alive. If one job hangs, the board starts again even though the loop still turns. Once started it cannot be stopped.»
try: «Karta yaz ile gönder, sonra düğmeyi 5 saniye basılı tut: ölçüm işi haber vermez olur ve kart yeniden açılır. Çalıştır yetmez, çünkü açılışta yalnız karttaki main.py çalışır. Simülatörde de olur: Simüle et, 5 saniye bas ve seri monitörü izle.¦Send it with Write to board, then hold the button for 5 seconds: the measuring job stops reporting and the board restarts. Run is not enough, because only the main.py on the board runs at the start. It works in the simulator too: Simulate, press for 5 seconds and watch the serial monitor.»
---
import time
import machine
from machine import Pin, WDT

led = Pin("LED", Pin.OUT)
«dugme¦button» = Pin(14, Pin.IN, Pin.PULL_UP)
«isler¦jobs» = {"«olcum¦measuring»": False, "«isik¦light»": False}  # «Kim haber verdi?¦Who has reported?»


def «olcum¦measuring»():
    if «dugme¦button».value() == 0:  # «Takılmış bir algılayıcının yerine: iş yarım kalır, haber vermez.¦Stands for a sensor that hangs: the job is not finished and does not report.»
        return
    «isler¦jobs»["«olcum¦measuring»"] = True


def «isik¦light»():
    led.toggle()
    «isler¦jobs»["«isik¦light»"] = True


if machine.reset_cause() == machine.WDT_RESET:
    print("«Bekci kopegi karti yeniden baslatti.¦The watchdog has restarted the board.»")

time.sleep(2)  # «Programı değiştirmek istersen bu sırada durdur.¦If you want to change the program, stop it during this time.»
«bekci¦dog» = WDT(timeout=3000)  # «Pico'da en çok 8388 ms¦At most 8388 ms on a Pico»
while True:
    «olcum¦measuring»()
    «isik¦light»()
    if all(«isler¦jobs».values()):
        «bekci¦dog».feed()
        for «ad¦name» in «isler¦jobs»:
            «isler¦jobs»[«ad¦name»] = False  # «Bir sonraki tur için yeniden haber beklenir.¦Everybody has to report again for the next round.»
        print("«beslendi¦fed»")
    else:
        print("«haber yok¦no report from»:", ", ".join(«ad¦name» for «ad¦name», «tamam¦alive» in «isler¦jobs».items() if not «tamam¦alive»))
    time.sleep_ms(500)
