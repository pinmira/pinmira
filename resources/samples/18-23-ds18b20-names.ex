name: «Adli_Termometreler¦Named_Thermometers»
title: «Tek pinde adları olan termometreler (DS18B20)¦Thermometers with names on one pin (DS18B20)»
cat: python
lang: python
boards: pico
parts: «Bir ya da daha çok DS18B20, 4,7 kΩ direnç¦One or more DS18B20, 4.7 kΩ resistor»
wiring: «Bütün algılayıcıların VDD ucu → 3V3(OUT), GND ucu → GND, DQ ucu → GP18. Hepsi için tek direnç: GP18 ile 3V3(OUT) arasına.¦VDD of all sensors → 3V3(OUT), GND → GND, DQ → GP18. One resistor for all of them, between GP18 and 3V3(OUT).»
about: «Her DS18B20'nin fabrikada verilmiş bir adresi vardır; program adresi sözlükten bir ada çevirir. Ölçüm 0,75 saniye sürer. Program bu sırada durmaz: ölçümü başlatır, işini görür, süre dolunca sonuçları okur.¦Every DS18B20 has an address from the factory; the program turns it into a name with a dictionary. Measuring takes 0.75 seconds. The program does not stand still: it starts the measurement, goes on working, and reads the results when the time is up.»
try: «Algılayıcılardan birini avucuna al, ısınan adresi ADLAR sözlüğüne kendi verdiğin adla yaz. Simülatörde algılayıcı olmadığı için yalnız “algılayıcı yok” görürsün.¦Hold one of the sensors in your hand and write the address that gets warmer into NAMES with a name of your choice. The simulator has no sensors, so there you only see "no sensor".»
---
import time
from ds18x20 import DS18X20
from machine import Pin
from onewire import OneWire, OneWireError

«ADLAR¦NAMES» = {
    "28ff641e8d3c0c5a": "«kazan¦boiler»",  # «Örnek; kendi adreslerini yaz.¦An example; put in your own addresses.»
}
led = Pin("LED", Pin.OUT)
«hat¦bus» = DS18X20(OneWire(Pin(18)))


def «oku¦read»(«adres¦address»):
    «ad¦name» = «ADLAR¦NAMES».get(«adres¦address».hex(), «adres¦address».hex())
    try:
        t = «hat¦bus».read_temp(«adres¦address»)
    except Exception:  # «Bozuk veri: sürücü "CRC error" der.¦Damaged data: the driver says "CRC error".»
        return «ad¦name» + ": «okunamadi¦could not be read»"
    if t == 85:  # «Açılıştaki değer: henüz ölçmedi, beslemesi kesilmiş olabilir.¦The value after power-up: it has not measured, perhaps its supply was cut.»
        return «ad¦name» + ": «olcum yok¦no measurement»"
    return f"{«ad¦name»}: {t:.2f} C"


while True:
    «adresler¦addresses» = «hat¦bus».scan()
    if not «adresler¦addresses»:
        print("«Algilayici yok: DQ, direnc ve beslemeye bak¦No sensor: check DQ, resistor and supply»")
        time.sleep(2)
        continue
    try:
        «hat¦bus».convert_temp()  # «Hepsi aynı anda ölçmeye başlar.¦All of them start measuring at once.»
    except OneWireError:
        continue  # «Kablo tam bu sırada çıkmış.¦The wire came off just now.»
    «bas¦start» = time.ticks_ms()
    while time.ticks_diff(time.ticks_ms(), «bas¦start») < 750:
        led.toggle()  # «Beklerken yapılan işin yerine¦Stands for work done while waiting»
        time.sleep_ms(50)
    print(" | ".join(«oku¦read»(a) for a in «adresler¦addresses»))
