# Věžář

Jednoduchá tower defense v Godotu 4.7.2 (GDScript).

## Spuštění
1. Stáhni Godot 4 (standardní verze, ne .NET) z https://godotengine.org
2. V Project Manageru dej **Import** a vyber `project.godot`.
3. Spusť klávesou **F5**.

## Ovládání
Dole vyber Kyj, Kámen nebo Ostrý kůl a klikni/ťukni na dlaždici.
Jednotky patří na trávu, kůl do údolí.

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
- `scripts/`, `scenes/` – hra

Nový nepřítel = nový `.tres` v `data/enemies/` a přidat do `enemies` v `data/game.tres`.

## Test instalace
GitHub Actions („Test na Androidu“) vezme APK z větve `apk`, nainstaluje ho do virtuálního
Androidu, spustí a výsledek i s obrázky uloží do větve `vysledky`.
Původní Eldorador je ve větvi `eldorador-zaloha`.

## Vydání nové verze
1. Zvyš o 1 `BUILD` ve `scripts/version.gd`. Víc nic, `NAME`, `config/build` a `version/*` se dopočítají samy.
   Verze je jedno celé číslo všude (ve hře, v souborech, v commitu „38: co se změnilo“). Nikdy 0.38.
2. `nastroje/sestavit.sh vystup` (GODOT, KLIC, HESLO, NEWS v proměnných prostředí).
3. `Vezar-<build>.pck` a `verze.json` přidej do větve `aktualizace`. Hra se aktualizuje sama uvnitř.
Nové APK je potřeba jen při změně Godotu, oprávnění nebo `scripts/boot.gd`.
