extends RefCounted
## Poznámky k verzím. Při každém vydání přidat nahoru řádek [číslo, "text"].

const LIST := [
	[64, "Nová pila: otevřená dílna s rámovou pilou."],
	[63, "Tlačítka a hlášení mají hlubší a jemnější zvuk.\nNové ikony: poslat na farmu, sbírat suroviny, stavby pro lidi a pro suroviny.\nPazourek je pryč, jedno kladivo staví i kácí.\nPři stavění jsou vidět čtverečky: červené brání, a napíše se proč."],
	[62, "Nový terén: ostrůvky trávy, louky, vysoká tráva, staré kmeny, břehy s rákosem.\nKeře, kameny, skály, ruda, hory a kaktusy mají tři podoby.\nJedovatý keř má trny."],
	[61, "Nové stromy: od každého druhu tři podoby, které se náhodně střídají."],
	[60, "Tlačítko Menu z horní lišty zmizelo. Do menu se jde přes ozubené kolečko."],
	[59, "Hromadné „sbírat“ pošle všechny označené.\nNesené věci se hýbou s tělem. Koruny, sekery a parohy už nejsou uříznuté.\nMapu do obrany vybíráš při vstupu do boje. Pravěk se ukáže po dosažení 20. vlny.\nZa odstraněné překážky už osada nic nedostává."],
	[58, "Nové mapy do obrany (tlačítko s mapou nahoře): Brod, Soutěska a Pravěk.\nStromy, kameny a ruda brání ve stavění. Krumpáčem je za jídlo odstraníš: dřevo 10 s, kámen 15 s, ruda 25 s.\nBrod má povodně a jeskyni, Soutěska tunel, Pravěk dinosaury, dehet a gejzír."],
	[57, "Všech 20 zvířat v osadě má nový vzhled a lepší chůzi."],
	[56, "V osadě je Knihovna (po Domečku) se třemi výzkumy do obrany.\nV nové zemi hledej dehet, jedovaté borůvky a pískovec.\nÚtok zvířete je vidět: krev a potom lebka.\nLepší sbírání z keřů, lidé stojí blíž. Menší „i“ vpravo, výběr lidí vlevo. Bizonovi opraveno oko."],
	[55, "Pryč jsou kroužky kolem zvířat. Muž útočí hned, šelmy jsou útočnější. Nový bizon.\nTlačítko vpravo dole: obkruž prstem víc lidí.\nČlověk zůstane po povelu označený, odznačíš ho křížkem.\nStará mlha mizí pomalu."],
	[54, "Tlačítka v osadě jsou stejně velké, bez textu a nic se neořezává. „i“ je vlevo.\nNeprozkoumaná mapa je černá, bílá mlha jen na konci. Projdeš jí a vznikne další kus.\nOsada unese 10 lidí, s Radnicí 15."],
	[53, "U člověka jsou dvě volby: Vyrobit a Poslat. Nový pazourek a kladivo.\nBílá mlha; u kraje mapy se otevře další kus krajiny (plně v nové hře).\nKrávy na farmě, dojení, kůže. Luk se vyrábí z kůže.\nRadnice po Domečku. Jídlo je v Surovinách, menší tlačítka, bez zelených kroužků.\nOpravená úzká postava a dva košíky, lepší zvuk sekání, střecha se klade po řadách."],
	[52, "Síť zasahuje celou plochu, ne jen jednoho.\nTábor je na náhodném místě, v náhledu ho značí stan.\nBudovy se odemykají postupně."],
	[51, "Stavitelé po pár pohybech popojdou, nosí si polena a střídají práce.\nMenší lopata v hromadě, nový zvuk hotové výroby.\nPrvní vlnu spouštíš sám tlačítkem."],
	[50, "Budovy jsou rozdělené do kategorií, šipka vrací zpět.\nZ prasečí kůže lze vyrobit lepší prak a luk s delším dostřelem.\nVýroba v pokleku, hotová věc vyskočí; nové zvuky. Vývoj jednotky má animaci.\nNový nepřítel T-rex. Novinky (i) a chyba (!) jsou v nastavení, keře se neobkružují."],
	[49, "Podržením prstu obkroužíš víc lidí najednou. Člověk unese 2 jídla, 2 kameny a 2 větve. Důl bez výztuh se může zavalit. Od 21. vlny útočí dinosauři. Stan nejde bourat, pasti jsou v obraně vpravo."],
	[48, "Ptáci: holub, orel, sup, kondor a dvě obří vrány. Zasáhnou je jen střelci.\nNové povely: průzkum (lupa) a sběr ze země (ranec).\nSebrané kameny a větve se nosí do stanu.\nHezčí pazourek, kladivo a sekyrka.\nPoznámky k verzím a hlášení chyby."],
	[47, "Důl z kamenolomu, farmy těsně u sebe a přelézání plotu.\nPrasata jen pro muže, občas dají kůži.\nEncyklopedie v menu. Osada může zaniknout."],
	[46, "Řezbář, kamenolom, první nástroje, stavění v 6 krocích."],
	[45, "Krajiny s náhledem, obtížnosti, mlha, stan, zvířata a lov."],
	[44, "Dva zvuky kladiva, silnější vyvinuté jednotky."],
	[43, "Evoluce od 1. úrovně, fronta verbování, cíle rozkazů."],
	[42, "Bourání, přesun jednotek, pole a hájovna."],
	[41, "Hra se jmenuje Věžař, zvuky, přiblížení."],
]
