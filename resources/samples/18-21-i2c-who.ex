name: «I2C_Kim_Var¦I2C_Who_Is_There»
title: «I2C: hatta kim var, dirençler takılı mı?¦I2C: who is there, and are the resistors in place?»
cat: python
lang: python
boards: pico
parts: «Denemek istediğin herhangi bir 3,3 V I2C modülü¦Any 3.3 V I2C module you want to test»
wiring: «SDA → GP4, SCL → GP5, VCC → 3V3(OUT), GND → GND. İkinci hat: SDA → GP6, SCL → GP7¦SDA → GP4, SCL → GP5, VCC → 3V3(OUT), GND → GND. Second bus: SDA → GP6, SCL → GP7»
about: «Önce iki tel de sakinken yüksek duruyor mu diye bakar: I2C'de telleri yukarı çeken dirençler yoksa hiçbir parça bulunamaz. Sonra bütün adresleri tek komutla yoklar ve bilinen parçaların adını yazar.¦First it checks that both wires are high while nobody talks: without the resistors that pull the wires up, I2C finds nothing. Then it tries all addresses with one command and names the parts it knows.»
try: «Modülü çıkarıp takarken çıktıyı izle. Hiçbir şey bulunmuyorsa önce SDA ile SCL'nin yer değiştirip değiştirmediğine bak; kolay karışırlar.¦Watch the output while you unplug the module and plug it in again. If nothing is found, first check whether SDA and SCL are swapped; it happens easily.»
---
import time
from machine import I2C, Pin

«BILINEN¦KNOWN» = {
    0x23: "BH1750 («isik¦light»)", 0x27: "«LCD arka karti¦LCD backpack»", 0x3C: "OLED", 0x40: "INA219 / SHT21",
    0x48: "ADS1115 / TMP102", 0x50: "EEPROM", 0x68: "DS3231 / MPU6050", 0x76: "BME280 / BMP280",
}
«HATLAR¦BUSES» = ((0, 4, 5), (1, 6, 7))  # «Hat, SDA, SCL¦Bus, SDA, SCL»


def «yukari_cekili¦pulled_up»(pin):
    # «Çipin zayıf aşağı çeken direncine karşı yüksek kalıyorsa dışarıda bir direnç vardır.¦If it stays high against the weak pull-down of the chip, there is a resistor outside.»
    p = Pin(pin, Pin.IN, Pin.PULL_DOWN)
    time.sleep_ms(1)
    return p.value() == 1


while True:
    for «hat¦bus», sda, scl in «HATLAR¦BUSES»:
        «eksik¦missing» = [«ad¦name» for «ad¦name», pin in (("SDA", sda), ("SCL", scl)) if not «yukari_cekili¦pulled_up»(pin)]
        if «eksik¦missing»:
            print(f"I2C{«hat¦bus»} (GP{sda}, GP{scl}): «yukari ceken direnc yok¦no pull-up»:", " «ve¦and» ".join(«eksik¦missing»))
            continue
        i2c = I2C(«hat¦bus», sda=Pin(sda), scl=Pin(scl), freq=100_000)
        «bulunan¦found» = i2c.scan()
        print(f"I2C{«hat¦bus»} (GP{sda}, GP{scl}):", "«kimse yok¦nobody»" if not «bulunan¦found» else "")
        for «adres¦address» in «bulunan¦found»:
            print(f"  0x{«adres¦address»:02X}", «BILINEN¦KNOWN».get(«adres¦address», "«tanimadigim bir parca¦a part I do not know»"))
    print()
    time.sleep(3)
