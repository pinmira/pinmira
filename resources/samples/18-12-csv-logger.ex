name: «CSV_Kaydedici¦CSV_Logger»
title: «Ölçümleri CSV dosyasına yaz¦Log readings to a CSV file»
cat: python
lang: python
boards: pico
parts: «Potansiyometre ya da 0-3,3 V veren bir algılayıcı¦Potentiometer, or a sensor that gives 0 to 3.3 V»
wiring: «Potansiyometrenin ortası → GP26, iki ucu → 3V3(OUT) ve GND¦Middle of the potentiometer → GP26, its ends → 3V3(OUT) and GND»
about: «Saniyede on ölçümü kartın dosya alanına yazar, sonra dosyayı satır satır okuyup özet çıkarır. Dosyanın tamamı belleğe alınmadığı için kaydın uzunluğu fark etmez. CSV dosyasını tablo programları doğrudan açar.¦Writes ten readings a second to the file space of the board, then goes through the file line by line and sums it up. The file is never loaded as a whole, so its length does not matter. Spreadsheet programs open a CSV file directly.»
try: «Ölçüm sürerken düğmeyi çevir. Sonra olcum.csv dosyasını Dosyalar > Karttaki dosyalar bölümünden bilgisayara al ve grafiğini çiz.¦Turn the knob while it records. Then copy readings.csv to your computer under Files > Files on the board and draw a chart of it.»
---
import os
import time
from machine import ADC

«DOSYA¦FILE» = "«olcum¦readings».csv"
«ADIM¦STEP» = 100  # «İki ölçüm arası, milisaniye¦Milliseconds between two readings»
«EN_BUYUK¦BIGGEST» = 50_000  # «Bayt; dosya alanı dolmasın¦Bytes, so the file space does not fill up»
adc = ADC(26)


def «kaydet¦record»(«adet¦count»):
    if «DOSYA¦FILE» in os.listdir() and os.stat(«DOSYA¦FILE»)[6] > «EN_BUYUK¦BIGGEST»:
        os.remove(«DOSYA¦FILE»)
    «yeni¦new» = «DOSYA¦FILE» not in os.listdir()
    with open(«DOSYA¦FILE», "a") as file:  # «"a": var olanın sonuna ekle¦"a": add to the end of what is there»
        if «yeni¦new»:
            file.write("ms,volt\n")
        «sira¦due» = time.ticks_ms()
        for i in range(«adet¦count»):
            file.write(f"{i * «ADIM¦STEP»},{adc.read_u16() * 3.3 / 65535:.3f}\n")
            if i % 10 == 9:
                file.flush()  # «Kesintide en çok son on satır kaybolur.¦A power cut costs at most the last ten lines.»
            «sira¦due» = time.ticks_add(«sira¦due», «ADIM¦STEP»)
            time.sleep_ms(max(0, time.ticks_diff(«sira¦due», time.ticks_ms())))


def «degerler¦values»():
    with open(«DOSYA¦FILE») as file:
        file.readline()  # «Başlık satırı¦The heading»
        for «satir¦line» in file:
            yield float(«satir¦line».split(",")[1])


print("«Kaydediyor...¦Recording...»")
«kaydet¦record»(30)
«sayi¦count» = «toplam¦total» = 0
«en_az¦low», «en_cok¦high» = 9.9, 0.0
for v in «degerler¦values»():
    «sayi¦count» += 1
    «toplam¦total» += v
    «en_az¦low», «en_cok¦high» = min(«en_az¦low», v), max(«en_cok¦high», v)
print(f"{«sayi¦count»} «olcum¦readings», «en az¦lowest» {«en_az¦low»:.2f} V, «en cok¦highest» {«en_cok¦high»:.2f} V, «ortalama¦mean» {«toplam¦total» / «sayi¦count»:.2f} V")
