# Co zbývá (po verzi 41)
## Stavba domu a pole v 6 krocích
Návrhy poslané (navrh-domecek.png, navrh-pole.png), čeká se na výběr a finalizaci A/B/C. Druh pole musí být znám už na začátku stavby.
## Začátek v osadě (požadavky 24. 12. 23:10)
- první spuštění: jen stan, z něj pomalu vyleze muž a žena; žena do stanu nosí sebrané plody
- ikonka sběru z keře: obvykle 2 sběry, po 1. polovina plodů, po 2. plody zmizí, keř zůstane
- mapa osady výrazně větší a pestřejší
- domeček: fronta verbování + možnost zrušit
- lov zvířat (muž), potřebuje nářadí
- bez nástrojů na začátku: kámen + větev -> pazourek (kácení), pak jednoduché kladivo; první nástroje o cca 70 % horší než od řezbáře
- řezbář: nový dům se skládkem; sekera, motyka, nůž (0,5 dřeva + 0,5 kamene), kladivo (1 dřevo), luk (větev + ? tětiva: navrhnout)
- pole jde stavět těsně u sebe; lidé přelézají plot (ženy opatrně)
- prasata obsluhují jen muži, vzniká kůže (využití zatím nevíme)
## Odsouhlaseno 24. 12. 23:18
- dům: kroky dle návrhu; oprava klipování v kroku 1 (hromada za provázek, lopata zapíchnutá v hromadě); finalizace A (prach, jiskry) i C (rozsvítí se)
- pole: kroky dle návrhu; oprava klipování dřeva v kroku 2; finalizace A+B+C (všechny)
- kamenolom: někdo těží, jeden chlap v domku opracovává, vedle viditelný sklad kamenů (navrženo 10 odběrů z hromady); později vylepšení na důl, opracovávač zůstává
## Vydáno 41 (25. 12.), jen souborem aktualizace (apk_min 23)
- Název pod ikonou v telefonu je pořád "Věžář": instalace nové APK z appky se v emulátoru po povolení "neznámé zdroje" sama nedokončí
  (po návratu je potřeba ťuknout znovu na Aktualizovat). Dořešit a ověřit v CI, než se zvýší apk_min.
## Po verzi 42 (25. 12. 00:40)
- uživatel: netestovat, jen když požádá; hlavně ať jde spustit a netrvá to dlouho; telefon Android 16
- zbývá: ozubené kolo v osadě + populace + nečinní (2x ťuk = vycentrovat); kácení v oblasti se značením; různé animace stavění;
  encyklopedie (jen co už potkal); dinosauři (jiná mapa); ptáci holub/orel/sup/kondor + boss obří vrána (silueta jako Argentavis)
- větší mapa: poslány návrhy A říční údolí / B palouk s jezerem / C čtyři kraje (doporučeno), čeká se na výběr
- otázka: má se po evoluci úroveň vrátit na 1? (zatím zůstává)

## Verze 43 (25. 12.)
- Po evoluci je jednotka nevylepšená (úroveň 1); trojitá šipka koupí tolik vylepšení, na kolik je jídlo.
- Fronta verbování (max 5) se zrušením; v osadě menu jen přes kolečko, vedle počet lidí a lidí bez práce.
- Dřevorubec drží okolí vybraného stromu; po označení člověka svítí místa, kam ho lze poslat.
- Čeká na schválení: krajiny a výběr mapy (80×48, /tmp návrh: Les, Step, Prales, Savana, Polopoušť, Tajga, Tundra) a zvuk kladiva A/B/C.
- K rozhodnutí: vyvinutá jednotka na 1. úrovni je slabší než plně vylepšená předchozí.

## Verze 44 (25. 12.)
- Zvuk stavění: A a B náhodně; C nechat, až bude kovové kladivo.
- Vyvinuté jednotky posílené (1. úroveň >= předchozí naplno), vylepšení přidává 20 % místo 35 %. Vyvážení vln neověřeno.
- Mapy, připomínky: bez rámečku, tábor náhodně, nebezpečné území neukazovat, zvířata mají různé síly a zrak. Ujasnit "2. varianta".

## Verze 45 – krajiny, mlha, stan, zvířata
- Nová hra: výběr krajiny (les, step, prales, savana, polopoušť, tajga, tundra, náhodná) s náhledem a obtížnosti (lehká, střední, těžká, smrtelná).
- Mapa 80×48, generuje se (scripts/krajiny.gd): řeky s brody, jezera, skály, hory, keře; tábor na náhodném místě. Staré hry zůstávají 40×24.
- Mlha: odkrývá se kolem lidí a budov, do neznáma lze člověka poslat.
- Začátek: stan, muž a žena. Žena sbírá z keřů (2 sběry, dorostou za 3 min) a nosí do stanu.
- 20 zvířat (scripts/zvirata.gd) se zrakem, počtem lovců a chováním; lov zatím bez nástrojů. Zranění/smrt podle obtížnosti.
- Obtížnost mění sílu nepřátel, jídlo na začátku a životy základny.
- Nevyzkoušeno: vyvážení a hraní na telefonu.

## Verze 46 – lov naslepo, nástroje, kamenolom, řezbář, stavění
- Lov: počet lovců se neukazuje. Muži čekají v úkrytu, ťuknutím na zvíře zaútočí. Zvíře může zabít (šance podle obtížnosti), poslední muž a žena nezemřou.
- Nová hra bez nástrojů: kameny a větve na zemi, pazourek a jednoduché kladivo (o 70 % pomalejší). Staré hry mají sekyru i kladivo od řezbáře.
- Kamenolom: kameník uvnitř opracovává, jiní muži nosí kámen ze skal (skála = 6 kamenů).
- Řezbář: sekyra, motyka, nůž, kladivo, luk; půlky surovin zůstávají na ponku. Lidé si pro nástroj dojdou sami.
- Stavění v 6 krocích s vlastní kresbou a animacemi, oslava po dostavění.
- Navrženo, čeká na odsouhlasení: označení více lidí najednou.
- Nevyzkoušeno na telefonu; vyvážení lovu a těžby jen simulací.

## Verze 47 – zánik osady, důl, farmy vedle sebe, encyklopedie
- Zemřít můžou všichni. Když nikdo nežije a na nového člověka nejsou suroviny, „Osada zanikla“ a hráč založí novou. Boj zůstává.
- Důl: vylepšení kamenolomu za 50 dřeva a 10 kamene, staví se. Kameník a až 3 horníci, každých 25 kamenů 5 dřeva na výztuhy (bez dřeva stojí).
- Farmy smí stát těsně u sebe; přes plot se leze (muž přeskočí, žena přeleze).
- Prasečí farma jen pro muže, každý třetí úklid dá kůži (zatím k ničemu).
- Encyklopedie v menu: jen to, co hráč potkal.
- Čeká na schválení: ptáci (holub, orel, sup, kondor), boss vrána (A/B), dinosauři; označení více lidí kroužkem.
- Zbývá: nápis „Věžař“ u ikony (chce nový APK), co osada odemkne do boje (nejdřív návrh).

## Verze 48 – ptáci, průzkum a sběr, hlášení chyby
- Ptáci v boji (holub od 4. vlny, orel 7., sup 9., kondor 12.), Černá královna od 12. vlny po šesti, občas místo ní Prokletá (přivolává malé vrány).
- Na letící dosáhnou jen střelci a vrhači, pasti je nezastaví.
- Povely průzkum (lupa) a sběr ze země (ranec); sebrané se nosí do stanu.
- Poznámky k verzím (scripts/novinky.gd – při každém vydání přidat řádek) a hlášení chyby do schránky.
- Nové ikonky pazourku, kladiva a sekyrky.

## Verze 49 – víc lidí najednou, dinosauři
- Podržet prst (0,45 s) a obkroužit lidi; povel dostanou všichni.
- Člověk nese nejvýš 2 kameny, 2 větve a 2 jídla; pro další si jde nejvýš 7 polí.
- Důl bez dřeva na výztuhy kope dál, s 25% skrytou šancí závalu (zahynou horníci uvnitř).
- Stan nemá krumpáč. V obraně nejsou vidět zamčené jednotky, pasti jsou vpravo.
- Dinosauři od 21. vlny (compsognathus, velociraptor 22, stegosaurus 23, triceratops 24, brachiosaurus 25 a po pěti). Vyvážení neověřeno.
- Čeká na schválení: T-rex (nový návrh), nabídka staveb rozdělená do okének. Mapy pro dinosaury později.

## Verze 50 – kategorie budov, kůže, animace výroby, T-rex
- Poznámky k verzím (i) a nahlášení chyby (!) jsou v Nastavení, z hlavního menu zmizely.
- Keře se při označení ženy neobkružují.
- Výroba: člověk klečí a tvaruje věc rukama, hotová vyskočí; nové zvuky knap a made.
- Pravidlo od hráče: každá nová věc (i nástroj a zbraň) musí mít animaci. Vývoj jednotky ji má.
- Budovy: 4 kategorie (Lidé, Jídlo, Suroviny, Nářadí) místo lišty, šipkou zpět.
- Řezbář: lepší prak (3 kůže, 1 větev) a lepší luk (5 kůží, 1 dřevo), jednou; dostřel +25 %.
- T-rex (varianta B) od 27. vlny po čtyřech. Vyvážení neověřeno.

## Verze 51 – živější stavění, první vlna ručně
- Stavitel střídá práce na různých místech (JOBS v eko.gd), pro polena chodí na hromadu a nosí je.
- Lopata v hromadě je malá. Zvuk „hotovo“ je varianta B (nastroje/hotovo.wav).
- První vlna se nespustí sama, odpočet běží až od druhé.
- Volné místo na listu kreseb je skoro pryč (4096×4040 z 4096): další kresby chtějí druhý list.

## Verze 52 – síť plošně, náhodný tábor, budovy postupně
- Síť: kameny dopadnou do plochy (splash 0,8 pole, rozestup 0,7).
- Mapa i tábor se losují zvlášť pro každou krajinu; v náhledu je stan.
- Odemykání: od začátku Domeček a Pila; po Pile Farma a Hájovna; po Domečku Řezbář; po Řezbáři Kamenolom; po Kamenolomu Radnice.
- Návrhy k výběru: menu lidí a základní nástroje. Mlha za krajem mapy: čeká na upřesnění.

## Verze 53 – menu lidí, mlha, krávy
- U člověka: Vyrobit / Poslat, šipka zpět. Pazourek (návrh C) a kladivo (návrh E).
- Mlha je bílá, lehce průhledná (shaders/mlha.gdshader). U kraje mapa přiroste (ORIGIN, STRIP, ROOM v eko.gd); staré uložené hry jen vpravo a dolů.
- Krávy (HERDS = prasata, krávy). Luk stojí kůži, vylepšený luk skrytý.
- Druhý list kreseb art/list2.png (pole a zvířata).
- Radnice po Domečku. Farma je v kategorii Suroviny. Zelené kroužky cílů zrušené.
- Čeká: různé mapy do Obrany (návrhy k výběru).

## Verze 55 (25. 12.)

- Bez kroužků u zvířat, útok hned, šelmy vidí dál (bezpečí jen 3,5 pole od stanu), výběr zůstává,
  tlačítko na obkroužení lidí, mlha po rozšíření mapy mizí 4 s bez hlášky, nový bizon.
- Schváleno: ohnivý šíp B (kometa). Knihovna vychází z návrhu 5 (srub se štítem) bez cedule, čeká na výběr.
- Vzácné suroviny: pískovec 1/2 nejpozději na 3. kusu, dehet 1/3 na 4., jedovaté borůvky 1/5 na 6.
  Surovina se umístí až ve chvíli, kdy člověk novou zem objeví, ať ji nejde minout (navrženo).

## Verze 54 (25. 12.)
- Tlačítka v osadě: čtverce 92×92 bez textu, v rohu značka, co stavba dělá, „i“ vlevo dole.
- Neprozkoumaná zem černá (shaders/tma.gdshader), bílá mlha jen u krajů, kde mapa může růst.
- Limit lidí 10, Radnice +5.
- Schváleno k dalšímu kroku: vzácné suroviny na nových kusech mapy: dehet 1/3 (nejpozději 3. kus),
  jedovaté borůvky 1/5 (nejpozději 5.), pískovec 1/2 (nejpozději 2.); všechny tři na jednom kusu jen výjimečně.
  Výzkumy: ohnivé šípy, jedovaté ostny, ostré zbraně. Stavba knihovny 2 min.
- Čeká na výběr: knihovna (5 návrhů), ohnivý šíp (4 návrhy).
- Mapy do boje (A–D, návrhy) a ničení překážek krumpáčem (dřevo 10 s, kámen 15 s, železo 25 s).

## Verze 56 (25. 12.)
- Knihovna (návrh 5 bez cedule): 20 dřeva + 10 kamene, 2 min, jen jedna, po Domečku.
- Výzkumy (60 s): ohnivé šípy (dehet; šípy a šipky zapálí, +50 % za 3 s), jedovaté ostny (jedovaté borůvky;
  kůly otráví, +75 % za 4 s), ostřejší zbraně (pískovec; boj zblízka +20 %). Ceny a síly jsou odhad.
- Vzácné suroviny na nových kusech: pískovec 1/2 (nejpozději 3.), dehet 1/3 (4.), borůvky 1/5 (6.).
- Útok zvířete: krev, smrt, lebka. Sbírání z keřů v kleku, lidé blíž. „i“ vpravo, výběr lidí vlevo.

## Verze 57 (25. 12.)
- Zvířata v osadě nově (nastroje/art_zver.py): vlk ve stylu A (srst a stíny), ostatní ve stylu B (výrazné).
  Vybral uživatel. Stoj a dva kroky chůze.

## Verze 58 (25. 12.)
- Mapy do obrany (scripts/mapy.gd): Údolí (původní), Brod, Soutěska, Pravěk. Výběr tlačítkem nahoře,
  jiná mapa začne boj znovu, osada zůstane. Starší uložená hra zůstane v Údolí.
- Překážky odstraňované krumpáčem za jídlo: dřevo 30 (10 s), kámen 50 (15 s), ruda 80 (25 s, +10 kamene
  do osady). Ceny jsou odhad.
- Brod: brod zpomaluje, každá 4. vlna povodeň (vše přes most), od 10. vlny část zvířat z jeskyně.
  Soutěska: v tunelu nelze zasáhnout. Pravěk: dinosauři od 3. vlny, dehet zpomaluje, gejzír zraňuje.
  Rozmístění a vyvážení jsou první návrh, uživatel ho zatím neschválil.

## Verze 59 (25. 12.)
- Oprava: označený člověk po povelu sbírat/průzkum stál (hromadný povel tak poslal o jednoho míň).
- Oprava: náklad v rukou se hýbe podle snímku chůze. Kresby přesahující rámeček se neuřezávají (scripts/presah.gd).
- Výběr mapy při vstupu do obrany z menu (tlačítko v boji zrušeno). Pravěk skrytý do dosažené 20. vlny.
- Překážky v obraně osadě nic nepřidávají (přání uživatele).
- Návrhy stromů (7 biomů × A/B/C) a temnější grafiky (A realismus, B olejomalba, C noc u ohně, D rytina)
  poslány, čekají na výběr. Nic z nich ve hře není.

## Verze 60 (25. 12.)
- Tlačítko Menu z bojové lišty pryč, menu je jen v ozubeném kolečku (přání: co nejméně přeplácané).
- Redesign grafiky (styly A–D) odložen na přání uživatele, připomenout, až bude chtít redesign.
- Poslány návrhy vylepšených stromů v dnešním stylu (9 druhů × A/B/C), čekají na výběr.

## Verze 61 (25. 12.)
- Stromy: všechny tři návrhy (A, B, C) od 9 druhů ve hře, střídají se podle pole (Art.varied). Přání uživatele.
- Kresby stromů v nastroje/art_stromy.py, vlastní list art/list3.png (na první list by se nevešly).

## Verze 62 (25. 12.)
- Terén osady: podklad kreslí shaders/zem.gdshader (hlína × tráva, plynule), ozdoby losuje osada_kresba.gd.
  Vyvýšeniny z návrhu C vynechány (přání uživatele), nejvíc se mu líbilo B.
- Keře, kameny, skály, pískovec, ruda, hory, kaktusy: tři podoby (nastroje/art_priroda.py). Jedovatý keř: dnešní vzhled + trny.
- Otevřené: pohodové věci do osady a postup do další doby (domy se vylepšují po jednom) – nápady probrat.

## Verze 63 (25. 12.)
- Měkčí zvuky tlačítek a hlášení (zvuky.py `soft`).
- Ikony ico_farm, ico_collect (ruka), kategorie Lidé = dům, Suroviny = pole.
- Pazourek zrušen; jednoduché kladivo dává muži i sekeru 1. úrovně (staré uložené hry se srovnají).
- Náhled stavby: mřížka, červená pole, důvod (`cell_trouble`, `why_not`).
- Čeká: výběr nového vzhledu pily.

## Verze 64 (25. 12.)
- Pila podle návrhu A (art.py), stavební kroky s otevřenou zadní stěnou.
- Čeká: výběr srdíčka se životy u stanu (návrhy A–F).

## Verze 65 (25. 12.)
- scripts/srdce.gd: srdce B na stanu (mizí, ťuknutí 4 s, výbuch na nule, pak konec hry). Nápis Základna zrušen.
- Čeká: výběr animace prohry (návrhy A–E).

## Verze 66 (25. 12.)
- scripts/porazka.gd: animace prohry (návrh B) se zvuky rip, growl, smash; přiblížení k táboru.

## Verze 67 (25. 12.)
- Nastavení: Hlavní menu pod zvuky, výrazné.
- Čeká: rozhodnutí o době měděné (uživatel si promyslí).

## Verze 68 (25. 12.)
- eko.gd `_work_after_build`: stavitelé po dostavbě nastoupí do budovy.
- Ovládání více lidí: zůstává lasso, uživatel zvažuje; nabídnuto dvojité ťuknutí.

## Verze 69 (25. 12.)
- Praporek kácení drag and drop; obdélník revíru jen při tažení.
- Čeká: ikonka nad nečinnými (návrhy A–F).

## Verze 70 (25. 12.)
- Volní: 1 klik = další volný + najetí, dvojklik = všichni volní.
- Skupina poslaná na farmu se rozejde po volných farmách (ženy pole, muži zvířata).
- Čeká: ikonka volných (3×5 návrhů), vykřičník nad nečinnými (varianty A).

## Verze 71 (25. 12.)
- Ikonka stavění přímo v nabídce člověka; bez základů otevře budovy a po položení jde stavět.

## Verze 72 (25. 12.)
- Ikonka volných = B5 (lopata), vykřičník A2 o 20 % menší.
- Stavba: hláška a červené políčko, když něco stojí přede dveřmi.
- Nápad k návrhu: otáčení budov, vlezení oknem (easter egg).

## Verze 73 (25. 12.)
- Dvojklik při stavění založí stavbu.
- Ťuknutí na staveniště → krumpáč: nezačaté hned (100 %), rozdělané lidé rozeberou (50 %).
- Farma 3×2.
- Čeká: návrh hromady s lopatou na staveništi.

## Verze 74 (25. 12.)
- Domeček: schovat až 3 lidi (svítí okna a kouř), tlačítko pustí ven. Zastavěné dveře = vlezou oknem.
- Demolice i rozebrání vrací 100 %.
- Hromada s lopatou u staveniště na náhodném volném místě.
- Čeká: návrhy ikonek demolice, šipky přesunu, interakce s předmětem, meče na zvíře.

## Verze 75 (25. 12.)
- Náruč se nepřičítá při novém povelu; upustí ji při práci a při boji; ťuknutí na stan/domek ji odnese.
- Značky: šipka (A, -20 %), kroužek za věcí, zkřížená kopí (D, -20 %).
- Keře: bez převlékání, košík se vytahuje za chůze.
- Čeká: ikonka demolice (zeď 1–5).

## Verze 76 (25. 12.)
- Demolice: rozebraná zeď s palicí (návrh 3).
- Praporek jen u označeného.
- Nová hra jen z hlavního menu: celá / obrana / osada; z nastavení odstraněno.
- Čeká: otočné budovy (model domu a pily, A rovně / B šikmo).

## Verze 77 (25. 12.)
- Pila: dřevo po zpracování (3,5 s), další dřevorubec čeká.
- Okno: otevře, zvedne nohu, vleze, zavře. Bez hlášky a červených dveří u domečku (easter egg).
- Košík po vyložení prázdný.
- Spadlý strom leží týž, dokud ho nerozřežou.
- Čeká: čas verbování (návrhy A–C), otáčení budov (A/B).

## Verze 78 (25. 12.)
- Hájovna: 2 lesníci, praporek a čtverec jako u kácení, sázení -> zalití kbelíkem -> okno (10 s).
- Sazenice podle krajiny.
- Odpočet (varianta B) na střeše: verbování, řezbář, knihovna, pila. Kruh kolem vybrané budovy.
- Dřevorubec po vykácení oblasti stojí. Přeskok/přelez plotu. Farma 9 s, +1 (motyka +2).
- Čeká: ukazatel populace (A-D), stromek u hájovny (A-E), otáčení budov (A/B).

## Verze 79 (25. 12.)
- Verbování: počitadlo lidí se plní zleva (A). Hájovna: břízky s hříbky (D), dům o kus užší.
- Farma: volba klas (sad, pšenice, kukuřice, slepice) / prase (prasata, krávy).
- Nový kraj: nápis, mlha se prolíná 8 s (chyba: druhé překreslení prolnutí rušilo).
- Průzkum: rozšiřující se spirála kolem tábora.
- Čeká: mapa s hlavami lidí (ikona A-C, podoba A-E). Otáčení budov zrušeno.

## Verze 80 (26. 12.)
- Mapa (ikona B, pergamen A v barvách krajiny): jen odkryté, vzácné suroviny, hlavy lidí; ťuknutí přesune pohled / označí.
- Sekyra a motyka: 1 dřevo + 1 kámen = 2 kusy. Bez nože a lepšího praku. Nová kresba motyky.
- Výroba: větší tlačítka, fronta v řadě nad nimi, ťuknutím se ruší a vrací suroviny.
- Čeká: info po podržení (A-C), jak si lidé berou nářadí, vykřičník u nečinných na mapě.

## Verze 81 (26. 12.)

- Lesníci už nezůstávají zavření v hájovně, chodí ošetřovat i velké stromy. Okno „i“ se vejde na obrazovku. Když někdo zahyne, 3,5 s bliká vykřičník a klepnutím tě přenese na místo. Člověk si bere nářadí ze skládku a nosí ho na zádech, staré prosté nářadí odloží a řezbář ho rozebere. Řezbář má novou animaci. Hlášení chyby si pamatuje poslední události i po vypnutí hry.
- Zaseknutí po útoku pižmoně (hlášeno na verzi 79) se nepodařilo zopakovat. Doplněna stopa na disku (user://stopa.json), přiloží se do dalšího hlášení.

## Verze 82 (26. 12.)

- Podrž prst na ikonce, postavené budově nebo surovině a ukáže se bublina, co to je a k čemu to je. Po puštění zůstane 3,5 s. Podržení nic nepostaví ani nevyrobí.

## Verze 83 (26. 12.)

- V osadě jsou vpravo tlačítka + a −. Oddálit jde víc než dřív, ať je vidět velká část krajiny. Dva prsty fungují dál.

## Verze 84 (26. 12.)

- Mapu jde posouvat prstem a přibližovat dvěma prsty nebo tlačítky + a − přímo v ní. Ze samotné hry tlačítka + a − zmizela. „+1“ za surovinu už přes mapu neprosvítá.

## Verze 85 (26. 12.)

- Mapa má vpravo nahoře křížek, kterým se zavře.

## Verze 86 (26. 12.)

- Mapa osady roste donekonečna a přibývá po velkých kusech; papírová mapka roste s tím, co objevíš. Poslání je vidět i přes mlhu. Kukuřice se sklízí po jednom klasu. Člověk má u sebe nejvýš 2 nářadí, nese je viditelně u sebe a sám si je vymění za lepší.

## Verze 87 (26. 12.)

- Ťuknutí na farmu s prasaty už hru nezasekne. Maso v obraně přibývá až po spuštění vlny a rozehraná obrana se otevře rovnou. Výběr mapy: ťukni na mapu, dole Zpět a Hrát. Údolí má rybník, stromy a květiny. Každá práce má vlastní oblečení. Lovec s lukem střílí z dálky. Nastavení, Grafika: zámek FPS a úsporný obraz proti sekání.

## Verze 88 (26. 12.)

- Obrana: po zoomu už mapa neujede a nezůstane šedý pruh. Vybraná stavba svítí zlatě a ukážou se volná políčka, po postavení se stavění zruší. Stromy stojí uprostřed políček, na kmen a rybník se nestaví. Kdo střílí, míří nejdřív na letce, holuba sundá jedna rána. Vlny jsou slabší. Síťaři hází o 1 s rychleji (3 kameny 30 %, 4 kameny 45 %, 5 kamenů 25 %).

## Verze 89 (26. 12.)
- Obrana: pro každou vlnu jiný poměr horní/dolní řada (30–70 %), malý boční rozptyl.
- Medvědi (hnědý i lední) překreslení; řev, sykot, ržání, troubení; zvuk rány tlapou; zvířata se občas ozvou.
- Zvířata obcházejí překážky (hledání cesty), nezaseknou se mezi kameny.
- Zranění už nevede k samovolnému léčení/útěku; šance zranění poloviční.
- Stavitelé po dostavbě pokračují na další stavbě do 20 polí.
- Lučištníci dvojnásobný dohled. Pevné místo tlačítka fronty. Nečinný řezbář v houpacím křesle.
- Hlášení chyby: celý text je vidět na obrazovce.

## Verze 90 (26. 12.)
- Menu Nová hra (návrh A): tři karty, Zpět vlevo dole, Začít vpravo dole (scripts/nova_karta.gd).
- U vybrané jednotky proužek zranění a dosah teď → po vylepšení, tečky úrovně (scripts/sila.gd).
- Otevřené: luky pro více lidí (čeká na upřesnění), evoluce Kámen→Prak dává skoro nic.

## Verze 91 (26. 12.)
- Lov lučištníků bez označení: ťuknutí na zvíře, počet 1–5 se vybere jednou (bow_party se ukládá), podržením změna.
- Evoluce se vyplatí: 1. úroveň dalšího stupně ≈ +20 % zranění za sekundu proti předchozímu na max, damage_per_level
  vyvinutých 0.15, dosah u střelců neklesá. Síť → Katapult byl dřív velký propad, srovnáno.
- Proužek u plně vylepšené jednotky ukazuje hodnoty po vývoji.

## Verze 92 (26. 12.)
- Schopnosti jednotek (čísla v scripts/schopnost.gd, v datech skill / skill_every / skill_chance). Zadal Tomáš; čísla
  „jak často“: sekera 25 %, kopí 4., kuše 5., kanón 3., balvan leží 5 s, cíl výbušného šípu 2×.
- Doplněno navíc (dá se změnit): odhozené zvíře 3 s nejde odhodit znovu; kartáč jen nablízko (4,5 pole), jinak
  kanón střílí kouli a zkusí to příště; balvan zatarasí jeden pruh; mršinu má jen menší Katapult.
- scripts/lezici.gd (mršina, balvan), scripts/kartac.gd, efekty jednotek se kreslí nad zvířaty.

## Verze 93 (26. 12.)
- Zvuky: zvířata, ptáci, past a výbuch rakety hlouběji a tišeji (útoky jednotek se líbí, nechané).
- Výzdoba (stromy, kameny, klády, porost) jde odstranit krumpáčem; porost nový druh "bush" (5 s, 15 jídla).
- Proužek se zraněním a dosahem jen při podržení tlačítka vylepšení/vývoje (a 3,5 s po puštění).
- wave_pause 15 → 20 s; první vlnu dál pouští hráč.

## Verze 94 (26. 12.)
- auto_wave zrušeno: od 2. vlny vždy odpočet 20 s (jinak šlo nečinně sbírat maso).
- Proužek vylepšení se skládá podle šířky textu (dřív se překrýval); síť a rakety ukazují celou salvu (průměr).
- Podržení jednotky (lišta i mapa): meč, kruh, blesk místo věty.
- Obtížnost beze změny (hráč umírá kolem 8. vlny).

## Verze 95 (26. 12.)
- Celá čísla: dosah ×10, rychlost útoku za minutu, bez desetinných míst.
- Tři šipky jen při 2+ dostupných vylepšeních.
- Prodej jednotky (70 % z vloženého): čeká na výběr ikony, návrhy ukázány.

## Verze 96 (26. 12.)
- Prodej jednotky: tlačítko s měšcem, dvě ťuknutí, 70 % z koupě, vylepšení a vývojů.
- Dosah a rychlost útoku zpět na desetinná čísla; poškození celé (od ,4 nahoru).
- Čeká na rozhodnutí: silnější vylepšení / vývoj celé řady, pasti.

## Verze 97 (26. 12.)
- Spam "Další vlna" (hráč došel na vlnu 41): během vybíhání je tlačítko vypnuté.
- Nastavení: Restart obrany (osada zůstane). Prodej úplně vpravo.
- damage_per_level 1/3 (naplno 2×), každý vývoj L1 = 1,5× předchozí naplno. Pozdní vlny budou lehčí.
- Pasti 3 stupně: kůl 8/12/16 % života (strop 50 % na zvíře), bahno 1,8/2,5/3,2 s a tmavne. Kůly.tres zrušen.
- Čeká na výběr: vzhled kůlů, tlačítko vývoje, nové menu nastavení.

## Verze 98 (26. 12.)

- Vývoj celé řady: tlačítko se dvěma šipkami nahoře, dole karta pro každou řadu, na dvě ťuknutí. Cena jako tři plně vylepšené jednotky. Vyvinou se i stojící jednotky (začínají nevylepšené) a stavění pak staví nový druh. Vývoj jedné jednotky zůstává.
- Jednotka si pamatuje, kolik jídla do ní šlo; prodej vrací 70 % z toho.
- Prodej: měšec vedle kolečka zapne režim, ťuknutí na jednotku a fajfka. Křížek režim zavře.
- Nastavení: řádky s ikonkami, dole velké ikony (menu, restart obrany), místo na dvě další.
- Kůl: 1. a 2. stupeň jeden velký (2. od krve), 3. jáma s hroty a kostmi.

Nápad na později: po dinosaurech temný les (slimák s lebkou, vlk kostlivec, několik druhů pavouků, duch). Nejdřív ukázat návrhy.

## Verze 99 (26. 12.)

- Jáma s hroty: 98 vyšla se starší kresbou jámy, teď s kostmi, lebkou a viditelným dřevem.

## Verze 100 (26. 12.)

- Kůl: jeden kůl, stupně 1 čistý, 2 provaz a půl krve, 3 ostny, lebka a celý od krve. Vývoj na Kůly (tři kůly, stejný postup krve): 20/25/30 % života, strop 70 %, od vlny 6, jednotlivě po plném vylepšení nebo celou řadou. Jáma s hroty zrušena.
- Dosah: stačí, že do kruhu zasahuje tělo zvířete.
- Spojené vnitřní rohy okraje cesty a břehu.
- Restart obrany z nastavení zůstává na stejné mapě (z hlavního menu se mapa vybírá dál).

Nápad (nedomyšlený): 3 šipky, hvězda, 3 šipky, druhá hvězda, 3 šipky, třetí hvězda = vyšší hodnost. Speciální útoky bez nápisů, výraznější efekty.

## Verze 101 (26. 12.)
- Málo masa: červené ceny, počítadlo a tlačítko se zatřesou, zvuk.
- Restart obrany: životy a maso podle obtížnosti.
- Hlášení chyby: záznam menu, stran a stavění (kvůli nahlášenému "obrana nefunguje", zatím nevyvoláno).
- Návrh hodností poslán, čeká na výběr.

## Verze 102 (26. 12.)
- Prohra už nemaže osadu (dřív Save.delete celé hry). "Hrát znovu" = stejná mapa, menu dál nabízí Obranu i Osadu.
- Obrana bez uložené hry začne hned (osada dostane les), bez výběru krajiny.
- Pasti: zlatý obrys, 1 i 3 šipky, čísla po podržení, přesun, prodej.
- Kůl bere procento ze zbývajícího života (strop 50 / 70 % zůstal).
- Speciální útoky bez nápisů, jemnější záře a čáry. Vír sekery beze změny.
- Verze 101: tvrzení o opravě životů po restartu bylo mylné (hra to už uměla), zbytečný kód odstraněn.

## Verze 103 (26. 12.)
- Hodnosti A: 3 šipky → hvězda → znovu, až 3 hvězdy. Krok n stojí upgrade_cost*n, od první hvězdy přidá jen půl poškození. Dosah už neroste. Jednotka s hvězdou se nevyvíjí (ani vývojem řady).
- Málo masa: jemná červená, zatřesení, i u vylepšit/přesunout/vývoj/karet řad; tlačítko se roztáhne podle ceny.
- Zvuky: horn, die, build, place_stake, place_mud, bones.
- Návrh dosahu (5 možností, doporučena 3) čeká na výběr.

## Verze 104 (27. 12.)
- Zbraně na blízko: d <= dosah + e/2 (e = půl těla směrem k jednotce, EnemyData.body změřeno z obrázků). Střelci beze změny. Šipky dál přidávají i dosah (čeká na potvrzení).
- Bahno: 10/20/30 %, jen po dobu dotyku (Enemy.muds), bez času. Ikona tlapy (ico_paw). Evoluce bahna později.

## Verze 105 (27. 12.)
- Oprava: podržení vývoje ukazovalo čísla hvězdy (chyba z 103).
- Hvězda: 1. zdvojnásobí sílu jednotky se 3 šipkami (×2 → ×4), další šipka po hvězdě +2/3 základu, další hvězda ×8 a ×12.
- Tlačítko hvězdy úplně vpravo; při prvním ťuknutí okno s vysvětlením (hra stojí, křížek, pak už nikdy).
- POOR zpět na (1.0, 0.36, 0.3).
- Tipy (9 návrhů) čekají na schválení; přepínač v nastavení, výchozí vypnuto.

## Verze 106 (27. 12.)
- Tipy (scripts/tipy.gd): přepínač v nastavení, výchozí vypnuto; 9 herních (jednou), 7 v menu (15 s / ťuknutí). Zapnutí je ukáže znovu.
- Oprava textu u hvězdy: všechny jednotky mají speciální útok (kyj ránu do okolí, kámen hovno).
- Bublina po podržení kůlu/bahna (tlačítko i past na mapě) ukazuje číslo s ikonkou.

## Verze 107 (27. 12.)
- Bahno: 25 / 35 / 45 %.

## Verze 108 (27. 12.)
- Ceny vývoje a šipek rostou se stupněm; hvězda = aspoň 2× vývoj (u posledních jednotek 2× šipka).
- late_wave 10 -> 5 (životy nepřátel rostou rychleji od 6. vlny).
- Vlny běží souběžně, nejvýš 2 navíc než se pole vyčistí.
- Dýka: bonus jen zezadu.

## Verze 109 (27. 12.)
- Karty vývoje řad zmenšené (232 px), pět se jich vejde vedle sebe.

## Verze 110 (27. 12. 2026)
- Bossové želva (3 vzhledy podle mapy, dvě fáze) a sob vůdce (družina 8 kanců, +50 %, bahno ruší).
- 8 zvířat z osady do obrany po mapách; kanec sprint, hroch brnění.
- Výhra mapy (20/25/30/35), životy +0/15/30/50 %, mapy se odemykají postupně, pak nekonečně.
- Temný les: jen návrhy, čeká se na výběr.

## Verze 111 (27. 12.)
- Temný les (mapa 5, po výhře v Pravěku): dva vchody, 40 vln, vlastní potvory, obří had jako poslední boss.
- Mapy se při každé nové obraně trochu liší (posunuté ohyby, překlopení, jiné překážky); podoba se ukládá s obranou.
- Údolí: pár překážek na rozbití.
- Lišaj (Brod, Soutěska), larva (Údolí, Brod), sršeň (Pravěk).
- Čeká na rozhodnutí: čím bude Temný les zvláštní (mechanika mapy).

## Verze 112 (27. 12.)
- Oprava: duch oživoval padlé pořád dokola, teď nejvýš dvakrát (po třech).

## Verze 113 (27. 12.)
- Brod až za Soutěskou (30 vln, životy ×1,3), Soutěska druhá (25 vln, ×1,15). Vyhrané mapy zůstávají otevřené.
- Temný les pročištěný (méně pavučin, mlhy, očí a překážek).
- Úplněk každou 5. vlnu: +30 % rychlost, zombie z hrobů (rozbitý hrob nikoho nevydá).
- Tma na 3., 8., 13. … vlně 20 s: dosah na půl, nejméně 1,5 pole (boj zblízka beze změny).

## Verze 114 (27. 12.)
- Při odstraňování překážky jen nářadí v jejím políčku (dělník se překrýval s jednotkou). Nová ikona krumpáče.
- Údolí: jen 9 překážek (dřív přes 25), bez soba. Ve výběru map už se nepíše o výhře.

## Verze 115 (27. 12.)
- Výběr mapy: karty se zmenšují podle počtu (1, 2, 2+1, 2x2), pátá mapa (Temný les) na druhé stránce za šipkou. Náhledy jsou fotky v art/mapy (po změně mapy znovu vyfotit: nastroje/nahledy.gd a oříznout y 72-648).
- Nový zvuk prohry sladěný s animací.

## Verze 116 (27. 12.)
- Tři šipky: nové plan() u jednotek a pastí, kroky až na maximum včetně vývoje (hvězdy jen u těch, co se už nevyvíjí). Po podržení panel ukáže konečné hodnoty a obrázek výsledné jednotky.
- Soutěska a Brod: velcí dinosauři nechodí, compsognathus (od 10. vlny, 5 %) a velociraptor (od 16., 3 %) jen po jednom.

## Verze 117 (27. 12.)
- Šipky: cena = ARROW_SHARE (0,2) × cena jednotky × (1, 1,25, 1,5), po hvězdě ×(1+2×hvězdy). Hvězdy a vývoj řady beze změny.
- Kámen 50 masa / 12 poškození, prak 26, oštěp 100. Vlny: late_wave 8, hp_late_growth 0,03 (dřív 5 a 0,015). Kůl 10/15/20, Kůly 25/30/35 %.
- Odhad z bota (test hry bez hráče): Údolí a Soutěska jdou dohrát, Temný les padá už ve 3.–5. vlně (před změnou i po ní), neupravován.
- scripts/nacitam.gd: závoj při znovunačtení; restart obrany po prvním ťuknutí zlatý a pulzuje.

## Verze 118 (27. 12.)
- Přesun jednotek a pastí: stále úplně vpravo, cena 10 % z paid (nahoru). Evoluce celé řady se do paid nepočítá.
- verze.json má size a apk_size, nastavení je ukazuje u nabídky aktualizace.

## Verze 119 (27. 12.)
- Balanc po 16 zkušebních hrách (/tmp bot): ARROW_SHARE 0,3; vlastní růst vln Údolí 0,085/0,05, Soutěska 0,083/0,042. Vyhrají jen 2 ze 16 taktik. Brod je pro bota moc těžký už dřív (padá 9.–14. vlna), neupraven.
- Trojitá šipka nekupuje hvězdy; tlačítko s hvězdou stojí vpravo hned vlevo od přesunu.

## Verze 120 (27. 12.)
- efekt_krunyr.gd a efekt_odhoz.gd; enemy stojí a nejde zranit 1,5 s při vylézání; odhození 260 px/s + hvězdičky.
- Čeká na výběr: dosah jednotek na blízko (návrhy A–E), jedna obtížnost pro obranu.

## Verze 121 (27. 12.)
- Dinosauři A, E, F (art_dino.py, data/enemies, efekt_plivanec.gd, trumpet_every/spit_every). Jen Pravěk (mapy.gd waves). Balanc Pravěku netestován.

## Verze 122 (27. 12.)
- Melee dosah 1.5, šipky +10 % rychlosti (unit.gd MELEE_HASTE). Obrana napevno "tezka" (main.gd DEFENCE). Bot: 281 her na Údolí bez výhry (nejdál vlna 16/20). Endless mode později.

## Verze 123 (27. 12.)
- Stan: životy u stanu (Enemy.camp). Poslední vlna (waves.last). Maso po restartu 187. Čísla jen při držení. Hvězda zblízka i rychlost. Stručná encyklopedie (Schopnost.short).

## Verze 124 (27. 12.)
- Trasa protažená za okraj (enemy._past_edge). start_food 200. Hvězda: tip jednou za hru. wave_manager.RETIRE. Kůly o 50 % dražší.

## Verze 125 (27. 12.)
- Hvězda: po ní jen další hvězdy. k-tá hvězda = 80 % výkonu a ceny k-tého dalšího stupně řady (unit.gd STAR_SHARE, _stage); za koncem řady ×2.5 výkon, ×1.5 cena. Zblízka +0.1 dosahu za hvězdu. Šipky koupené po hvězdě se při nahrání vrátí. Přesun 15 % (i pasti). Bot na Údolí: stejné výsledky jako 124, bez výhry.

## Verze 126 (27. 12.)
- base_lives 22 (bez násobku obtížnosti), 1 s zámek tlačítka Další vlna (hud.NEXT_GAP), kámen 1.5 s, prak 1.36 s. Velké změny balancu a mechanik jen po schválení. Otevřené návrhy: hvězdná cesta po krocích (ťuknutí: hvězda + 3 šipky na stupeň), želva −20 % života.

## Verze 127 (28. 12.)
- Stříbrná cesta po krocích: hvězda a 3 stříbrné šipky na stupeň, 3. hvězda je jedna velká (jeden krok za cenu celého stupně). Ceny kroků unit.gd STAR_SPLIT. Staré hvězdy se nahrají jako celý stupeň ("ranks": 2).
- Lišta: vývoj/šipka vlevo, velké vylepšení druhé, hvězda se stříbrným rámem vedle přesunu. Když se čísla nevejdou, jsou nad lištou.
- Želva jen v Údolí −20 % (turtle_a 1200, bare 400); vrátit = 1500/500.

## Verze 128 (28. 12.)
- base_damage globálně: 1→1, 2→1, 3→2, 4→2, 5→3, 6→3, 8→4, 10→5, 12→6, 15→8.
- Bot na Údolí (celé hry, 4 na taktiku): nej. mistr 17–19 a 1 výhra; hvězdy/nej 16–18; jen kameny 16–17; vyvážené 15–16; jen kyje 7 (zblízka neumí ptáky). Silné taktiky stojí na Kameni – návrh posílit zblízka čeká na schválení.

## Verze 129 (28. 12.)
- Údolí growth 0.074, late_growth 0.035 (bylo 0.085/0.05, tj. strmější než druhá mapa). Zblízka damage +25 % (15, 46, 153, 383, 1208, 4528), platí na všech mapách.
- Bot, 3 hry na taktiku: hvězdy 3/3, mistr 2/3, střelci 2/3, nej 1/3, vyvážené 1/3, kameny→praky 1/3; většinou zblízka 0 (vlna 15–16), náhodné 0. Varianta 0.07/0.03 byla moc lehká (i sypání kamenů 3/3), 0.078/0.04 ještě přísná.

## Verze 130 (28. 12.)
- Cíle od Darkwesta: kombinace 85 %, melee+range bez hvězd 60 %, jen střelci 30 %, jen zblízka 0 %.
- Zblízka damage ×1,38, střelci a stroje ×0,905 (proti 129). Ověřeno jen simulátorem (nastroje/sim), Údolí, 300 her: kombinace 89, mix 60, střelci 33, zblízka 0, hvězdy na kyjích 84 (zatím silnější než mix, neřešeno).

## Verze 131 (28. 12.)
- Darkwest: Prokletá vrána je finální boss a musí to být znát; každá mapa má mít svého (zatím jen Údolí, ostatní jako návrhy A/B, čeká se na výběr).
- Vrána přiletí sama po poslední vlně (20), ohlášení přes obrazovku, pruh životů nahoře, záře, nejde odhodit, po 1/3 a 2/3 života řev (ohluší do 5 polí na 3 s), volá vranky, u stanu ubere vše (22). Životy 1360. Jako vzácná náhrada Černé královny už nechodí.
- Simulátor (Údolí, 150 her): kombinace 83, mix 53, střelci 39, zblízka 0, hvězdy na kyjích 81.
- Rychlosti 0,5 / 0,75 / 1 / 2 / 3. Testovací režim: tlačítko s vránou pustí rovnou bosse (a když nic nestojí, postaví armádu).

## Verze 132 (28. 12.)
- Darkwest: boss má volat víc vran; „Rychlost“ problikává; po výhře dvě nabídky přes sebe; u kyje prý ikonka masa místo hvězdy (nepodařilo se zopakovat, vyžádán screenshot). Obtížnost zatím neměnit.
- Vrána: 6 vranek po 6 s (dřív 3 po 7 s), životy 950 (dřív 1360), aby obtížnost zůstala. Simulátor (Údolí, 150 her): kombinace 86, mix 53, střelci 39, zblízka 0, hvězdy na kyjích 81. Bez snížení životů by kombinace spadla na 27.
- Rychlost: tlačítka se vejdou do řádku, řádek sám nereaguje. Pauza se neotevře přes výhru a výhra pauzu zavře.
- Otevřené: rozbor vylepšení Oštěpu s vrhačem (hvězda 305: +35 % poškození za sekundu; Luk 380: +26 % bez Rychlopalby), čeká na rozhodnutí. Bránit dál zatím nic nedává (jen nejvyšší vlna se ukládá, nikde se neukazuje).

## Verze 133 (28. 12.)
- Darkwest: v Soutěsce musí objekty sedět do čtverců; 22 vln. Hory 2×2 a prostřední 3×3, tunel přesně 3×2, překážky nejvýš 64 bodů, stan 2×2, nový náhled mapy. Volba "tight" v mapy.gd.
- Soutěska, zvířata (návrh, čeká na schválení): dingo, hyena, papoušek místo holuba, slon místo mamuta, žirafa místo medvěda, marabu místo Černé královny; z Údolí aspoň ze začátku nikdo. Boss nosorožec: narazí do protější strany a omráčí jednotky v bloku asi 2×2 na 2,5 s. Co dalšího do mapy, se teprve vymýšlí.

## Verze 134 (29. 12.)
- Darkwest: zvířata ve skále Soutěsky nesmí být vidět ani s ukazatelem životů (shader map.rock_cover na pozemní nepřátele, díra podle tunelu).
- Darkwest: hříčky na ťukání bez vlivu na hru (scripts/hricky.gd): strom = po 3 ťuknutích jablko, kámen = po 5 se nakloní a červík si ho stáhne zpět, jezero aspoň 2×2 = po 20 obří ryba, hora = po 5 balvan, který zůstane na hoře.
- Oprava: uložená jednotka na nově zablokovaném poli se přesune na nejbližší volné (dřív by zmizela).
- Čeká: překreslit žirafu, slona, marabu a nosorožce (boss, rozzuří se a rozeběhne) a ukázat návrh.

## Verze 135 (29. 12. 2026)
- Soutěska: dingo, hyena, papoušek, žirafa, slon, marabu africký; boss nosorožec (až 3x zuří a naráží, omráčí 2x2 blok na 2,5 s).
- Nový tygr (živý i mrtvý), šipky směru na začátku mapy, pasti nejdou přesouvat.

## Verze 136 (29. 12. 2026)
- Nosorožec naráží v každé zatáčce (před stěnou), bez limitu.
- Soutěska: napajedlo 2x2 s krokodýlem (12 ťuknutí); kaktus 7 ťuknutí = vítr se suchým keřem (pauza 10 s na celé mapě).
- Každá věc na mapě se po ťuknutí zachvěje / zašplouchá.
- Ve hře jen číslo vlny; na kartách map rekord.

## Verze 137 (29. 12. 2026)
- Zvuky: vlastní pro prak, vrhač, kuši, samostříl, oxybelés a balistu; katapulty se liší výškou.
- Rekord mapy = poslední vlna, ze které nikdo nezbyl (zvířata si pamatují svou vlnu).
- Hříčky: jablko jen z jabloně, ze smrku šiška, z břízy po 12 ťuknutích opička (jednou za mapu), červík jen pod jedním kamenem a pak se stěhuje, zvuk ťukání do kamene a rudy, ryba má skok a žbluňknutí.
- Soutěska: napajedlo je brčál, krokodýl menší, volná pole vedle vrcholu velké hory, pryč tmavá plocha pod tunelem.
- Navrženo (čeká na schválení): encyklopedie po řadách, kůly pod kůlem; dražší hvězdy kyje.

## Verze 138 (29. 12. 2026)
- Encyklopedie podle návrhu A: výběr řady nahoře, pasti seřazené kůl, kůly, bahno.

## Verze 139 (29. 12. 2026)
- Stříbrné šipky: všem ×1,15, kyji navíc ×2,6 (celkem asi 3×). Schváleno („šipky zdraž úměrně“).
- Poznámka od uživatele: slabost jednotky posuzovat v míchaných sestavách, ne samotnou.

## Verze 140 (29. 12. 2026)
- Encyklopedie: vlastní posouvání prstem (scripts/encyklopedie.gd), Kůly schované pod kůlem.
- Simulátor: taktika v:kyj:kamen (kam se řada vyvine, než začne s hvězdami) – zkoušet všechny kombinace.
- Návrhy náhledu vylepšení (tabulka / porovnání) poslány, čekají na výběr.

## Verze 141 (29. 12. 2026)
- Tunel: vjezdy do ztracena, zvířata se plynule ztrácejí (shader). Efekt rozpadu po krumpáči. Krokodýl o 30 % menší. Se zvolenou stavbou žádné hříčky.
- Čeká na výběr: brčál (5 návrhů), encyklopedie s klikacím vylepšením (4 návrhy; líbí se porovnání A).
- Balanc: nemusí sedět na čísla; navrženo zlevnit vývoj o 30 % a nechat vyzkoušet, čeká na souhlas.

## Verze 142 (29. 12. 2026)
- Schváleno: brčál návrh 1, encyklopedie návrh 1, vývoj levnější o 30 % (evolve_cost v datech ×0,7; ceny hvězd se počítají z původní ceny, unit.gd star_base).

## Verze 143 (29. 12. 2026)
- Dosah střelců: kámen 3, prak 3.5, vrhač 4, luk 4.5, kuše 5, mušketa 6; samostřílová řada 4 / 4.6 / 5.2.
- Mapy (goal, hp, growth, late): údolí 20 1.0 .074 .035; soutěska 22 .97 .076 .038; brod 25 .61 .046 .023; pravěk 28 .73 .047 .023; les 30 .63 .055 .025.
- Výhry botů (průměr 7 rozumných taktik) klesají: cca 70 / 42 / 30 / 27 / 22 %.
- Globálních +8 % životů nepřidáno: po zkrácení dosahu vychází Údolí akorát.

## Verze 144 (29. 12. 2026)
- Záznam her (scripts/zaznam.gd, user://hry.json, posledních 50), tlačítko s hodinami v hlášení chyby. Testovací režim se nezapisuje.
- Přehrání záznamu v simulátoru zatím není; udělá se, až přijdou první hry.

## Verze 145 (29. 12. 2026)
- Záznam her: stačí cokoli udělat (i bez spuštěné vlny), restartovaná hra zůstane jako nedohraná.

## Verze 146 (30. 12. 2026)
- Proužek s čísly vždy nad lištou (660 px, vpravo).
- Ceny v boji končí 0/5 (Unit.nice_price), ceny vývoje v datech zaokrouhleny.

## Verze 147 (30. 12. 2026)
- Směr zvířat: stopy tlap (smery.gd) místo šipek.
- Čeká na výběr: velikost trebuchetu a raket, jméno raket, velikost hodností, kresba praskliny na kameni.

## Verze 148 (30. 12. 2026)
- Trebuchet 115, rakety 92 px. Hodnosti o 20 % menší, vyhlazené.
- Po dohrání (vlna > cíl): 5 nejsilnějších zvířat mapy v počtu jako v cílové vlně, rostou jen životy, boss každou 3. vlnu bez nápisu a horního pruhu.
- Prasklina ležícího balvanu jen uvnitř kamene.
- Čeká: jméno raket, kresba kamene (A/B/C).

## Verze 149 (30. 12. 2026)
- Menší velké stroje (balista, kanón, katapulty, oxybelés, samostříl). Rakety = Vosí hnízdo.
- Návrhy: dosah při přesunu, hezčí kámen (čeká na výběr).

## Verze 150 (30. 12. 2026)
- Přesun: duch s dosahem, potvrzení druhým ťuknutím.
- Balvany na bojišti: 6 podob (nastroje/art_kameny.py). Balvan trebuchetu = B bez oblázků, zužující se prasklina.
- Otázka: limit 2 vln navíc jen u bosse?

## Verze 151 (30. 12. 2026)
- Po dohrání mapy (poražený boss) není limit na posílání vln. Hráči se to neoznamuje. Během mapy zůstávají nejvýš 2 vlny navíc.

## Verze 152 (30. 12. 2026)
- Oprava: limit vln mizí hned po poražení bosse poslední vlny (ne až po vyčištění pole). Uloženo jako "beaten".

## Verze 153 (30. 12. 2026)
- Oprava 148: vlny po dohrání měly jen 13 zvířat, teď tolik co poslední vlna mapy.
- Vývoj řady schovaný.
- Záznamy her do souboru vezar-hry-*.txt ve Stažených (záloha schránka). Neověřeno na telefonu.

## Verze 154 (30. 12. 2026)
- Stopy (varianta A): stojí, naskakují po 0,07 s, svítí 0,8 s, dva průchody.
- Export her jako zip s hry.txt. Zpracovat skriptem, nečíst celé. Neověřeno, jestli appka zip přiloží.

## Verze 155 (30. 12. 2026)
- Duch přesunu: namodralý, bliká, čárkovaná cesta a rámeček.
- Oprava: stopy po nové hře běžely za výběrem mapy.
- Návrhy efektu přesunu (kouř, blesk, oheň) čekají na výběr.

## Verze 156 (30. 12. 2026)
- Efekt přesunu E1 (efekt_presun.gd, art/ohen_presun.png z nastroje/art_ohen.py). Jednotka 0,7 s nestřílí.

## Verze 157 (30. 12. 2026)
- +maso pod počítadlem se v boji nesčítá, je stejné jako u padlého zvířete.

## Verze 158 (30. 12. 2026)
- Rychlost: posuvná pilulka (posuvna_pilulka.gd), nová rychlost 1,5×.

## Verze 159 (30. 12. 2026)
- Záznam her: u každé vlny !NN = nejdál doběhlé zvíře v % cesty.

## Verze 160 (30. 12. 2026)
- Vývoz her: vždy schránka + zip do Stažených přes MediaStore (na telefonu se soubor neobjevil).

## Verze 161 (30. 12. 2026)
- Jeskyně přesunuta z Brodu do Pravěku, cesta v Pravěku delší (32->44 polí trasy).
- Vyvážení: Brod growth 0.125/0.064 (bez zkratky byl moc lehký), Pravěk hp 0.55.

## Verze 162 (30. 12. 2026)
- Brod: řeka jako plynulý pás (mapy.gd "river"), mělký brod, rákos, lekníny, drobnosti na zemi.
- Interakce: žába skočí do vody, ryba vyskočí z řeky, 10 ťuknutí na dutý strom = svítící oči.
- Nové náhledy Brodu a Pravěku.

## Verze 163 (30. 12. 2026)
- Dostřel: kámen 2,2, prak 2,4, atlatl 3,0, luk 3,6, kuše 4,3, mušketa 5,2.
- Tlapky na Brodu ukazují obě větve.
- Simulátor: Údolí i Soutěska výrazně těžší, hlídat po vyzkoušení.

## Verze 164 (30. 12. 2026)
- Brod: nová zvířata vydra (ve vodě +25 %), tapír (bahno ho nezpomalí), pakůň (ve stádě rychlejší), vodní buvol, obří rak a varan (schopnosti později), obří ropucha (skok o 4 pole), čáp, plameňák, obří orel (1–2 za hru), boss aligátor (zatím bez schopnosti).
- Hroch a krokodýl se v brodu potopí: střely je netrefí, boj zblízka a pasti ano.
- Soutěska: z létajících jen papoušek a marabu.
- Brod hp 0.61 -> 0.46, aby byl s novými zvířaty zhruba stejně těžký jako dřív (simulace: 3 % výher vs. 4 %).
- Simulátor umí nové schopnosti i vzácné hosty.

## Verze 165 (30. 12. 2026)
- Brod: nově nakreslená vydra a varan (chůze, ležící tělo, lebka).

## Verze 166 (30. 12. 2026)
- Aligátor: vzhled „Černý stařec“ (chůze, čelisti, ležící tělo, lebka), krvavá záře místo fialové.
- Brod: tůňka u vstupu v levém dolním rohu (tam se stejně nedalo stavět).
- Příchod bosse (scripts/prichod.gd): hroch se štítem, stín a oči v tůňce, výpad, smrtící otočka, lebka a řev.
  Během scény na aligátora nikdo nedosáhne; pak vyrazí 2 pole od kraje, prostředkem cesty.
- Simulátor začíná bosse taky o 2 pole dál (Brod vyšel na 3 % výher jako ve 164).

## Verze 167 (30. 12. 2026)
- Hudba v boji (scripts/hudba.gd, hudba/*.ogg podle id mapy): Údolí 1, Soutěska 1, Brod „Těžká stopa“, Pravěk „Kmenové bubny“, Temný les „Mlha“. Výběr se ještě může měnit.
- Nastavení: „Zvuk a hudba“ – posuvníky pro zvuky hry a hudbu (výchozí 30 %), procenta jde napsat.
- Hudba pro bosse zatím není (dodělat později), stejně jako tutoriál.

## Verze 168 (30. 12. 2026)
- Historie her: místo zipu obyčejný .txt, otevře se systémové „Uložit jako“ (dál se kopíruje i do schránky).

## Verze 169 (31. 12. 2026)
- Rozpočet vlny (scripts/mapy.gd: force, food, time, beat; počítá WaveManager._budget): každá mapa má křivku síly, masa a délky vlny, životy zvířat se dopočítají podle toho, kdo ve vlně jde. Cena druhu = pole threat v data/enemies. Starý vzorec s růstem životů je pryč.
- Boss má vlastní životy (boss_hp v mapy.gd): Údolí 42 000, Soutěska 165 000, Brod 155 000, Temný les (obří had ve 30. vlně) 140 000. Dřív se v simulaci nikdy nedostal přes půlku cesty.
- Po dohrání: první vlna 60 % zvířat, pak +10 %, síla +22 % za vlnu (WaveManager.MORE).
- Vosí hnízdo 2× poškození, luk +20 %, kuše +10 %.
- Brod: před aligátorem jde starý hroch s pruhem životů na oko a volavkou (scripts/prichod.gd).
- Historie her píše i poslední vyčištěnou vlnu. Rekord mapy se z vyčištěných vln počítal už dřív.
- Simulátor má hráče, kteří přemýšlejí (nastroje/sim/README.md); skutečné hry z historie sedí tah po tahu.
- Otevřené: Pravěk pořád nemá finálního bosse; krunýř (střely ubírají míň) až později.

## Verze 170 (31. 12.)
- Brod: pruh starého hrocha ubývá až od prvního zásahu. Aligátor skočí z tůňky, jednotky v dráze (do 90 bodů) omráčí na 4 s, hrocha chňapne, mlátí s ním a roztrhne ho vejpůl; obě půlky (kresby stary_hroch_predek / zadek) leží do konce vlny.
- Zkouška bosse (testovací režim) staví vyvinuté jednotky místo kyjů a praků.
- Prodaná jednotka nebo past už v posledním snímku nic neudělá.
- Simulátor a hra sedí snímek po snímku (nastroje/sim: dvojce.sh, sim.sh over). Přidáno chybějící rozzuření nosorožce, proto boss Soutěsky 165 000 → 98 000 životů (čísla u verze 169 pro Soutěsku nebyla správná).
- Otevřené: na telefonu je délka snímku proměnlivá, takže stejná hra může dopadnout o pár procent jinak; pevný krok boje jen po domluvě.

## Verze 171 (31. 12.)
- Pořadí obtížnosti podle zadání (výhry simulovaných hráčů): Údolí 75, Soutěska 64, Brod 52, Pravěk 40, Les 32 %.
- Životy bosse: Údolí 33 000, Soutěska 74 000, Brod 166 000. Pravěk: síla posledních dvou bodů křivky ×1,3.
- Na obtížnost se počítá 30 hráčů; 12 slabých (vyhrávali méně než 3 hry z 10) vyřazeno z jako_ty.txt.
- Rozbor taktik (ZAKAZ=...): rozhodují pasti a vývoj řady kamene až k mušketýrovi; samotný boj zblízka 0 %; samotní střelci stejně dobří jako kombinace; hvězdy nic nepřidávají. Otevřené, čeká na rozhodnutí.

## Verze 172 (31. 12.)
- U uživatele naběhla po aktualizaci nainstalovaná verze 52: stažená verze byla po dvou nepotvrzených startech zahozena (boot.gd). Potvrzení běhu zkráceno ze 3 s na 1 s.

## Verze 173 (1. 1.)
- Skutečná příčina pádu po aktualizaci: od verze 169 se při startu načítala uložená hra dřív, než vlny znaly mapu. Uložení bez pole "strength" (verze 168 a starší) pak sahalo do prázdného plánu vln; na telefonu to shodilo hru. Oprava: _use_map() v _load před waves.from_save.
- Verze 52 po pádu přepsala nastavení bez dohraných map a rekordů: obnovují se z historie her.
- Potvrzení běhu aktualizace vráceno na 3 s (zkrácení ve verzi 172 pád neřešilo).
- Test test/stare_ulozeni.gd: všechny mapy a vlny, uložení ve starém tvaru, nesmí být žádná chyba skriptu.

## Verze 174 (31. 12.)
- Ikonky v nabídce se ořezávaly na rámeček kresby (Presah.get_image), přesah se ztrácel. Teď se berou celé z listu (Art.whole_image).
- Zvířata v boji uříznutá nebyla, to udělal jen obrázek pro ukázku (stejná příčina).
- Nový test test/orez_ikon.gd.

## Verze 175 (1. 1.)
- Údolí: hudba „Pastýř“. Menu: ptáci (8 druhů po 3), od 3,5 s řeka, od 9 s smyčce (scripts/menu_zvuk.gd, nastroje/hudba_menu.py).
- Ukazatele životů nepřátel o 15 % menší (i velký pruh bosse).
- Výchozí hudba 15 %, starých 30 % se jednou ztiší.
- Oštěp (odhození) zatím beze změny, čeká na rozhodnutí.

## Verze 176 (1. 1.)
- Menu: vždy jen jeden pták, pauza se počítá po dozpívání (1,5–2,5 s před hudbou, 7–12 s potom), tišeji.

## Verze 177 (1. 1.)
- Menu: ptáci jen prvních 11 s (od 6. s slábnou), řeka nabíhá 4–9 s, hudba 8–14 s, pak už bez ptáků.

## Verze 178 (1. 1.)
- Místo panelu nad lištou jsou čísla ve spodní liště, vidět po celou dobu výběru (varianta 1: „456 +137“). Bez teček a hvězd, ty ukazují hodnosti.
- Podržení vývoje nebo „naplno“ ukáže jeho čísla.
- Test test/lista.gd.

## Verze 179 (1. 1.)
- Brod: povodeň se zapínala i ve vlně 0 (0 % 4 == 0), proto kruhy v řece. Po načtení uložené hry se stav povodně nastaví podle vlny. Test test/povoden.gd.

## Verze 180 (1. 1.)
- Čísla jednotky ve spodní liště jen při podržení (178 je ukazovala pořád, to nechtěl).
- Přesun: 95 % obláček (návrh A), 5 % oheň a blesk. Doba bez střelby 0,7 s beze změny.
- Překážky se vedle jednotky stáhnou do políčka. Ryba se vejde do vody. Řeka se překresluje každý snímek.

## Verze 181 (1. 1.)
- Voda na Brodu je shader (návrh 2 „tekoucí proud“), vzor z textury 256×256, posuny se točí dokola. Povodeň: brod plynule potemní a zpění. Drobnosti a most se kreslí nad vodou.

## Verze 182 (1. 1.)
- Brod: plameňák 2 + 0,24/vlnu, čáp 1 + 0,2, pakůň 0,75/vlnu, buvol 0,6/vlnu (orel beze změny). Sim (hráč jako on, 80 her): 78 % -> 83 %.
- Tlapky: kde se cesty potkají, zůstane jedna řada (smery.gd).

## Verze 183 (1. 1.)
- Stíny jednotek a nepřátel sjednocené (vojak.gd, animal.gd): posun (7,11), ovál pro lidi a malá zvířata, silueta pro radius >= 22.

## Verze 184 (1. 1.)
- Dýka = dvě dýky (návrh B), meč = široký obouruční (návrh D), art.py.
- EnemyData.fixed_meat: obří orel dá vždy 90 masa, nepočítá se do rozpočtu vlny (i sim.cpp). sim.sh over po této změně neběžel.

## Verze 185 (2. 1.)
- Vrácen fixed_meat u obřího orla (na jeho přání). Maso se zas počítá z rozpočtu vlny.
