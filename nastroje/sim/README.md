# Rychlý simulátor obrany

Bitva bez grafiky (C++), asi 800× rychlejší než hra spuštěná naslepo. Slouží ke zkoušení balancu.
Čísla jednotek, pastí, zvířat a map si vyváží ze hry sám. Pravidla má opsaná v `sim.cpp`.

```
bash sim.sh run --games 200                                  # všechny taktiky na Údolí
bash sim.sh run --map les --tactics mistr,nej --games 500
bash sim.sh run --mul enemy.*.max_hp=0.9                     # zkouška jiných čísel (hru nemění)
bash sim.sh run --rozmisteni nahodne                        # dobre (výchozí), nahodne, spatne
bash sim.sh porovnej varianty.txt --games 200                # víc variant vedle sebe
bash sim.sh over 1                                           # srovnání se skutečnou hrou (asi 4 min)
```

`varianty.txt` má jednu variantu na řádek: `název: volby`, např. `slabší zvířata: --mul enemy.*.max_hp=0.9`.

## Jak moc mu věřit (ověřeno 28. 12. 2026, verze 129)

- Všech 21 jednotek, každá sama na mapě, vlny 1–9: ušlá vzdálenost zvířat se od hry liší nejvýš o 2,3 %.
- Stejné tahy jako ve skutečných hrách (Údolí): dosažená vlna se liší v průměru o 1 vlnu,
  simulátor je o něco přísnější (posun −0,5 až −0,7 vlny).
- Ostatní mapy a vylepšené pasti a zvířata z pozdních vln nejsou ověřené zvlášť.

Po změně herních pravidel (skripty, ne jen čísla) je potřeba upravit `sim.cpp` a pustit `sim.sh over`.
Na to upozorní sám. Důležitou změnu je dobré před vydáním potvrdit i ve skutečné hře.

Varianty vylepšení: `v:kyj:kamen` = jednotka, na které se řada kyje / kamene zastaví a bere hvězdy (`-` = vyvíjí se až nakonec). Po změnách balancu pusť všech 25 kombinací.

## Hráči, kteří přemýšlejí (od verze 169)
Staré taktiky hrají o dost hůř než skutečný hráč, na obtížnost proto používej tyhle příkazy:
- `sim.sh lide --map brod --games 6` – 100 různých hráčů (LIDI=400 víc), kolik jich vyhraje, kde prohrávají a jak daleko dojde boss. JEN_TY=1 = jen ti, kdo hrají podobně dobře jako skutečný hráč (jako_ty.txt).
- `sim.sh lide ... --endless --until 150` – kolik vln po dohrání vydrží.
- `sim.sh hrac --log hry.txt --map brod` – přehraje tah po tahu hráčovy hry z historie ve hře.
- `sim.sh plan / hledej` – jeden hráč / hledání nejlepší strategie (ZAKAZ=zblizka, strelci, hvezdy, pasti).
- `sim.sh lavice --map brod --games 5000 --waves 14` – síla jednotek za stejné maso: podle toho nacenit nové jednotky.
- `sim.sh zver` – cena druhů zvířat (pole threat v data/enemies): po přidání nového zvířete ji sem zapsat.
- Zkouška čísel bez zásahu do hry: `--set map.brod.k5=250000` (k = síla, f = maso, d = čas, 0 až 5), `--set map.brod.boss_hp=...`.
