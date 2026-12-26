name: «Ayarlar_JSON¦Settings_JSON»
title: «Ayarları JSON dosyasında sakla¦Keep settings in a JSON file»
cat: python
lang: python
boards: pico
about: «Ayarlar bir sözlükte durur ve dosyaya olduğu gibi yazılır. Dosya yoksa ya da bozuksa program olağan değerlerle çalışır. Yeni dosya önce başka adla yazılıp sonra eskinin yerine geçer: elektrik tam o anda gitse bile eski ayarlar durur.¦The settings live in a dictionary and go into the file as they are. If the file is missing or damaged, the program works with default values. The new file is written under another name first and then takes the place of the old one: even if the power fails at that moment, the old settings survive.»
try: «Programı birkaç kez karta yazıp yeniden başlat: açılış sayısı artar. Sonra >>> yanına sırayla f = open("ayar.json", "w"), f.write("{") ve f.close() yazıp dosyayı boz ve programı yeniden çalıştır. close() olmadan yazı dosyaya geçmez.¦Write the program to the board and restart it a few times: the number of starts goes up. Then damage the file: type f = open("settings.json", "w"), f.write("{") and f.close() one after the other next to the >>>, and run the program again. Without close() the text does not reach the file.»
---
import json
import os

«DOSYA¦FILE» = "«ayar¦settings».json"
«OLAGAN¦DEFAULTS» = {"«ad¦name»": "pico", "«aralik¦interval»": 1000, "«sinir¦limit»": 25.5, "«acilis¦starts»": 0}


def «oku¦load»():
    «ayar¦settings» = «OLAGAN¦DEFAULTS».copy()
    try:
        with open(«DOSYA¦FILE») as file:
            # «update: dosyada olmayan yeni ayarlar olağan değerinde kalır.¦update: new settings that are not in the file yet keep their default.»
            «ayar¦settings».update(json.load(file))
    except OSError:
        print("«Dosya henuz yok, olagan ayarlar¦No file yet, default settings»")
    except ValueError:
        print("«Dosya bozuk, olagan ayarlar¦File damaged, default settings»")
    return «ayar¦settings»


def «yaz¦save»(«ayar¦settings»):
    with open(«DOSYA¦FILE» + ".new", "w") as file:
        json.dump(«ayar¦settings», file)
    os.rename(«DOSYA¦FILE» + ".new", «DOSYA¦FILE»)  # «Tek adımda yer değiştirir.¦Takes the place in one step.»


«ayar¦settings» = «oku¦load»()
«ayar¦settings»["«acilis¦starts»"] += 1
«yaz¦save»(«ayar¦settings»)

for «ad¦name» in sorted(«ayar¦settings»):  # «MicroPython sözlükte sırayı korumaz.¦MicroPython does not keep the order of a dictionary.»
    print(«ad¦name», "=", «ayar¦settings»[«ad¦name»])
with open(«DOSYA¦FILE») as file:
    print("«Dosyada¦In the file»:", file.read())
