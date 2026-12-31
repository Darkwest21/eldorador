# Rychlý simulátor obrany

Bitva bez grafiky (C++), asi 800× rychlejší než hra spuštěná naslepo. Slouží ke zkoušení balancu.
Čísla jednotek, pastí, zvířat a map si vyváží ze hry sám. Pravidla má opsaná v `sim.cpp`.

```
bash sim.sh run --games 200                                  # všechny taktiky na Údolí
bash sim.sh run --map les --tactics mistr,nej --games 500
bash sim.sh run --mul enemy.*.max_hp=0.9                     # zkouška jiných čísel (hru nemění)
bash sim.sh run --rozmisteni nahodne                        # dobre (výchozí), nahodne, spatne
bash sim.sh porovnej varianty.txt --games 200                # víc variant vedle sebe
bash sim.sh over 10                                          # stejné bitvy v simulátoru i ve skutečné hře (asi 25 min)
```

`varianty.txt` má jednu variantu na řádek: `název: volby`, např. `slabší zvířata: --mul enemy.*.max_hp=0.9`.

## Shoda se hrou (od verze 170)

`sim.sh over 10` odehraje na každé mapě 10 bitev (a 2 po dohrání, s přesouváním a prodejem) zároveň v simulátoru
a ve skutečné hře puštěné naslepo, se stejnými tahy i stejnou náhodou, a porovná je snímek po snímku
(`dvojce.sh`, `dvojce.py`). Odchylka nad 3 % = chyba a `overeno.txt` se nezapíše.

- `kostka.gd` = stejná náhodná čísla jako `Dice` v `sim.cpp`; `zamek.py` je dosadí do **kopie** hry. Nová náhoda
  v pravidlech se musí přidat na obě strany.
- `dvojce.gd` přehraje tahy ve hře. Když se něco liší: `dvojce.sh` s `DETAIL=od-do` vypíše stav po snímcích.
- Zkouší se pevný krok 20 snímků za vteřinu. Na telefonu je krok proměnlivý, to samo o sobě posune výsledky o pár procent.

Po změně herních pravidel (skripty, ne jen čísla) je potřeba upravit `sim.cpp` a pustit `sim.sh over`.
Na to upozorní sám.

Varianty vylepšení: `v:kyj:kamen` = jednotka, na které se řada kyje / kamene zastaví a bere hvězdy (`-` = vyvíjí se až nakonec). Po změnách balancu pusť všech 25 kombinací.

## Hráči, kteří přemýšlejí (od verze 169)
Staré taktiky hrají o dost hůř než skutečný hráč, na obtížnost proto používej tyhle příkazy:
- `sim.sh lide --map brod --games 6` – 100 různých hráčů (LIDI=400 víc), kolik jich vyhraje, kde prohrávají a jak daleko dojde boss. JEN_TY=1 = jen ti, kdo hrají podobně dobře jako skutečný hráč (jako_ty.txt, 30 hráčů; kdo vyhrával méně než 3 hry z 10, ten se nepočítá). ARMADA=1 vypíše armády na konci her.
- `sim.sh lide ... --endless --until 150` – kolik vln po dohrání vydrží.
- `sim.sh hrac --log hry.txt --map brod` – přehraje tah po tahu hráčovy hry z historie ve hře.
- `sim.sh plan / hledej` – jeden hráč / hledání nejlepší strategie (ZAKAZ=zblizka, strelci, hvezdy, pasti).
- `sim.sh lavice --map brod --games 5000 --waves 14` – síla jednotek za stejné maso: podle toho nacenit nové jednotky.
- `sim.sh zver` – cena druhů zvířat (pole threat v data/enemies): po přidání nového zvířete ji sem zapsat.
- Zkouška čísel bez zásahu do hry: `--set map.brod.k5=250000` (k = síla, f = maso, d = čas, 0 až 5), `--set map.brod.boss_hp=...`.
