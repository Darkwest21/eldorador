# Věžař

Jednoduchá tower defense v Godotu 4.7.2 (GDScript).

## Spuštění
1. Stáhni Godot 4 (standardní verze, ne .NET) z https://godotengine.org
2. V Project Manageru dej **Import** a vyber `project.godot`.
3. Spusť klávesou **F5**.

## Ovládání
V menu se vybírá **Obrana** (boj) nebo **Osada** (hospodaření).
Obrana: dole vyber jednotku nebo past a ťukni na pole, druhé ťuknutí staví. Jednotky patří na trávu, pasti do údolí.
Osada: dole vyber budovu, umísti ji a potvrď. Pak ťukni na člověka a dej mu práci.

## Export (ověř podle aktuální dokumentace Godotu)
Nejdřív: Editor -> Manage Export Templates -> stáhnout šablony.

**Windows:** Project -> Export -> Add -> Windows Desktop -> Export Project.

**Android:**
1. Nainstaluj OpenJDK 17 a Android SDK (nejsnáz přes Android Studio).
2. Editor -> Editor Settings -> Export -> Android: nastav cesty k Javě a SDK.
3. Project -> Export -> Add -> Android -> Export Project (APK).

## Struktura
- `data/` – všechna čísla (jednotky, past, nepřátelé, `game.tres`)
- `scripts/data/` – popis, co který datový soubor obsahuje
- `scripts/`, `scenes/` – hra (`eko.gd` pravidla osady, `osada_kresba.gd` její kreslení, `cesty.gd` kudy lidé chodí)
- `nastroje/kresby.sh` – překreslí všechny obrázky a složí je do `art/list.png` a `scripts/listy.gd`

Nový nepřítel = nový `.tres` v `data/enemies/` a přidat do `enemies` v `data/game.tres`.

## Testy
Spouští se `godot --headless --fixed-fps 30 --path . -s test/<jméno>.gd`:
- `opravy.gd` – jedna zkouška na každou chybu, kterou jsme kdy opravili (nová chyba = nová zkouška)
- `pravidla.gd` – náhodné hraní, při kterém musí pořád platit pravidla (dřevo se neztrácí, nikdo neprojde zdí…)
- `pruchod.gd` – projde celou hru ťukáním na displej (bez `--headless` umí i fotit)
- `stare_hry.gd` – načte hry uložené starší verzí
- `vykon.gd` – čas snímku a počet kreslicích volání, `vyvazeni.gd` – robot hraje obranu

GitHub Actions („Test na Androidu“) nainstaluje na virtuální telefon verzi 39, nechá ji aktualizovat
z větve `aktualizace-test` a výsledek i s obrázky uloží do větve `vysledky`.
Původní Eldorador je ve větvi `eldorador-zaloha`.

## Vydání nové verze
1. Zvyš o 1 `BUILD` ve `scripts/version.gd`. Víc nic, `NAME`, `config/build` a `version/*` se dopočítají samy.
   Verze je jedno celé číslo všude (ve hře, v souborech, v commitu „38: co se změnilo“). Nikdy 0.38.
2. `nastroje/sestavit.sh vystup` (GODOT, KLIC, HESLO, NEWS v proměnných prostředí).
3. `Vezar-<build>.pck` a `verze.json` přidej do větve `aktualizace`. Hra se aktualizuje sama uvnitř.
Nové APK je potřeba jen při změně Godotu, oprávnění nebo `scripts/boot.gd`.
