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
