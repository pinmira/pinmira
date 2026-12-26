name: «Kart_Raporu¦Board_Report»
title: «Kart raporu: kimlik, bellek, sıcaklık¦Board report: identity, memory, temperature»
cat: python
lang: python
boards: pico
about: «Kartın kendisi hakkında bildiklerini toplar: çipin değişmeyen kimliği, son açılışın nedeni, hız, boş bellek, boş dosya alanı ve çipin içindeki sıcaklık algılayıcısı. Bir sorun bildirirken bu satırları eklemek işi kolaylaştırır.¦Collects what the board knows about itself: the fixed identity of the chip, the reason of the last start, speed, free memory, free file space and the temperature sensor inside the chip. Adding these lines to a problem report makes help easier.»
try: «Parmağını çipin üstüne koyup programı yeniden çalıştır. Algılayıcı kaba ölçer: besleme gerilimi yüzde 1 saparsa sonuç yaklaşık 4 °C kayar. Simülatörde bu algılayıcı yoktur.¦Put a finger on the chip and run the program again. The sensor is rough: if the supply is off by 1 percent, the result moves by about 4 °C. The simulator does not have this sensor.»
---
import gc
import machine
import os

«NEDENLER¦REASONS» = {
    machine.PWRON_RESET: "«elektrik geldi ya da RUN dugmesi¦power came on, or the RUN button»",
    machine.WDT_RESET: "«bekci kopegi ya da machine.reset()¦watchdog or machine.reset()»",
}


def «sicaklik¦temperature»():
    «ham¦raw» = machine.ADC(machine.ADC.CORE_TEMP).read_u16()
    if «ham¦raw» == 0:
        return "«simulatorde yok¦not in the simulator»"
    volt = «ham¦raw» * 3.3 / 65535
    return f"{27 - (volt - 0.706) / 0.001721:.1f} C"  # «RP2040 veri sayfasındaki formül¦Formula from the RP2040 data sheet»


def «bos_alan¦free_space»():
    s = os.statvfs("/")
    return f"{s[0] * s[3] // 1024} / {s[1] * s[2] // 1024} KB"


gc.collect()
«RAPOR¦REPORT» = (
    ("«Kart¦Board»", os.uname().machine),
    ("MicroPython", os.uname().release),
    ("«Kimlik¦Identity»", machine.unique_id().hex()),
    ("«Acilis nedeni¦Started by»", «NEDENLER¦REASONS».get(machine.reset_cause(), "?")),
    ("«Hiz¦Speed»", f"{machine.freq() // 1_000_000} MHz"),
    ("«Bos bellek¦Free memory»", f"{gc.mem_free() // 1024} KB"),
    ("«Bos dosya alani¦Free file space»", «bos_alan¦free_space»()),
    ("«Cip sicakligi¦Chip temperature»", «sicaklik¦temperature»()),
)
for «ad¦name», «deger¦value» in «RAPOR¦REPORT»:
    print(f"{«ad¦name»:20}{«deger¦value»}")
