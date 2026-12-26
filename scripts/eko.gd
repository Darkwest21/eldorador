extends Node2D
## Osada: velká mapa. Běží pořád, i když je hráč na bojišti. Kreslí ji osada_kresba.gd.

signal changed(wood: int)
signal branches_changed(count: int)
## Přibyla surovina: "food", "wood" nebo "branch".
signal gained(kind: String, amount: int)
## Rozmisťuje se stavba (a vejde se tam, kde stojí náhled).
signal placing_changed(active: bool, fits: bool)
## Koho má hráč označeného: "", "man" nebo "woman".
signal person_changed(kind: String)
signal lasso_mode_changed(on: bool)
## Kolik lidí s lukem má jít na zvíře (ptá se jen poprvé).
signal party_asked(count: int)
## Něco se v knihovně změnilo (nález, výzkum, zbývající čas).
signal library_changed(found: Dictionary, done: Dictionary, current: Dictionary)
signal hint(text: String)
## Jídlo z farmy, jde do zásoby pro boj.
## Jídlo osady. Do boje nejde a boj ho nevidí.
signal larder_changed(count: int)
## Hráč ťuknul na budovu, kde se dá verbovat ("" = nikam).
signal building_picked(kind: String)
## Kdo čeká ve frontě vybrané budovy ("worker" / "gatherer").
signal queue_changed(arts: Array)
signal inside_changed(count: int)
signal people_changed(total: int, idle: int, most: int)
## Kolik je hotovo u verbování, které skončí nejdřív (0 až 1, -1 = nikdo se neverbuje).
signal recruiting(part: float)
## Za krajem se otevřel nový kus země.
signal region_found
## Někdo zahynul: kde (pro vykřičník, na který se dá klepnout).
signal died_at(at: Vector2)
## Podržený prst na budově nebo surovině: [název, popis, cena] a místo na mapě.
signal held(what: Array, at: Vector2, tall: float)
signal stone_changed(count: int)
signal hides_changed(count: int)
## Které budovy jdou stavět; fresh = právě odemčené.
signal unlocked_changed(kinds: Array, fresh: Array)
## Sklad a fronta řezbáře.
signal carver_changed(stock: Dictionary, queue: Array)
## Jak daleko je výrobek, na kterém se právě dělá (0 až 1).
signal carving_progress(part: float)

const Zvuk := preload("res://scripts/zvuk.gd")
const Priblizeni := preload("res://scripts/priblizeni.gd")
const Castice := preload("res://scripts/castice.gd")
const Cesty := preload("res://scripts/cesty.gd")
const Krajiny := preload("res://scripts/krajiny.gd")
const Vylepseni := preload("res://scripts/vylepseni.gd")
const Zvirata := preload("res://scripts/zvirata.gd")

const NONE := Vector2i(-1000000, -1000000)
const TILE := 64
## Nová mapa; hry ze starších verzí mají menší (40×24).
const NEW_SIZE := Vector2i(80, 48)
const VIEW := Vector2(1280, 720)
## Horní lišta a místo na tlačítka dole: o tolik jde mapu posunout za okraj.
const BAR := 72.0
const BOTTOM := 130.0
## Největší oddálení ukáže celou šířku osady, největší přiblížení detaily.
const ZOOM_MIN := 0.3
const ZOOM_MAX := 1.8
## Chůze klidným krokem, s kmenem na ramenou pomaleji.
const WALK_SPEED := 1.3 * TILE
const CARRY_SPEED := 0.62 * TILE
const CHOP_TIME := 14.0
const LIFT_TIME := 1.2
const UNLOAD_TIME := 2.0
## Kde stojí nosič u pily a kam kmen položí (od středu budovy).
const DROP_STAND := Vector2(92, 18)
const DROP_PILE := Vector2(68, 6)
## Kudy kolem stromu: kde stojí dřevorubec při kácení, při prvním řezu a o kolik popojde k dalšímu.
const CHOP_STAND := Vector2(50, 14)
const SAW_STAND := Vector2(14, 28)
const SAW_STEP := 24.0
## Jak daleko od pařezu sahá padlý strom.
const TREE_REACH := 156.0
const FALL_TIME := 0.9
const SAW_TIME := 10.0
## Ze stromu jsou čtyři kmeny, každý po dvou dřevech.
const LOGS := 4
const LOG_WOOD := 2
const PLANT_TIME := 8.0
const TEND_TIME := 8.0
## Za jak dlouho vyroste stromek; po ošetření roste dvakrát rychleji.
const GROW_TIME := 150.0
## Jak dlouho lesník mezi prací odpočívá.
const SAPLING_MAX := 4
## Kolik sekund trvá stavba jednomu staviteli; víc lidí ji dá rychleji.
const BUILD_TIMES := {"sawmill": 30.0, "farm": 36.0, "house": 60.0, "lodge": 60.0, "townhall": 120.0, "quarry": 60.0, "carver": 60.0, "mine": 90.0, "library": 120.0}
## Ženě trvá stavění o 5 % déle.
const WOMAN_BUILD := 1.05
## Verbování: cena v jídle a za jak dlouho člověk přijde. Radnice je o 70 % rychlejší.
const RECRUIT := {"house": {"cost": 10, "time": 45.0}, "townhall": {"cost": 5, "time": 12.0}}
## Kolik lidí může v jedné budově čekat (i s tím, kdo zrovna přichází).
const QUEUE_MAX := 5
## Kolik lidí osada unese. Radnice (i víc radnic) přidá jen jednou.
const PEOPLE_MAX := 10
const TOWNHALL_PEOPLE := 5
## Jak daleko od vybraného stromu dřevorubec sám hledá další.
const AREA_REACH := 4
## Jak dlouho lesník kouká z okna.
const WINDOW_REST := 10.0
## Kolik lesníků se vejde do jedné hájovny.
const FORESTERS := 2
const FARM_TIME := 9.0
const FARM_FOOD := 1
## Co na poli roste. Vybere se jednou a zůstane.
const CROPS := ["apples", "wheat", "corn", "pigs", "chickens", "cows"]
## Pole se zvířaty, o která se stará jen muž a občas z nich je kůže.
const HERDS := ["pigs", "cows"]
## Farmy bez dobytka (slepice patří sem).
const GRAINS := ["apples", "wheat", "corn", "chickens"]
const CROP_FADE := 1.2
## Kde při které sklizni stojí (od středu pole).
const HARVEST_SPOTS := {
	"apples": [Vector2(-62, -2), Vector2(-62, 24), Vector2(-24, 6), Vector2(24, 6), Vector2(62, -2), Vector2(62, 24)],
	"wheat": [Vector2(-62, 15), Vector2(-24, 2), Vector2(20, 15), Vector2(60, 2)],
	# Vlevo od každé z osmi kukuřic (CORN v osada_kresba.gd), po řadách.
	"corn": [Vector2(-80, -29), Vector2(-41, -29), Vector2(-2, -29), Vector2(38, -29), Vector2(-80, 25), Vector2(-41, 25), Vector2(-2, 25), Vector2(38, 25)],
	"pigs": [Vector2(-6, -16), Vector2(-48, 15), Vector2(30, 12), Vector2(52, -20)],
	"chickens": [Vector2(16, -12), Vector2(-22, 15), Vector2(42, 6), Vector2(10, 15)],
	# Vlevo od vemene každé ze čtyř krav (dížka je před ním).
	"cows": [Vector2(-60, -17), Vector2(20, -17), Vector2(-60, 29), Vector2(20, 29)],
}
const NAMES := {"sawmill": "Pila", "farm": "Farma", "house": "Domeček", "townhall": "Radnice", "lodge": "Hájovna", "tent": "Stan", "quarry": "Kamenolom", "carver": "Řezbář", "mine": "Důl", "library": "Knihovna"}
const COSTS := {"sawmill": 2, "farm": 5, "house": 10, "townhall": 15, "lodge": 10, "tent": 0, "quarry": 8, "carver": 10, "mine": 58, "library": 20}
## Vylepšení kamenolomu na důl. (V COSTS je i cena lomu, z ní se počítá vrácení při bourání.)
const MINE_PRICE := {"wood": 50, "stone": 10}
const MINERS := 3
## Po tolika vytěžených kamenech je potřeba dřevo na výztuhy.
const SHORE_EVERY := 25
const SHORE_WOOD := 5
const DIG_TIME := 8.0
## Skrytá šance, že se důl bez výztuh zavalí (při každé další dávce kamene).
const COLLAPSE := 0.25
## Jak dlouho podržet prst, než jde obkružovat lidi.
const HOLD_TIME := 0.45
## Kolik kusů od jedné suroviny člověk unese a jak daleko si pro další ještě zajde (polí).
const CARRY := 2
const NEAR := 7
## Kolikátý úklid u prasat dá kůži.
const HIDE_EVERY := 3
## Jak dlouho trvá přelézt plot (muž přeskočí, žena opatrně přeleze).
const CLIMB_MAN := 0.75
const CLIMB_WOMAN := 1.3
## Kam se nosí dřevo.
const DROP_OFF := ["sawmill", "house"]
## Kam se nosí plody.
const PANTRY := ["tent", "house"]
const CHANGE_TIME := 0.7
## Stavitel udělá pár pohybů, popojde a dělá něco dalšího. Pro každý ze 6 kroků vlastní sled.
const JOBS := {
	"house": [["dig", "bind", "dig"], ["fetch", "stones", "fetch", "stones", "hammer"], ["fetch", "saw", "hammer"],
		["fetch", "hammer", "saw"], ["fetch", "hammer", "bind"], ["fetch", "bind", "hammer"]],
	"farm": [["dig", "bind", "fetch"], ["fetch", "hammer", "bind"], ["fetch", "hammer"],
		["dig", "stones", "dig"], ["sow", "dig", "sow"], ["sow", "bind", "sow"]],
}
const WRECK_JOBS := ["hammer", "dig", "fetch"]
## Jak dlouho u každé práce vydrží, než popojde.
const JOB_TIME := {"dig": 3.75, "saw": 3.2, "hammer": 2.85, "stones": 2.6, "bind": 3.2, "sow": 3.4}
const FETCH_TIME := 1.6
const DROP_TIME := 1.1
## Kde u staveniště leží polena (od středu stavby).
const PILE := Vector2(-108, 38)
const WALKING := ["to_bucket", "to_window", "walk", "to_tree", "to_saw", "to_site", "carry", "to_farm", "to_plant", "to_tend", "to_lodge",
	"to_bush", "bring", "to_hide", "charge", "fleeing", "to_tool", "to_item", "to_branch", "to_rock", "haul", "to_home", "to_mine", "haul_ore", "haul_item"]
const HUNTING := ["charge", "fight"]
## Lučištník zůstane stát dál a střílí; jeden výstřel trvá SHOT_TIME.
const BOW_RANGE := 2.6
const SHOT_TIME := 1.2
## Kdo je zraněný, neposlouchá.
const HURT := ["fleeing", "hurt"]
## Schovaní v domečku: lezou dovnitř, jsou uvnitř, lezou ven.
const HIDDEN := ["entering", "hidden", "leaving"]
const HIDE_ROOM := 3
const HIDE_TIME := 0.9
## Oknem to trvá déle: otevřít, přelézt, zavřít.
const WINDOW_TIME := 2.0
const MILL_TIME := 3.5
const WINDOW := Vector2(-43, -6)
## Jak daleko od sebe člověk vidí a kolik kolem sebe budova.
const SIGHT := 5
const BUILD_ROAM := 20
## Spirála průzkumu (v polích): kde začíná, o kolik se za jedno kolo rozšíří a jak dlouhý je úsek.
const SPIRAL_START := 7.0
const SPIRAL_GAP := 8.0
const SPIRAL_STEP := 5.0
const SIGHT_BUILDING := 7
## U tábora (od ohně) se dravci neodváží.
const SAFE := 3.5 * TILE
## Jak blízko se musí dojít k bránícímu se zvířeti, aby zaútočilo.
const DEFEND_REACH := 2.5 * TILE
const BUSH_FOOD := 2
const BUSH_PICKS := 2
const BUSH_TIME := 6.0
const BUSH_REGROW := 180.0
const WITH_LOG := ["lift", "carry", "unload"]
## Práce, které dělají jen muži, a práce jen pro ženy.
const MEN_ONLY := ["to_tree", "chop", "to_saw", "sawing", "lift", "carry", "unload", "charge", "fight", "to_rock", "mining", "haul", "to_mine", "digging", "haul_ore"]
const WOMEN_ONLY := ["to_bush", "gather", "bring"]
## Řemesla v domě: muž poslaný dovnitř v něm zůstane.
const ROLES := {"lodge": "forester", "carver": "carver", "quarry": "mason", "mine": "mason"}
const TITLES := {"forester": "Lesník", "carver": "Řezbář", "mason": "Kameník", "miner": "Horník"}
const STAY := ["forester", "carver", "mason", "miner"]
## První nástroje si člověk udělá sám z kamene a větve. Jsou o 70 % horší než od řezbáře.
const CRAFT := {"mallet": {"tool": "hammer", "name": "Jednoduché kladivo"}}
const CRAFT_TIME := 5.0
const PRIMITIVE := 0.3
## Řezbář: ceny v polovinách (2 = jeden kus suroviny). Zbylou půlku si nechá na ponku.
## Cena je v polovinách kusu suroviny, "makes" = kolik kusů vznikne.
const CARVE := {"axe": {"name": "Sekyra", "cost": {"wood": 2, "stone": 2}, "makes": 2, "info": "rychlé kácení"},
	"hoe": {"name": "Motyka", "cost": {"wood": 2, "stone": 2}, "makes": 2, "info": "+1 jídlo z farmy"},
	"hammer": {"name": "Kladivo", "cost": {"wood": 2}, "info": "rychlé stavění"},
	"bow": {"name": "Luk", "cost": {"hide": 4, "branch": 2}, "info": "lovec z dálky"}}
const CARVE_TIME := 20.0
## Jak dlouho svítí právě vyrobená věc.
const MADE_TIME := 1.8
const CARVE_MAX := 5
const ROCKS := ["rock", "redrock", "ore"]
## Kolik kamene je v jedné skále a jak dlouho trvá jeden vytěžit a opracovat.
const ROCK_STONE := 6
const MINE_TIME := 8.0
const DRESS_TIME := 5.0
## Volné kameny a větve na zemi, nepřekážejí.
const LOOSE := ["pebbles", "stick"]
const PICK_TIME := 1.5
const BREAK_TIME := 3.0
## Jak dlouho se slaví dostavěná budova.
const PARTY := 4.0
## Jak silný je lovec s čím.
const POWER := {"axe": 1.2, "bow": 2.0}


class Person:
	var art: String
	var title: String
	var pos := Vector2.ZERO
	var state: String = "idle"
	var target := Vector2.ZERO
	## Přes které body k cíli jde, pro který cíl a při kolikáté překážce se cesta hledala.
	var way := PackedVector2Array()
	var way_to := Vector2.INF
	var way_age: int = -1
	var tree := NONE
	## Kolem kterého místa kácí (poslal ho tam hráč).
	var area := NONE
	## Základy, na kterých staví.
	var site := NONE
	var farm := NONE
	## Budova, ke které nese kmen.
	var drop := NONE
	## Hájovna, ke které patří lesník.
	var home := NONE
	var timer: float = 0.0
	## Kam kouká (1 doprava, -1 doleva); facing se k tomu plynule otočí.
	var look: float = 1.0
	var facing: float = 1.0
	## Co má na sobě, z čeho se převléká a kolik sekund ještě.
	var outfit: String = ""
	var old_outfit: String = ""
	var change: float = 0.0
	## Aby se všichni nehýbali stejně.
	var phase: float = randf() * 10.0
	var beat: float = 0.0
	## Koho loví.
	var prey: Zvirata.Beast
	## Kolik jídla nese.
	var basket: int = 0
	## Jak moc má vytažený košík (0 = schovaný za zády).
	var bag := 0.0
	## Právě vylézá ze stanu (1 -> 0).
	var born: float = 0.0
	## Nástroje: "axe" -> 1 (vlastní, horší) nebo 2 (od řezbáře).
	var tools: Dictionary = {}
	## Kdy naposledy které nářadí použil (rozhoduje, které odloží).
	var used: Dictionary = {}
	## Co si jde vzít nebo vyrábí a co pak udělá.
	var want: String = ""
	var after: Callable
	## Kolik surového kamene nese.
	var ore: int = 0
	## Co nese do stanu: {"stone": kusů, "branch": kusů}.
	var load: Dictionary = {}
	## Stálý úkol: "", "explore" (průzkum) nebo "collect" (sbírá ze země).
	var mode: String = ""
	var search_in: float = 0.0
	## Stavitel: co zrovna dělá, jak dlouho ještě a kolikátá práce to je.
	var job: String = ""
	var job_left: float = 0.0
	var job_at: int = 0
	## Přelézá plot: kolik zbývá a jak dlouho to celé trvá.
	var climb: float = 0.0
	var climb_time: float = 1.0
	var on_fence: bool = false
	## Kam až došel průzkum po spirále (úhel).
	var sweep: float = 0.0
	## Lesník právě koukal z okna, teď musí ven.
	var rested := false


var SIZE := NEW_SIZE
## Levý horní roh mapy v polích. Nová hra má kolem sebe místo, kam se může rozrůst.
var ORIGIN := Vector2i.ZERO
## O kolik se mapa najednou rozroste, kolik místa je kolem nové a jak blízko kraji musí člověk dojít.
## Jak daleko od nejbližšího člověka zvěř ještě žije (body).
const AWAKE := 1600.0
## Za krajem přibude vždy celý další kus, velký jako mapa na začátku.
const STRIP := NEW_SIZE
const ROOM := Vector2i(32, 24)
const EDGE_NEAR := 2
var biome: String = "les"
var difficulty: String = "stredni"
var camp := Vector2i(40, 24)
## Brody přes řeky (jen kreslené kameny).
var fords: Array = []
var beasts: Array[Zvirata.Beast] = []
## Obrané keře: pole -> {"done": kolikrát, "t": sekundy od posledního}.
var bushes: Dictionary = {}
## Odkrytá pole (1 = už viděné) a co je odkryté nově (pro kresbu mlhy).
var seen := PackedByteArray()
var seen_new: Array[Vector2i] = []
## Zvýší se s novou mapou, podle toho se překreslí zem a mlha.
var land_version: int = 0
var _see_in: float = 0.0
var _told_recruit: float = -1.0
## Farma, která se právě umisťuje: se zvířaty místo obilí.
var farm_herd := false
var wood: int = 2
var stone: int = 0
var hides: int = 0
## Co už někdy stálo (i zbourané), podle toho se odemykají další budovy.
var ever: Dictionary = {}
var _told_unlocked: Array = []
## budova -> která musí nejdřív stát
const UNLOCKS := {"house": "", "sawmill": "", "farm": "sawmill", "lodge": "sawmill", "carver": "house", "quarry": "carver", "townhall": "house", "library": "house"}
## Knihovna stojí kromě dřeva i kámen.
const LIBRARY_STONE := 10
## Výzkumy: co je potřeba najít v mapě, co to stojí a jak dlouho trvá.
const RESEARCH := {
	"fire": {"name": "Ohnivé šípy", "need": "tar", "cost": {"wood": 10, "food": 20}, "time": 60.0},
	"poison": {"name": "Jedovaté ostny", "need": "poison", "cost": {"branch": 6, "food": 20}, "time": 60.0},
	"sharp": {"name": "Ostřejší zbraně", "need": "sandstone", "cost": {"stone": 10, "wood": 10}, "time": 60.0},
}
## Vzácné suroviny: [šance na nový kus mapy, nejpozději na kolikátém].
const RARE := {"sandstone": [0.5, 3], "tar": [0.34, 4], "poison": [0.2, 6]}
const RARE_NAMES := {"sandstone": "Pískovec", "tar": "Dehet", "poison": "Jedovaté borůvky"}
var _pig_rounds: int = 0
## Důl: kolik kamenů se vytěžilo a jestli čeká na dřevo na výztuhy.
var mine_dug: Dictionary = {}
## Právě vyrobené věci k ukázání: [místo, co, stáří].
var made: Array = []
var shore_due: Dictionary = {}
## Půlky surovin, které zbyly řezbáři na ponku.
var offcut := {"wood": 0, "stone": 0, "branch": 0, "food": 0, "hide": 0}
## Hotové nástroje na skládku u řezbáře: nástroj -> počet.
var stock: Dictionary = {}
## Fronta řezbáře: pole dílny -> {"queue": [nástroje], "left": sekundy}.
var carving: Dictionary = {}
## Odložené prosté nářadí u řezbáře: {"cell", "tool", "pos", "wait"}. Neukládá se, po chvíli ho rozebere.
var scrap: Array = []
const TAKE_TIME := 1.0
const SCRAP_WAIT := 4.0
const DISMANTLE_TIME := 2.0
## Surový kámen u kamenolomu: pole -> počet.
var raw: Dictionary = {}
## Načatá skála: pole -> kolik kamene zbývá.
var rocks: Dictionary = {}
## Právě dostavěné: pole -> {"t": sekundy, "show": číslo oslavy}.
var parties: Dictionary = {}
var _loose_in: float = 40.0
var _told_person_state: String = ""
var _told_carver: String = ""
## Větve ze stromů, zatím se jen sbírají.
var branches: int = 0
## Vybraná stavba k umístění, "" = nic, a kde stojí její náhled (x < 0 = nikde).
var placing: String = ""
var ghost := NONE
var buildings: Dictionary = {}
## Rozestavěné stavby: pole -> {"kind": druh, "progress": 0..1}.
var sites: Dictionary = {}
## Co na mapě leží: pole -> "tree", "fallen", "sapling", "rock", "berry", "deer".
var things: Dictionary = {}
## Pole: buňka -> co na něm roste.
var fields: Dictionary = {}
var people: Array[Person] = []
## Komu hráč právě dává příkazy, null = nikdo.
var selected: Person
## Víc označených najednou (obkroužení prstem); "selected" je z nich první.
var group: Array = []
## Čára, kterou hráč právě obkružuje lidi.
var lasso := PackedVector2Array()
## Praporek kácení, který hráč právě táhne: jeho pole a kde je teď pata.
var flag_from := NONE
var flag_at := Vector2.ZERO
var _flag_grab := Vector2.ZERO
var _lassoing := false
## Zapnuto tlačítkem: příští tah prstem obkružuje lidi a mapa se neposouvá.
var lasso_ready := false
## Právě přibyl kus mapy (kresba podle toho nechá starou mlhu pomalu rozplynout).
var just_grew := false
var _press_clock := 0.0
var _press_local := Vector2.ZERO
## Zaplatí jídlem, vrací false, když není dost.
var larder: int = 0
## Kdo je na cestě: pole budovy -> {"art": ..., "left": sekundy}.
var training: Dictionary = {}
var picked := NONE
## Značka cíle posledního rozkazu.
var mark := Vector2.ZERO
var mark_left := 0.0
## Jaká značka: "arrow" (přesun), "ring" (věc), "spear" (zvíře).
var mark_kind := "arrow"
var mark_cell := NONE
var mark_beast: Zvirata.Beast
const MARK_TIME := 1.6
## Budovy určené ke zbourání: pole -> 0..1.
var demolish: Dictionary = {}
## Zvýší se, když se změní, co na mapě leží; podle toho se překreslí.
var version: int = 0
## Právě dostavěné budovy (dosednou) a pily, které zrovna řežou: pole -> sekundy.
var fresh: Dictionary = {}
var milling: Dictionary = {}
## Vyskakující "+N": [pozice, stáří, kolik, surovina].
var popups: Array = []
## Padlí: {"art", "at", "t", "look", "beast"}. Chvíli zápas a krev, pak lebka. Jen pro oko, neukládá se.
var dead: Array = []
var found: Dictionary = {}
var researched: Dictionary = {}
## {"what": výzkum, "left": sekund}, prázdné = knihovna nic nezkoumá.
var research: Dictionary = {}
## Kolik nových kusů mapy už surovina chyběla.
var rare_misses: Dictionary = {}
## Surovina, která v novém kusu čeká, až tam někdo dojde: {"res", "rect": [x, y, š, v]}.
var rare_waiting: Array = []
var _told_library := ""
const DEAD_TIME := 40.0
## Jak dlouho trvá zápas, než oběť padne.
const STRUGGLE := 1.3
## Pařezy po odklizeném stromu: [pole, stáří].
var stumps: Array = []
## Prach, třísky, listí a kouř.
var air: Node2D

var _ways := Cesty.new(bounds())
var _ways_version: int = -1
## Poslední odpověď na "nezavřela by stavba cestu", ať se při tažení náhledu nepočítá pořád.
var _shut_key: Array = []
var _shut: bool = false
## Kolik překážek už přibylo; kdo zrovna jde, podle toho pozná, že má hledat cestu znovu.
var _walls: int = 0
var _clock: float = 0.0
## Pokácené stromy: pole -> {"t": stáří, "dir": kam spadl, "cut": rozřezáno 0..1,
## "logs": zbylé kmeny (-1 = celý kmen), "loose": jen odložený kmen bez pařezu}.
var _fallen: Dictionary = {}
## Stromky od lesníka: pole -> {"grow": 0..1, "tended": bool}.
var _saplings: Dictionary = {}
var _told_placing := [false, false]
var _told_person: String = ""
var _told_queue: Array = []
var _told_people := [-1, -1]
var _idle_shown: Person
var _idle_tap: int = -DOUBLE_TAP
## Kdo dal „stavět“, když ještě žádné základy nebyly: půjde na ty, které hráč teď položí.
var _builders: Array = []
var _told_inside := 0
var _place_tap: int = -DOUBLE_TAP
var _place_at := Vector2.ZERO
const DOUBLE_TAP := 450
var _picture: Node2D
var _press := Vector2.ZERO
var _pressed: bool = false
var _dragged: bool = false
## Prst drží náhled stavby a táhne ho; _grab je posun od prstu ke středu pole.
var _drag_ghost: bool = false
var _grab := Vector2.ZERO
## Rychlost, kterou mapa po puštění prstu ještě dojíždí.
var _glide := Vector2.ZERO


func _ready() -> void:
	# Stejný slovník po celou hru, obrana tak hned vidí nové výzkumy.
	Vylepseni.done = researched
	air = Castice.new()
	# Kresba potřebuje tenhle skript, proto se načítá až tady.
	_picture = load("res://scripts/osada_kresba.gd").new()
	_picture.eko = self
	add_child(_picture)
	add_child(air)
	new_map(Settings.new_biome, Settings.new_seed, Settings.new_difficulty)


## wall = přibylo něco, čím se nedá projít.
func things_changed(wall: bool = false) -> void:
	version += 1
	if wall:
		_walls += 1


func center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE


## Kde na poli věc stojí (drobně rozházené, ať nejsou v mřížce).
func spot(cell: Vector2i) -> Vector2:
	var number := absi(hash(cell))
	return center(cell) + Vector2(number % 17 - 8, (number / 17) % 9 - 4)


func ways() -> Cesty:
	if _ways_version != version:
		_ways_version = version
		_ways.rebuild(things, buildings, sites)
	return _ways


func _inside(cell: Vector2i) -> bool:
	return bounds().has_point(cell)


func bounds() -> Rect2i:
	return Rect2i(ORIGIN, SIZE)


# --- Lidé a oblečení ---

func _add_person(art: String, title: String, at: Vector2) -> Person:
	var person := Person.new()
	person.art = art
	person.title = title
	person.pos = at
	person.target = at
	people.append(person)
	return person


## Nový člověk vyjde ze dveří budovy.
func _come_out(art: String, title: String, cell: Vector2i) -> Person:
	var person := _add_person(art, title, center(cell) + Vector2(4, 8))
	sound(person.pos, "newcomer")
	person.state = "walk"
	person.target = _in_front(person, cell)
	return person


## Volné místo před budovou.
func _in_front(person: Person, cell: Vector2i) -> Vector2:
	var at := center(cell) + Vector2(6, 66 if buildings.get(cell, "") == "farm" else 58)
	var spots: Array = [0, 36, -36, 70, -70, 104, -104].map(func(x: int) -> Vector2: return at + Vector2(x, 0))
	# Ve hrách ze starších verzí může být hned před dveřmi pole: pak si stoupne vedle domu.
	return _free_place(person, spots + [center(cell) + Vector2(100, 4), center(cell) + Vector2(-100, 4)])


## Kdo stojí bez práce tam, kde přibyla stavba, uhne před ni.
func _make_way(cell: Vector2i) -> void:
	var plot := Rect2(-84, -50, 168, 100)
	match buildings.get(cell, ""):
		"farm":
			plot = Rect2(-114, -114, 228, 168)
		"townhall":
			plot = Rect2(-114, -84, 228, 134)
	for person in people:
		if person.state == "idle" and plot.has_point(person.pos - center(cell)):
			person.state = "walk"
			person.target = _in_front(person, cell)


## Kdo to je, se pozná podle art: "gatherer" = žena, jinak muž.
func _is_woman(person: Person) -> bool:
	return person.art == "gatherer"


## Oblečení podle toho, co zrovna dělá.
func _clothes(person: Person) -> String:
	var female := _is_woman(person)
	if person.art == "forester":
		return "forester"
	if person.art == "mason" or person.state in ["to_rock", "mining", "haul", "to_mine", "digging", "haul_ore"]:
		return "miner"
	if person.art == "carver":
		return "woodcarver"
	match person.state:
		"lift", "carry", "unload", "to_tree", "chop", "to_saw", "sawing":
			return "worker"
		"to_site", "building":
			return "builder_woman" if female else "builder"
		"to_farm", "farming":
			return "farmer" if female else "herder"
		"to_bush", "gather", "bring":
			return "gatherer" if female else "man"
		"charge", "fight":
			return "hunter"
	return "woman" if female else "man"


## Při drobné práce (sebrat, dojít si, schovat se) se nepřevléká, zůstane v tom, co má.
const KEEPS := ["idle", "walk", "to_item", "picking", "to_branch", "breaking", "to_tool", "taking", "dismantling",
	"to_home", "to_hide", "entering", "hidden", "leaving", "hurt", "fleeing", "to_window", "window"]


## Šaty podle práce.
func _outfit(person: Person) -> String:
	if person.outfit != "" and person.state in KEEPS and person.art not in ["mason", "carver", "forester"]:
		return person.outfit
	return _clothes(person)


## Než začne něco jiného, pomalu se převlékne. Vrací true, dokud to trvá.
func _changing(person: Person, delta: float) -> bool:
	if person.change > 0.0:
		person.change = maxf(person.change - delta, 0.0)
		return true
	var wanted := _outfit(person)
	if wanted == person.outfit:
		return false
	if person.outfit == "" or person.art == "forester":
		person.outfit = wanted
		return false
	person.old_outfit = person.outfit
	person.outfit = wanted
	person.change = CHANGE_TIME
	return true


## První z míst, kde nic a nikdo nestojí a nikdo tam nejde. Když jsou plná, kousek vedle posledního.
func _free_place(person: Person, spots: Array) -> Vector2:
	for place: Vector2 in spots:
		if _on_map(place) == place and not _crowded(person, place) and not ways().solid(place) and not _in_field(place):
			return place
	return _on_map(spots[-1] + Vector2(randf_range(-24, 24), randf_range(6, 16)))


## Místo posunuté tak, aby na něm bylo člověka celého vidět.
func _on_map(place: Vector2) -> Vector2:
	return place.clamp(Vector2(ORIGIN * TILE) + Vector2(18, 18), Vector2((ORIGIN + SIZE) * TILE) - Vector2(18, 18))


## Je to za plotem nějakého pole? Tam smí jen žena, která na něm sklízí.
func _in_field(place: Vector2) -> bool:
	for cell: Vector2i in buildings:
		if buildings[cell] == "farm" and Rect2(-112, -112, 224, 160).has_point(place - center(cell)):
			return true
	return false


func _crowded(person: Person, place: Vector2) -> bool:
	for other in people:
		if other != person and (other.target if other.state in WALKING else other.pos).distance_squared_to(place) < 400.0:
			return true
	return false


# --- Mapa ---

## Nová osada: mapa podle krajiny, stan na náhodném místě a z něj muž a žena.
func new_map(which: String, seed_: int, level: String) -> void:
	biome = which if Krajiny.BIOMES.has(which) else Krajiny.ORDER[randi() % Krajiny.ORDER.size()]
	difficulty = level if Zvirata.DIFFICULTY.has(level) else "stredni"
	_resize(NEW_SIZE, ROOM)
	var made := Krajiny.generate(biome, seed_ if seed_ != 0 else 1 + randi() % 1000000, SIZE)
	things = {}
	for cell: Vector2i in made["things"]:
		things[cell + ORIGIN] = made["things"][cell]
	fords = made["fords"].map(func(c: Vector2i) -> Vector2i: return c + ORIGIN)
	camp = made["camp"] + ORIGIN
	buildings = {camp: "tent"}
	ever.clear()
	beasts.clear()
	dead.clear()
	found.clear()
	researched.clear()
	research.clear()
	rare_misses.clear()
	rare_waiting.clear()
	for item: Array in made["animals"]:
		_add_beast(item[0], center(item[1] + ORIGIN))
	bushes.clear()
	people.clear()
	stock.clear()
	carving.clear()
	scrap.clear()
	raw.clear()
	rocks.clear()
	parties.clear()
	offcut = {"wood": 0, "stone": 0, "branch": 0, "food": 0, "hide": 0}
	stone = 0
	for i in 7:
		_drop_loose("pebbles", camp, 2, 7)
		_drop_loose("stick", camp, 2, 7)
	for i in SIZE.x * SIZE.y / 130:
		_drop_loose("pebbles" if i % 2 == 0 else "stick", ORIGIN + Vector2i(randi() % SIZE.x, randi() % SIZE.y), 0, 3)
	var door := center(camp) + Vector2(4, 24)
	for who: Array in [["worker", "Muž", -46.0], ["gatherer", "Žena", 46.0]]:
		var person := _add_person(who[0], who[1], door)
		person.state = "walk"
		person.target = center(camp) + Vector2(who[2], 80)
		person.born = 1.0 if who[0] == "worker" else 1.8
	seen.fill(0)
	_see()
	land_version += 1
	things_changed(true)
	_unlock(false)
	_scroll_to(VIEW / 2.0 - center(camp))


## Položí kámen nebo větev na volné pole kolem "around" (near až far polí daleko).
func _drop_loose(kind: String, around: Vector2i, near: int, far: int) -> void:
	for attempt in 30:
		var cell := around + Vector2i(randi_range(-far, far), randi_range(-far, far))
		if maxi(absi(cell.x - around.x), absi(cell.y - around.y)) < near or not _inside(cell) or things.has(cell) or buildings.has(cell) or sites.has(cell):
			continue
		things[cell] = kind
		things_changed()
		return


## Kameny a větve u tábora časem zase přibudou, ať nikdy nechybí na první nástroj.
func _restock(delta: float) -> void:
	_loose_in -= delta
	if _loose_in > 0.0:
		return
	_loose_in = 40.0
	for kind: String in LOOSE:
		var close := 0
		for cell: Vector2i in things:
			if things[cell] == kind and absi(cell.x - camp.x) <= 9 and absi(cell.y - camp.y) <= 9:
				close += 1
		if close < 3:
			_drop_loose(kind, camp, 2, 8)


## Osada zanikla: nikdo nežije, nikdo nepřijde a na nikoho nového nejsou suroviny.
func lost() -> bool:
	if not people.is_empty() or not training.is_empty():
		return false
	for cell: Vector2i in buildings:
		if RECRUIT.has(buildings[cell]) and not demolish.has(cell) and larder >= RECRUIT[buildings[cell]]["cost"]:
			return false
	return true


func _resize(size: Vector2i, origin: Vector2i = Vector2i.ZERO) -> void:
	SIZE = size
	ORIGIN = origin
	_ways = Cesty.new(bounds())
	_ways_version = -1
	_shut_key = []
	seen.resize(SIZE.x * SIZE.y)


func _seen_at(cell: Vector2i) -> int:
	return (cell.y - ORIGIN.y) * SIZE.x + cell.x - ORIGIN.x


func is_seen(cell: Vector2i) -> bool:
	return _inside(cell) and seen[_seen_at(cell)] == 1


func reveal(cell: Vector2i, radius: int) -> void:
	var near := Rect2i(cell - Vector2i(radius, radius), Vector2i(radius, radius) * 2 + Vector2i.ONE).intersection(bounds())
	for y in range(near.position.y, near.end.y):
		for x in range(near.position.x, near.end.x):
			var i := _seen_at(Vector2i(x, y))
			if seen[i] == 0 and Vector2i(x - cell.x, y - cell.y).length_squared() <= radius * radius + 1:
				seen[i] = 1
				seen_new.append(Vector2i(x, y))


# --- Mapa se rozrůstá ---

## Mapa nemá konec.
func _room(_side: Vector2i) -> bool:
	return true


## Může mapa na téhle straně ještě pokračovat? (Tam leží bílá mlha.)
func can_grow(side: Vector2i) -> bool:
	return _room(side)


## Na kterou stranu je odsud kraj blízko a mapa tam může pokračovat.
func _near_edge(cell: Vector2i) -> Vector2i:
	var area := bounds()
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var gap := cell.x - area.position.x if side.x < 0 else area.end.x - 1 - cell.x
		if side.y != 0:
			gap = cell.y - area.position.y if side.y < 0 else area.end.y - 1 - cell.y
		if gap <= EDGE_NEAR and _room(side):
			return side
	return Vector2i.ZERO


## Nejbližší kraj, za kterým je ještě neznámá země (NONE = mapa už je celá).
func _edge_to_open(from: Vector2i) -> Vector2i:
	var area := bounds()
	var best := NONE
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not _room(side):
			continue
		var cell := from
		if side.x != 0:
			cell.x = area.position.x + 1 if side.x < 0 else area.end.x - 2
		else:
			cell.y = area.position.y + 1 if side.y < 0 else area.end.y - 2
		if best == NONE or from.distance_squared_to(cell) < from.distance_squared_to(best):
			best = cell
	return best


## Za krajem se otevře další kus krajiny: nejdřív leží v mlze, odkryje ho až ten, kdo tam dojde.
func _grow(side: Vector2i) -> void:
	var old := bounds()
	var strip := Rect2i(Vector2i(old.position.x - STRIP.x if side.x < 0 else old.end.x, old.position.y), Vector2i(STRIP.x, old.size.y))
	if side.y != 0:
		strip = Rect2i(Vector2i(old.position.x, old.position.y - STRIP.y if side.y < 0 else old.end.y), Vector2i(old.size.x, STRIP.y))
	var grown := old.merge(strip)
	var kept := seen.duplicate()
	_resize(grown.size, grown.position)
	seen.fill(0)
	for y in old.size.y:
		for x in old.size.x:
			seen[_seen_at(old.position + Vector2i(x, y))] = kept[y * old.size.x + x]

	# Nový kus se skládá z čerstvě vygenerovaných map stejné krajiny (bez řek, ať nic nezahradí).
	for py in range(0, strip.size.y, NEW_SIZE.y):
		for px in range(0, strip.size.x, NEW_SIZE.x):
			var shift := strip.position + Vector2i(px, py)
			var piece := Rect2i(shift, NEW_SIZE).intersection(strip)
			var made := Krajiny.generate(biome, 1 + randi() % 1000000, NEW_SIZE, false)
			for cell: Vector2i in made["things"]:
				var at := cell + shift
				if piece.has_point(at) and not _near_built(at):
					things[at] = made["things"][cell]
			for i in piece.size.x * piece.size.y / 130:
				var at := piece.position + Vector2i(randi() % piece.size.x, randi() % piece.size.y)
				if not things.has(at) and not _near_built(at):
					things[at] = "pebbles" if i % 2 == 0 else "stick"
			# V novém kraji žije i zvěř.
			for item: Array in made["animals"]:
				var at: Vector2i = item[1] + shift
				if piece.has_point(at) and not _near_built(at):
					_add_beast(item[0], center(at))
	just_grew = true
	_roll_rare(strip)
	land_version += 1
	things_changed(true)
	region_found.emit()
	Zvuk.play("newcomer")


func _near_built(cell: Vector2i) -> bool:
	for store: Dictionary in [buildings, sites]:
		for other: Vector2i in store:
			if absi(other.x - cell.x) <= 3 and absi(other.y - cell.y) <= 3:
				return true
	return false


func reveal_all() -> void:
	seen.fill(1)
	land_version += 1


func _see() -> void:
	var side := Vector2i.ZERO
	for person in people:
		# Lučištník vidí dvakrát tak daleko.
		reveal(Vector2i((person.pos / TILE).floor()), SIGHT * 2 if person.tools.get("bow", 0) > 0 else SIGHT)
		if side == Vector2i.ZERO:
			side = _near_edge(Vector2i((person.pos / TILE).floor()))
	if side != Vector2i.ZERO:
		_grow(side)
	for cell: Vector2i in buildings:
		reveal(cell, SIGHT_BUILDING)


func _level() -> Dictionary:
	return Zvirata.DIFFICULTY[difficulty]


# --- Verbování ---

func _pick_building(cell: Vector2i) -> void:
	picked = cell
	building_picked.emit("site" if sites.has(cell) else buildings.get(cell, ""))


func _building_at(point: Vector2) -> Vector2i:
	for cell in buildings:
		var tall := 200.0 if buildings[cell] == "townhall" else 130.0
		if Rect2(center(cell) - Vector2(90, tall), Vector2(180, tall + 40)).has_point(point):
			return cell
	return NONE


## Zbourat vybranou budovu (podruhé = zrušit bourání). Jdou na to všichni, kdo nemají práci.
func toggle_demolish() -> void:
	var cell := picked
	if sites.has(cell):
		_toggle_site(cell)
		return
	if not buildings.has(cell) or buildings[cell] == "tent":
		return
	if demolish.has(cell):
		demolish.erase(cell)
		for person in people:
			if person.site == cell:
				_let_go(person)
		hint.emit("Bourání zrušeno")
		return
	_release(cell)
	demolish[cell] = 0.0
	if training.has(cell):
		larder += RECRUIT[buildings[cell]]["cost"] * queue_of(cell).size()
		larder_changed.emit(larder)
		training.erase(cell)
	for person in people:
		if person.farm == cell:
			_let_go(person)
		if person.art in STAY and person.home == cell:
			_let_go(person)
			person.art = "worker"
			person.title = "Muž"
			person.home = NONE
	var idle := people.filter(func(p: Person) -> bool: return p.state == "idle" and not p.art in STAY and p.tools.get("hammer", 0) > 0)
	for person: Person in idle:
		_go_build(person, cell)
	_pick_building(NONE)
	hint.emit("Jde se bourat" if not idle.is_empty() else "Zbourá se, až bude mít někdo volno")


## Zrušit rozestavěnou stavbu. Nezačatá zmizí hned, rozdělanou musí lidé rozebrat.
func _toggle_site(cell: Vector2i) -> void:
	for person in people:
		if person.site == cell:
			_let_go(person)
	if demolish.has(cell):
		demolish.erase(cell)
		hint.emit("Rozebírání zrušeno")
		return
	if sites[cell]["progress"] <= 0.001:
		_drop_site(cell)
		return
	demolish[cell] = 0.0
	var idle := people.filter(func(p: Person) -> bool: return p.state == "idle" and not p.art in STAY and p.tools.get("hammer", 0) > 0)
	for person: Person in idle:
		_go_build(person, cell)
	_pick_building(NONE)
	hint.emit("Jde se rozebírat" if not idle.is_empty() else "Rozebere se, až bude mít někdo volno")


## Staveniště zmizí a vrátí se celá cena.
func _drop_site(cell: Vector2i) -> void:
	var kind: String = sites[cell]["kind"]
	for person in people:
		if person.site == cell:
			_let_go(person)
	sites.erase(cell)
	demolish.erase(cell)
	var back: int = COSTS[kind]
	wood += back
	changed.emit(wood)
	if kind == "library":
		stone += LIBRARY_STONE
		stone_changed.emit(stone)
	air.burst("dust", center(cell), 2.0)
	sound(center(cell), "fall")
	things_changed(true)
	if picked == cell:
		_pick_building(NONE)
	hint.emit("Zrušeno, vráceno %d dřeva" % back)


func _wrecked(cell: Vector2i) -> void:
	_release(cell)
	var back: int = COSTS[buildings[cell]]
	air.burst("dust", center(cell), 3.0)
	sound(center(cell), "fall")
	for person in people:
		if person.site == cell:
			_let_go(person)
	demolish.erase(cell)
	raw.erase(cell)
	carving.erase(cell)
	scrap = scrap.filter(func(s: Dictionary) -> bool: return s["cell"] != cell)
	mine_dug.erase(cell)
	shore_due.erase(cell)
	if buildings[cell] == "library":
		research.clear()
		stone += LIBRARY_STONE
		stone_changed.emit(stone)
	if buildings[cell] == "mine":
		stone += MINE_PRICE["stone"]
		stone_changed.emit(stone)
	parties.erase(cell)
	buildings.erase(cell)
	fields.erase(cell)
	fresh.erase(cell)
	if milling.has(cell):
		milling.erase(cell)
		_add_log(center(cell) + DROP_PILE)
	training.erase(cell)
	wood += back
	changed.emit(wood)
	if back > 0:
		_gain(center(cell), "wood", back)
	if picked == cell:
		_pick_building(NONE)
	things_changed(true)


## art: "worker" = muž, "gatherer" = žena.
func recruit(art: String) -> void:
	if not RECRUIT.has(buildings.get(picked, "")):
		return
	if demolish.has(picked):
		hint.emit("Tohle se bourá")
		return
	if queue_of(picked).size() >= QUEUE_MAX:
		hint.emit("Fronta je plná")
		return
	var waiting := 0
	for cell: Vector2i in training:
		waiting += queue_of(cell).size()
	if people.size() + waiting >= people_max():
		hint.emit("Osada je plná (%d lidí)" % people_max())
		return
	var info: Dictionary = RECRUIT[buildings[picked]]
	if larder < info["cost"]:
		hint.emit("Potřebuješ %d jídla z pole" % info["cost"])
		return
	larder -= info["cost"]
	larder_changed.emit(larder)
	if training.has(picked):
		training[picked]["queue"].append(art)
		hint.emit("Ve frontě: %d" % queue_of(picked).size())
	else:
		training[picked] = {"art": art, "left": info["time"], "queue": []}
		hint.emit("Přijde za %d s" % int(info["time"]))


func people_max() -> int:
	return PEOPLE_MAX + (TOWNHALL_PEOPLE if "townhall" in buildings.values() else 0)


func queue_of(cell: Vector2i) -> Array:
	if not training.has(cell):
		return []
	return [training[cell]["art"]] + training[cell]["queue"]


## Zruší posledního ve frontě vybrané budovy a vrátí za něj jídlo.
func cancel_recruit() -> void:
	if not training.has(picked):
		return
	if training[picked]["queue"].is_empty():
		training.erase(picked)
	else:
		training[picked]["queue"].pop_back()
	larder += RECRUIT[buildings[picked]]["cost"]
	larder_changed.emit(larder)
	hint.emit("Zrušeno, jídlo vráceno")


## Jedno ťuknutí na "bez práce" označí dalšího volného a najede na něj, dvojklik označí všechny.
func pick_idle() -> void:
	if placing != "":
		cancel_build()
	var idle := people.filter(func(p: Person) -> bool: return p.state == "idle" and p.mode == "" and not p.art in STAY and not p.state in HURT)
	if idle.is_empty():
		hint.emit("Všichni mají práci")
		return
	var now := Time.get_ticks_msec()
	var twice := now - _idle_tap < DOUBLE_TAP
	_idle_tap = -DOUBLE_TAP if twice else now
	_pick_building(NONE)
	_glide = Vector2.ZERO
	if twice and idle.size() > 1:
		group = idle
		selected = group[0]
		hint.emit("Označeni všichni volní: %d" % group.size())
		return
	group.clear()
	_idle_shown = idle[(idle.find(_idle_shown) + 1) % idle.size()]
	selected = _idle_shown
	_scroll_to(VIEW / 2.0 - _idle_shown.pos * scale.x)
	hint.emit("Dvojklik označí všechny volné" if idle.size() > 1 else "")


func _train(delta: float) -> void:
	for cell in training.keys():
		training[cell]["left"] -= delta
		if training[cell]["left"] > 0.0:
			continue
		var art: String = training[cell]["art"]
		if training[cell]["queue"].is_empty():
			training.erase(cell)
		else:
			training[cell]["art"] = training[cell]["queue"].pop_front()
			training[cell]["left"] = RECRUIT[buildings[cell]]["time"]
		var person := _come_out(art, "Žena" if art == "gatherer" else "Muž", cell)
		if _is_woman(person) and _free_farm() != NONE:
			_go_farm(person, _free_farm())
			hint.emit("")
		else:
			hint.emit("%s: ťukni a dej práci" % ("Nová žena" if _is_woman(person) else "Nový muž"))


# --- Umísťování staveb ---

func unlocked() -> Array:
	return UNLOCKS.keys().filter(func(kind: String) -> bool:
		return Settings.test_mode or UNLOCKS[kind] == "" or ever.has(UNLOCKS[kind]) or ever.has(kind))


func _unlock(announce: bool) -> void:
	for kind: String in buildings.values():
		ever["quarry" if kind == "mine" else kind] = true
	var now := unlocked()
	if now == _told_unlocked and announce:
		return
	var fresh_kinds: Array = now.filter(func(kind: String) -> bool: return not kind in _told_unlocked) if announce else []
	_told_unlocked = now
	unlocked_changed.emit(now, fresh_kinds)


func choose(kind: String) -> void:
	# "farm_herd" = farma se zvířaty.
	var herd := kind == "farm_herd"
	if herd:
		kind = "farm"
	if UNLOCKS.has(kind) and not kind in unlocked():
		return
	ghost = NONE
	placing = ""
	if kind == "townhall":
		if not buildings.values().has("house"):
			hint.emit("Nejdřív postav domeček")
			return
		if buildings.values().has("townhall") or sites.values().any(func(v: Dictionary) -> bool: return v["kind"] == "townhall"):
			hint.emit("Radnice už je")
			return
	if kind == "library":
		if buildings.values().has("library") or sites.values().any(func(v: Dictionary) -> bool: return v["kind"] == "library"):
			hint.emit("Knihovna už je")
			return
		if stone < LIBRARY_STONE:
			hint.emit("Potřebuješ %d kamenů" % LIBRARY_STONE)
			return
	_pick_building(NONE)
	if wood < COSTS[kind]:
		hint.emit("Potřebuješ %d dřeva" % COSTS[kind])
		return
	selected = null
	farm_herd = herd
	placing = kind
	ghost = _free_spot()
	hint.emit("%s: přetáhni prstem nebo ťukni jinam, pak potvrď fajfkou" % NAMES[kind])


## Volné místo co nejblíž středu obrazovky. Když na ní žádné není, mapa se k nejbližšímu posune.
func _free_spot() -> Vector2i:
	var middle := Vector2(VIEW.x / 2.0, 340.0)
	var start := Vector2i(((middle - position) / scale.x / TILE).floor())
	# Nejdřív levná zkouška (volné místo); uzavření cesty je drahé, zkusí se jen u několika míst.
	var near: Array[Vector2i] = []
	var away: Array[Vector2i] = []
	for ring in 25:
		for y in range(-ring, ring + 1):
			for x in ([ring, -ring] if absi(y) < ring else range(-ring, ring + 1)):
				var cell := start + Vector2i(x, y)
				if away.size() >= 4 and not Rect2(140, 210, 1000, 310).has_point(position + center(cell) * scale.x):
					continue
				if not _room_for(cell, false) or near.any(func(c: Vector2i) -> bool: return (c - cell).length() < 3.0):
					continue
				if Rect2(140, 210, 1000, 310).has_point(position + center(cell) * scale.x):
					near.append(cell)
				else:
					away.append(cell)
		# Dál už je všechno mimo obrazovku.
		if near.size() >= 4 or (ring > 9 and not (near.is_empty() and away.is_empty())):
			break
	for cell: Vector2i in near.slice(0, 4) + away.slice(0, 2):
		if not _would_shut_in(cell):
			if not cell in near:
				_glide = Vector2.ZERO
				_scroll_to(middle - center(cell))
			return cell
	if not near.is_empty():
		return near[0]
	return start.clamp(ORIGIN, ORIGIN + SIZE - Vector2i.ONE)


func _move_ghost(cell: Vector2i) -> void:
	if cell == ghost or not _inside(cell):
		return
	ghost = cell
	if not _room_for(cell):
		hint.emit(why_not(cell))
	else:
		hint.emit("")


## Je bod na obrázku náhledu?
func _on_ghost(point: Vector2) -> bool:
	if placing == "" or ghost == NONE:
		return false
	var tall := 220.0 if placing == "townhall" else 160.0
	return Rect2(center(ghost) - Vector2(100, tall), Vector2(200, tall + 60)).has_point(point)


func confirm_build() -> void:
	if placing != "" and ghost != NONE:
		_place_site(ghost)


func cancel_build() -> void:
	_builders.clear()
	placing = ""
	ghost = NONE
	hint.emit("")


## Položí základy. Stavět je musí někdo, koho tam hráč pošle.
func _place_site(cell: Vector2i) -> void:
	if not _room_for(cell):
		hint.emit(why_not(cell))
		return
	if wood < COSTS[placing]:
		var price: int = COSTS[placing]
		cancel_build()
		hint.emit("Potřebuješ %d dřeva" % price)
		return
	if placing == "library":
		if stone < LIBRARY_STONE:
			cancel_build()
			hint.emit("Potřebuješ %d kamenů" % LIBRARY_STONE)
			return
		stone -= LIBRARY_STONE
		stone_changed.emit(stone)
	wood -= COSTS[placing]
	changed.emit(wood)
	for x in [-1, 0, 1]:
		for y in [-2, -1, 0, 1]:
			if things.get(cell + Vector2i(x, y), "") in LOOSE:
				things.erase(cell + Vector2i(x, y))
	sites[cell] = {"kind": placing, "progress": 0.0, "crop": (HERDS if farm_herd else GRAINS).pick_random() if placing == "farm" else ""}
	sound(center(cell), "build")
	placing = ""
	ghost = NONE
	things_changed(true)
	_make_way(cell)
	air.burst("land", center(cell), 0.8)
	hint.emit("Základy připravené. Ťukni na člověka a dej kladivo")
	for person in _builders:
		if person in people and not person.state in HURT:
			_send_build(person, cell)
	_builders.clear()


## Pole, která by stavba postavená na `cell` zabrala.
func footprint(cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in ([-2, -1, 0] if placing == "townhall" else [-1, 0]):
		for x in [-1, 0, 1]:
			cells.append(cell + Vector2i(x, y))
	return cells


## Proč se na tomhle poli stavět nedá: mimo mapu, mlha, překážka, nebo jiná stavba. "" = volné.
func cell_trouble(cell: Vector2i) -> String:
	if not bounds().grow(-1).has_point(cell):
		return "Moc blízko kraje mapy"
	if not is_seen(cell):
		return "Tam ještě není prozkoumáno"
	if things.has(cell) and not things[cell] in LOOSE:
		return "Něco tam překáží"
	for taken: Dictionary in [buildings, sites]:
		for other: Vector2i in taken:
			var kind: String = taken[other] if taken == buildings else taken[other]["kind"]
			var d := cell - other
			if absi(d.x) <= 1 and d.y >= (-2 if kind == "townhall" else -1) and d.y <= 0:
				return "Stojí tam jiná stavba"
	return ""


## Pole přede dveřmi (u farmy před brankou) stavby, která by stála na `cell`.
func door_cell(cell: Vector2i) -> Vector2i:
	return Vector2i(((center(cell) + Vector2(6, 66 if placing == "farm" else 58)) / TILE).floor())


## Hláška k místu, kam se stavět nedá.
func why_not(cell: Vector2i) -> String:
	for part: Vector2i in footprint(cell):
		var trouble := cell_trouble(part)
		if trouble != "":
			return trouble
	var door := door_cell(cell)
	if placing != "house" and things.has(door) and not things[door] in LOOSE:
		return "Přede dveřmi něco stojí (červené políčko)"
	if _would_shut_in(cell):
		return "Zavřelo by to někomu cestu"
	return "Moc blízko kraje nebo jiné stavby"


## Stavba je velká: potřebuje volno i po stranách a nad sebou a celá se musí vejít na mapu.
func _room_for(cell: Vector2i, deep: bool = true) -> bool:
	var hall := placing == "townhall"
	var area := bounds()
	if cell.x < area.position.x + 2 or cell.x > area.end.x - 3 or cell.y < area.position.y + (3 if hall else 2) or cell.y > area.end.y - 2:
		return false
	if not is_seen(cell):
		return false
	for x in [-1, 0, 1]:
		# Radnice je vyšší než ostatní stavby.
		for y in ([-2, -1, 0] if hall else [-1, 0]):
			if things.has(cell + Vector2i(x, y)) and not things[cell + Vector2i(x, y)] in LOOSE:
				return false
	for taken: Dictionary in [buildings, sites]:
		for other: Vector2i in taken:
			# Radnice je široká a vysoká, ať nezakrývá sousedy. Nad polem a pod ním je ulička ke dveřím a k brance.
			var kind: String = taken[other] if taken == buildings else taken[other]["kind"]
			var field := placing == "farm" or kind == "farm"
			var above := 2 if hall or field else 1
			var below := 2 if kind == "townhall" or field else 1
			var dy := other.y - cell.y
			# Dvě farmy smí stát těsně u sebe, lidé přes plot přelezou.
			if placing == "farm" and kind == "farm":
				if absi(other.x - cell.x) <= 2 and absi(dy) <= 1:
					return false
				continue
			if absi(other.x - cell.x) <= (3 if hall or kind == "townhall" else 2) and dy >= -above and dy <= below:
				return false
	return not deep or not _would_shut_in(cell)


## Zavřela by nová stavba někomu cestu? (Tři pole vedle sebe a domy nad nimi umí udělat kapsu.)
func _would_shut_in(cell: Vector2i) -> bool:
	var key := [cell, placing, version]
	if key == _shut_key:
		return _shut
	# Zkouší se rovnou hotová budova (pole má plot, radnice je širší než základy).
	# Stačí okolí: na velké mapě by procházení celé trvalo.
	var window := Rect2i(cell - Vector2i(20, 14), Vector2i(41, 29)).intersection(bounds())
	var wider := window.grow(3)
	var near_things := {}
	for y in range(wider.position.y, wider.end.y):
		for x in range(wider.position.x, wider.end.x):
			var c := Vector2i(x, y)
			if things.has(c):
				near_things[c] = things[c]
	var all := buildings.duplicate()
	all[cell] = placing
	for other: Vector2i in sites:
		all[other] = sites[other]["kind"]
	var places: Array = []
	for other: Vector2i in all:
		if not window.grow(-3).has_point(other) and other != cell:
			continue
		# Dveře (u pole branka) a u pole i záhony uvnitř.
		places.append(entry_point(other, all[other]))
		if all[other] == "farm":
			places.append(center(other))
	var after := Cesty.new(window)
	after.rebuild(near_things, all, {})
	var open := after.reached(places)
	_shut = false
	if not open.has(false):
		_shut_key = key
		return _shut
	var before := Cesty.new(window)
	before.rebuild(near_things, buildings, sites)
	var was := before.reached(places)
	for i in places.size():
		# Nové místo musí být dostupné a žádné dosud dostupné se nesmí zavřít.
		var new_place: bool = places[i] == entry_point(cell, placing)
		if not open[i] and (was[i] or new_place):
			_shut = true
	_shut_key = key
	return _shut


func _site_at(point: Vector2) -> Vector2i:
	for cell in sites:
		if Rect2(center(cell) - Vector2(96, 90), Vector2(192, 130)).has_point(point):
			return cell
	return NONE


# --- Ťukání do mapy ---

## Kdo je pod prstem; když jich je víc přes sebe, ten vepředu.
func _person_at(point: Vector2) -> Person:
	var best: Person = null
	for person in people:
		if person.state != "digging" and not person.state in HIDDEN and Rect2(person.pos - Vector2(30, 82), Vector2(60, 100)).has_point(point) and (best == null or person.pos.y > best.pos.y):
			best = person
	return best


## Ťuknutí do mapy (souřadnice na mapě v pixelech).
func tap_at(point: Vector2) -> void:
	var who := selected
	if placing == "" and _person_at(point) != null:
		_builders.clear()
	if _grouped() and _person_at(point) == null:
		_all(func() -> void: _tap_one_of_group(point))
	else:
		group.clear()
		_tap(point)
	_show_mark(who)


func _grouped() -> bool:
	return selected != null and group.size() > 1 and group.has(selected)


## Povel dostane postupně každý z označených.
func _all(order: Callable) -> void:
	var members := group.duplicate()
	group.clear()
	for person: Person in members:
		if person in people and not person.state in HURT:
			selected = person
			order.call()
	group = members.filter(func(p: Person) -> bool: return p in people and not p.state in HURT and not p.art in STAY)
	selected = group[0] if not group.is_empty() else null


func _tap_one_of_group(point: Vector2) -> void:
	var farm := _farm_at(point)
	if farm != NONE:
		_send_to_farm(selected, farm)
		return
	var cell := Vector2i((point / TILE).floor())
	# Stejný kámen nebo větev nemůžou zvednout dva: další si vezme vedlejší.
	var kind: String = things.get(cell, "")
	if kind in LOOSE and people.any(func(p: Person) -> bool: return p != selected and p.state in ["to_item", "picking"] and p.tree == cell):
		var near: Vector2i = _search(selected, [kind], NEAR)[0]
		if near == NONE:
			_walk_to(cell)
		else:
			_go_item(selected, near)
			_given()
		return
	_tap(point)


func set_lasso(on: bool) -> void:
	if lasso_ready == on:
		return
	lasso_ready = on
	lasso_mode_changed.emit(on)
	hint.emit("Prstem obkruž lidi" if on else "")


func toggle_lasso() -> void:
	set_lasso(not lasso_ready)


## Označí všechny uvnitř obkroužené čáry.
func _take_lasso() -> void:
	var inside := people.filter(func(p: Person) -> bool:
		return not p.art in STAY and not p.state in HURT and not p.state in HIDDEN and p.born <= 0.0 \
			and Geometry2D.is_point_in_polygon(p.pos + Vector2(0, -40), lasso))
	lasso = PackedVector2Array()
	if inside.is_empty():
		hint.emit("Nikdo uvnitř, obkruž lidi celé")
		return
	placing = ""
	_pick_building(NONE)
	group = inside
	selected = group[0]
	hint.emit("Označeno lidí: %d" % group.size())


## Krátce ukáže, kam byl člověk poslán, ať je vidět případný úklep.
func _show_mark(who: Person) -> void:
	if who != null and who in people and who.state in WALKING and who.target != mark:
		mark = who.target
		mark_left = MARK_TIME
		mark_kind = "arrow"
		if who.state in ["to_item", "to_bush", "to_tree", "to_rock", "to_branch", "to_saw"] and things.has(who.tree):
			mark_kind = "ring"
			mark_cell = who.tree


func _tap(point: Vector2) -> void:
	var cell := Vector2i((point / TILE).floor())
	if not _inside(cell):
		return
	if selected != null and not is_seen(cell) and placing == "":
		# Do neznáma se jen jde, cestou se mapa odkryje.
		_walk_to(cell)
		return
	if placing != "":
		# Ťuknutí náhled přesune, druhé rychle na stejné místo stavbu rovnou založí.
		var now := Time.get_ticks_msec()
		if now - _place_tap < DOUBLE_TAP and point.distance_to(_place_at) < TILE:
			_place_tap = -DOUBLE_TAP
			_place_site(ghost)
		else:
			_place_tap = now
			_place_at = point
			_move_ghost(cell)
		return
	var person := _person_at(point)
	if person != null:
		if person.art in STAY:
			selected = null
			_pick_building(person.home)
			match person.art:
				"forester":
					hint.emit("Lesník: v čtverci sází a ošetřuje stromky" if _plant_spot(person.home) != NONE else "Lesník nemá kam sázet, vykácej kousek lesa")
				"carver":
					hint.emit("Řezbář: vyber, co má vyrobit")
				"mason":
					hint.emit("Kameník: opracovává natěžený kámen")
			return
		_pick_building(NONE)
		if person.state in HURT:
			selected = null
			hint.emit("Zraněný, ještě %d s" % ceili(person.timer))
			return
		selected = null if person == selected else person
		hint.emit("")
		return
	var beast := _beast_at(point)
	if beast != null:
		_tap_beast(beast)
		return
	var house := _building_at(point)
	if selected != null and buildings.get(house, "") in PANTRY and not demolish.has(house) and (not selected.load.is_empty() or selected.basket > 0):
		_let_go(selected)
		_haul(selected)
		_given()
		return
	if selected != null and buildings.get(house, "") == "house" and not demolish.has(house):
		_go_hide(selected, house)
		return
	if selected != null and house != NONE and not (RECRUIT.has(buildings[house]) or ROLES.has(buildings[house]) or demolish.has(house)):
		house = NONE
	if selected != null and demolish.has(house):
		_send_build(selected, house)
		return
	if selected != null and ROLES.has(buildings.get(house, "")):
		_go_lodge(selected, house)
		return
	_pick_building(house)
	if house != NONE:
		selected = null
		if training.has(house):
			hint.emit("Přijde za %d s" % ceili(training[house]["left"]))
		else:
			if RECRUIT.has(buildings[house]):
				hint.emit(NAMES[buildings[house]] + ": koho naverbovat?")
			elif buildings[house] == "tent":
				hint.emit("Stan: sem žena nosí nasbírané plody")
			elif buildings[house] == "lodge":
				hint.emit("Hájovna: ťukni na muže a pak sem, ať je z něj lesník")
			elif buildings[house] == "library":
				if found.is_empty():
					hint.emit("Nejdřív najdi v mapě dehet, jedovaté borůvky nebo pískovec")
				else:
					hint.emit("Knihovna: vyber výzkum")
			elif buildings[house] == "carver":
				hint.emit("Řezbář: vyber, co má vyrobit" if _worker_at(house) != null else "Ťukni na muže a pak sem, ať je z něj řezbář")
			elif buildings[house] == "mine":
				if _worker_at(house) == null:
					hint.emit("Ťukni na muže a pak sem, ať je z něj kameník")
				else:
					hint.emit("Surový kámen: %d, horníků %d/%d, výztuhy za %d kamenů" % [raw.get(house, 0), miners_at(house), MINERS, SHORE_EVERY - mine_dug.get(house, 0) % SHORE_EVERY])
			elif buildings[house] == "quarry":
				hint.emit(("Surový kámen: %d. Muže pošli na skálu" % raw.get(house, 0)) if _worker_at(house) != null else "Ťukni na muže a pak sem, ať je z něj kameník")
			else:
				hint.emit(NAMES[buildings[house]])
		return
	var site := _site_at(point)
	if selected == null:
		if site != NONE:
			_pick_building(site)
			hint.emit("Krumpáčem stavbu zrušíš. Stavět: ťukni na člověka")
		elif is_seen(cell) and things.get(cell, "") in ["tree", "fallen", "pebbles", "stick", "rock", "redrock", "ore"]:
			hint.emit("Nejdřív ťukni na člověka")
	elif site != NONE:
		_send_build(selected, site)
	elif not _tap_farm(point):
		_tap_ground(cell)


func _tap_beast(beast: Zvirata.Beast) -> void:
	var info := species(beast)
	if selected == null:
		if not _any_bow():
			hint.emit("%s: %s. Ťukni na muže a pak na zvíře" % [info["name"], {"flee": "plaché", "attack": "útočí", "defend": "zblízka se brání"}[info["mode"]]])
		else:
			hunt_with_bows(beast)
		return
	if _is_woman(selected):
		hint.emit("Loví jen muži")
		return
	mark_kind = "spear"
	mark_beast = beast
	mark = beast.pos
	mark_left = MARK_TIME
	var man := selected
	var tool := "bow"
	if not _fetch(man, tool, func() -> void: _go_hunt(man, beast)):
		_go_hunt(man, beast)
	_given()
	hint.emit(info["name"])


# --- Lov lučištníků ---

## Kolik lidí s lukem posílat na jedno zvíře (0 = ještě nevybráno).
var bow_party := 0
var _party_beast: Zvirata.Beast


## Má vůbec někdo luk, nebo nějaký leží u řezbáře?
func _any_bow() -> bool:
	return stock.get("bow", 0) > 0 or people.any(func(p: Person) -> bool: return p.tools.get("bow", 0) > 0 and not _is_woman(p))


## Volný muž, který může vyrazit na lov.
func _free_hunter(person: Person) -> bool:
	return not _is_woman(person) and not person.art in STAY and person.state == "idle" and person.mode == "" and person.born <= 0.0


## Ťuknutí na zvíře bez označeného člověka. ask = vybrat počet znovu.
func hunt_with_bows(beast: Zvirata.Beast, ask: bool = false) -> void:
	_party_beast = beast
	if bow_party == 0 or ask:
		party_asked.emit(bow_party)
		return
	_send_party(beast)


func set_party(count: int) -> void:
	bow_party = clampi(count, 1, 5)
	if _party_beast != null and _party_beast in beasts:
		_send_party(_party_beast)


func _send_party(beast: Zvirata.Beast) -> void:
	var name: String = species(beast)["name"]
	var already := people.filter(func(p: Person) -> bool: return p.prey == beast and p.state in ["to_tool", "taking", "charge", "fight"]).size()
	var need := bow_party - already
	if need <= 0:
		hint.emit("%s: už ho loví %d. Počet změníš podržením na zvířeti" % [name, already])
		return
	var near := func(a: Person, b: Person) -> bool: return a.pos.distance_squared_to(beast.pos) < b.pos.distance_squared_to(beast.pos)
	var free := people.filter(_free_hunter)
	var armed := free.filter(func(p: Person) -> bool: return p.tools.get("bow", 0) > 0)
	armed.sort_custom(near)
	var sent := 0
	for man: Person in armed.slice(0, need):
		_go_hunt(man, beast)
		sent += 1
	# Ostatní si pro luk nejdřív dojdou k řezbáři.
	var bare := free.filter(func(p: Person) -> bool: return p.tools.get("bow", 0) == 0 and p.state == "idle")
	bare.sort_custom(near)
	for man: Person in bare:
		if sent >= need or not _fetch(man, "bow", func() -> void: _go_hunt(man, beast)):
			break
		man.prey = beast
		sent += 1
	if sent == 0:
		hint.emit("Nikdo volný s lukem není")
		return
	mark_kind = "spear"
	mark_beast = beast
	mark = beast.pos
	mark_left = MARK_TIME
	var short := "" if sent == need else " (víc volných s lukem není)"
	hint.emit("%s: vyrazilo %d%s. Počet změníš podržením na zvířeti" % [name, sent, short])


## Ťuknutí na farmu s označeným člověkem. Vrací false, když tam farma není.
func _tap_farm(point: Vector2) -> bool:
	for place in buildings:
		if buildings[place] != "farm" or not Rect2(center(place) - Vector2(110, 100), Vector2(220, 140)).has_point(point):
			continue
		if _pigs(place) and _is_woman(selected):
			hint.emit("K prasatům a kravám může jen muž")
		elif not _pigs(place) and not _is_woman(selected):
			hint.emit("Na poli sbírá jen žena")
		elif _farm_taken(place) and selected.farm != place:
			hint.emit("Na téhle farmě už někdo pracuje")
		else:
			_go_farm(selected, place)
			_given()
		return true
	return false


func _farm_at(point: Vector2) -> Vector2i:
	for place in buildings:
		if buildings[place] == "farm" and not demolish.has(place) and Rect2(center(place) - Vector2(110, 100), Vector2(220, 140)).has_point(point):
			return place
	return NONE


## Člověk ze skupiny obsadí volnou farmu co nejblíž té ťuknuté. Na koho nezbude, stojí dál.
func _send_to_farm(person: Person, tapped: Vector2i) -> void:
	var herd := not _is_woman(person)
	var free := buildings.keys().filter(func(c: Vector2i) -> bool:
		return buildings[c] == "farm" and not demolish.has(c) and _pigs(c) == herd and (not _farm_taken(c) or person.farm == c))
	if free.is_empty():
		hint.emit("Pro někoho už nezbyla volná farma")
		return
	free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - tapped).length() < Vector2(b - tapped).length())
	var cell: Vector2i = free[0]
	if person.farm == cell:
		return
	if herd or not _fetch(person, "hoe", func() -> void: _go_farm(person, cell)):
		_go_farm(person, cell)
	_given()


## Označený člověk půjde kácet, nebo jen na ťuknuté místo.
func _tap_ground(cell: Vector2i) -> void:
	# Strom je vyšší než dlaždice: ťuknutí do koruny patří stromu pod ním.
	if not things.has(cell):
		for y in [1, 2]:
			if things.get(cell + Vector2i(0, y), "") == "tree":
				cell += Vector2i(0, y)
				break
	if not things.has(cell):
		# Padlý kmen leží přes víc polí.
		for x in [-1, 1, -2, 2]:
			var other := cell + Vector2i(x, 0)
			if _fallen.has(other) and signf(cell.x - other.x) == _fallen[other]["dir"]:
				cell = other
				break
	match things.get(cell, ""):
		"sapling":
			hint.emit("Stromek ještě roste")
		"pebbles", "stick":
			_go_item(selected, cell)
			_given()
		"tree" when _is_woman(selected) or (selected.tools.get("axe", 0) == 0 and stock.get("axe", 0) == 0):
			# Bez sekery se dá jen ulomit větev.
			_go_branch(selected, cell)
			_given()
			hint.emit("Bez sekery ulomí jen větev")
		"tree", "fallen":
			if _is_woman(selected):
				hint.emit("Žena nekácí, pošli muže")
			elif selected.tools.get("axe", 0) == 0 and stock.get("axe", 0) == 0:
				hint.emit("Nemá čím kácet: vyrob kladivo z kamene a větve")
			elif _drop_offs().is_empty():
				hint.emit("Nejdřív musí stát pila")
			else:
				var man := selected
				man.area = cell
				if not _fetch(man, "axe", func() -> void:
						_go_chop(man, cell)
						man.area = cell):
					_go_chop(man, cell)
					man.area = cell
				_given()
		"":
			_walk_to(cell)
		"berry":
			if not _is_woman(selected):
				hint.emit("Plody sbírá žena")
			elif bush_left(cell) <= 0:
				hint.emit("Keř je obraný, plody dorostou")
			else:
				_go_bush(selected, cell)
				_given()
		"rock", "redrock", "ore":
			if _is_woman(selected):
				hint.emit("Kámen těží muž")
			elif _quarry(selected) == NONE:
				hint.emit("Nejdřív postav kamenolom")
			elif selected.tools.get("hammer", 0) == 0 and stock.get("hammer", 0) == 0:
				hint.emit("Nemá kladivo: vyrob ho z kamene a větve")
			else:
				var man := selected
				if not _fetch(man, "hammer", func() -> void: _go_rock(man, cell)):
					_go_rock(man, cell)
				_given()
				if _worker_at(_quarry(man)) == null:
					hint.emit("Do kamenolomu pošli ještě kameníka")
		_:
			hint.emit({"mountain": "Hora", "water": "Voda", "cactus": "Kaktus", "tar": "Dehet: na ohnivé šípy", "poison": "Jedovaté borůvky: na ostny", "sandstone": "Pískovec: na ostření zbraní"}.get(things[cell], ""))


# --- Schování v domečku ---

## Dveře jsou zastavěné, když před nimi něco stojí: pak se leze oknem.
func door_blocked(cell: Vector2i) -> bool:
	var door := Vector2i(((center(cell) + Vector2(6, 58)) / TILE).floor())
	return things.has(door) and not things[door] in LOOSE


func hide_time(cell: Vector2i) -> float:
	return WINDOW_TIME if door_blocked(cell) else HIDE_TIME


## Kam se ke stavbě dochází: ke dveřím, k brance, nebo pod okno.
func entry_point(cell: Vector2i, kind: String) -> Vector2:
	if kind == "house" and door_blocked(cell):
		return center(cell) + Vector2(-44, 34)
	return center(cell) + Vector2(6, 66 if kind == "farm" else 58)


## Kolik lidí je v domečku (nebo k němu jde).
func hiding(cell: Vector2i, only_in := false) -> int:
	return people.filter(func(p: Person) -> bool:
		return p.home == cell and (p.state in ["entering", "hidden"] or (p.state == "to_hide" and not only_in))).size()


func _go_hide(person: Person, cell: Vector2i) -> void:
	if not (person.state == "to_hide" and person.home == cell):
		if hiding(cell) >= HIDE_ROOM:
			hint.emit("V domečku je plno (%d)" % HIDE_ROOM)
			return
		_let_go(person)
		person.home = cell
		person.state = "to_hide"
		var at := entry_point(cell, "house")
		person.target = _free_place(person, [at, at + Vector2(-24, 6), at + Vector2(20, 8)])
	_given()


func _go_in(person: Person) -> void:
	person.state = "entering"
	person.timer = hide_time(person.home)
	person.pos = entry_point(person.home, "house")
	person.target = person.pos
	sound(person.pos, "rustle", -6.0)


## Všichni z domečku ven.
func let_out() -> void:
	_release(picked)


func _release(cell: Vector2i) -> void:
	for person in people:
		if person.home != cell or not (person.state == "to_hide" or person.state in ["entering", "hidden"]):
			continue
		if person.state == "to_hide":
			person.state = "idle"
		else:
			person.timer = hide_time(cell) - person.timer if person.state == "entering" else hide_time(cell)
			person.state = "leaving"


func _walk_to(cell: Vector2i) -> void:
	_let_go(selected)
	selected.state = "walk"
	var at := ways().open_place(center(cell), selected.pos)
	selected.target = _free_place(selected, [at, at + Vector2(30, 6), at + Vector2(-30, 6), at + Vector2(4, 28), at + Vector2(6, -26)])
	_given()


## Úkol je zadaný: člověk se sám odznačí.
func _given() -> void:
	hint.emit("")


## Příkaz z tlačítek pod označeným člověkem.
func command(what: String) -> void:
	var who := selected
	_builders.clear()
	if what == "build" and sites.is_empty() and selected != null:
		# Ještě není co stavět: ukáže se nabídka budov a lidi počkají na základy.
		_builders = group.duplicate() if _grouped() else [selected]
		group.clear()
		selected = null
		hint.emit("Vyber budovu, hned ji půjdou stavět")
		return
	if _grouped() and what != "back":
		_all(func() -> void: _command(what))
	else:
		group.clear()
		_command(what)
	_show_mark(who)


func _command(what: String) -> void:
	if selected == null:
		return
	var person := selected
	if CRAFT.has(what):
		if stone < 1 or branches < 1:
			hint.emit("Potřebuje 1 kámen a 1 větev (leží na zemi)")
			return
		_let_go(person)
		person.state = "crafting"
		person.want = what
		person.timer = CRAFT_TIME
		_given()
		return
	match what:
		"back":
			selected = null
			hint.emit("")
		"stop":
			_let_go(person)
			_given()
		"build":
			var site := _nearest(person, sites.keys())
			if site == NONE:
				hint.emit("Nejdřív umísti stavbu: šipka zpět a vyber budovu")
			else:
				_send_build(person, site)
		"chop":
			if _is_woman(person):
				hint.emit("Žena nekácí, pošli muže")
				return
			if person.state in WITH_LOG:
				# Už dřevo nese, ať ho donese.
				_given()
				return
			if person.tools.get("axe", 0) == 0 and stock.get("axe", 0) == 0:
				hint.emit("Nemá čím kácet: vyrob kladivo z kamene a větve")
				return
			_let_go(person)
			var tree := _tree_to_cut(person)
			if _drop_offs().is_empty():
				hint.emit("Nejdřív musí stát pila")
			elif tree == NONE:
				hint.emit("Žádný strom k pokácení")
			else:
				if not _fetch(person, "axe", func() -> void:
						_go_chop(person, tree)
						person.area = tree):
					_go_chop(person, tree)
					person.area = tree
				_given()
		"explore", "collect":
			if person.art in STAY:
				return
			_let_go(person)
			person.mode = what
			person.search_in = 0.0
			_given()
			hint.emit("Jde na průzkum" if what == "explore" else "Sbírá, co najde na zemi, a nosí to do stanu")
		"farm":
			var free := _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] == "farm" and not _pigs(c) and (not _farm_taken(c) or person.farm == c)))
			var bush := _free_bush(person, NONE, 0)
			if not _is_woman(person):
				var herd := _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] == "farm" and _pigs(c) and (not _farm_taken(c) or person.farm == c)))
				if herd == NONE:
					hint.emit("Plody sbírá žena")
				else:
					_go_farm(person, herd)
					_given()
			elif free == NONE and bush == NONE:
				hint.emit("Žádné pole ani keř. Pošli někoho hledat")
			elif free == NONE:
				_go_bush(person, bush)
				_given()
			else:
				if not _fetch(person, "hoe", func() -> void: _go_farm(person, free)):
					_go_farm(person, free)
				_given()


# --- Nástroje, sbírání a těžba ---

## Přidá věc do náruče a rozhodne, jestli jít pro další, nebo domů.
func _take(person: Person, what: String) -> void:
	person.load[what] = int(person.load.get(what, 0)) + 1
	_after_pick(person)


## Co ještě pobere.
func _wanted(person: Person) -> Array:
	var out: Array = []
	if int(person.load.get("stone", 0)) < CARRY:
		out.append("pebbles")
	if int(person.load.get("branch", 0)) < CARRY:
		out.append("stick")
	if person.mode == "collect" and person.basket == 0 and _is_woman(person):
		out.append("berry")
	return out


## Pro další si zajde jen kousek (ať nebloudí), jinak to nese do stanu.
func _after_pick(person: Person) -> void:
	var near: Vector2i = _search(person, _wanted(person), NEAR)[0]
	if near != NONE:
		_start_pick(person, near)
	else:
		_haul(person)


## Jde k věci na zemi nebo ke keři; co už nese, zůstane mu.
func _start_pick(person: Person, cell: Vector2i) -> void:
	person.tree = cell
	if things.get(cell, "") == "berry":
		person.state = "to_bush"
		var at := spot(cell)
		person.target = _free_place(person, [at + Vector2(-27, 8), at + Vector2(27, 8), at + Vector2(-20, 24), at + Vector2(20, 24)])
	else:
		person.state = "to_item"
		person.target = spot(cell) + Vector2(-20 if person.pos.x < spot(cell).x else 20, 4)


## Se vším do stanu; suroviny přibudou, až je tam donese.
func _haul(person: Person) -> void:
	person.tree = NONE
	var homes := buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] == "tent")
	if homes.is_empty():
		homes = buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] in PANTRY)
	var home := _nearest(person, homes)
	if home == NONE:
		person.state = "idle"
		_deposit(person)
		_deliver(person)
		return
	person.state = "haul_item"
	person.target = _free_place(person, [center(home) + Vector2(4, 24), center(home) + Vector2(36, 26), center(home) + Vector2(-32, 26)])


func _deposit(person: Person) -> void:
	var up := -90.0
	for kind: String in person.load:
		var count := int(person.load[kind])
		if kind == "stone":
			stone += count
			stone_changed.emit(stone)
		else:
			branches += count
			branches_changed.emit(branches)
		_gain(person.pos + Vector2(0, up), kind, count)
		up -= 30.0
	person.load = {}


## Průzkum: k nejbližšímu neznámému místu. Sběr: k nejbližší viditelné věci na zemi,
## a když žádná není, taky na průzkum.
func _roam(person: Person) -> void:
	var collect := person.mode == "collect"
	if not person.load.is_empty() or person.basket > 0:
		_haul(person)
		return
	var found := _search(person, _wanted(person) if collect else [])
	var around := NONE if found[0] != NONE else _spiral(person)
	if found[0] != NONE:
		_start_pick(person, found[0])
	elif around != NONE:
		person.state = "walk"
		person.target = ways().open_place(center(around), person.pos)
	elif found[1] != NONE:
		person.state = "walk"
		person.target = ways().open_place(center(found[1]), person.pos)
	elif _edge_to_open(Vector2i((person.pos / TILE).floor())) != NONE:
		# Na téhle mapě už nic neznámého není: dojde ke kraji a ten se otevře.
		person.state = "walk"
		person.target = ways().open_place(center(_edge_to_open(Vector2i((person.pos / TILE).floor()))), person.pos)
	else:
		hint.emit("Všechno je prozkoumané" if person.mode == "explore" else "Nic dalšího k sebrání")
		person.mode = ""


## Průzkum jde dokola kolem tábora a kruh se postupně zvětšuje.
## Vrací další zastávku, poblíž které je ještě něco neznámého (NONE = už žádná).
func _spiral(person: Person) -> Vector2i:
	var turn := person.sweep
	var area := bounds().grow(-2)
	var most := float(maxi(SIZE.x, SIZE.y))
	while true:
		var radius := SPIRAL_START + SPIRAL_GAP * turn / TAU
		if radius > most:
			return NONE
		turn += SPIRAL_STEP / radius
		var cell := camp + Vector2i((Vector2.from_angle(turn) * radius).round())
		cell = cell.clamp(area.position, area.end - Vector2i.ONE)
		for dy in [-3, 0, 3]:
			for dx in [-3, 0, 3]:
				var near := cell + Vector2i(dx, dy)
				if _inside(near) and not is_seen(near) and cell != Vector2i((person.pos / TILE).floor()):
					person.sweep = turn
					return cell
	return NONE


## Prohledá mapu od člověka po volných polích: [první chtěná věc, první neodkryté pole].
## reach = nejvýš tolik kroků daleko (0 = kamkoli).
func _search(person: Person, wanted: Array, reach: int = 0) -> Array:
	var taken := {}
	for other in people:
		if other != person and other.state in ["to_item", "picking", "to_bush", "gather"]:
			taken[other.tree] = true
	var start := Vector2i((person.pos / TILE).floor()).clamp(ORIGIN, ORIGIN + SIZE - Vector2i.ONE)
	var steps := {start: 0}
	var queue: Array[Vector2i] = [start]
	var i := 0
	var unknown := NONE
	var roads := ways()
	while i < mini(queue.size(), 6000):
		var cell := queue[i]
		i += 1
		var kind: String = things.get(cell, "")
		if kind in wanted and is_seen(cell) and not taken.has(cell) and (kind != "berry" or bush_left(cell) > 0):
			return [cell, NONE]
		if unknown == NONE and not is_seen(cell):
			unknown = cell
			if wanted.is_empty():
				break
		if reach > 0 and steps[cell] >= reach:
			continue
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next := cell + step
			if steps.has(next) or not _inside(next):
				continue
			steps[next] = steps[cell] + 1
			if things.get(next, "") in wanted or not roads.solid(center(next)):
				queue.append(next)
	return [NONE, unknown]

## Na stavbu (nebo bourání) jen s kladivem.
func _send_build(person: Person, cell: Vector2i) -> void:
	if person.tools.get("hammer", 0) == 0 and stock.get("hammer", 0) == 0:
		hint.emit("Nemá kladivo: vyrob ho z kamene a větve")
		return
	if not _fetch(person, "hammer", func() -> void: _go_build(person, cell)):
		_go_build(person, cell)
	_given()


## Jak rychle mu práce jde: s prvním nástrojem o 70 % pomaleji.
func _speed(person: Person, tool: String) -> float:
	if person.tools.has(tool):
		person.used[tool] = _clock
	return 1.0 if person.tools.get(tool, 0) >= 2 else PRIMITIVE


## Kolik kusů nářadí u sebe může mít.
const CARRIES := 2


## Co zabírá místo: každý lepší nástroj zvlášť, jednoduché kladivo (i na dřevo) jednou.
func _slots(person: Person) -> Array:
	var out: Array = []
	for tool: String in person.tools:
		if person.tools[tool] >= 2:
			out.append(tool)
		elif person.tools[tool] == 1 and not "mallet" in out:
			out.append("mallet")
	return out


## Uvolní místo pro "keep": nejdéle nepoužité nářadí vrátí na skládek (jednoduché rozebere řezbář).
func _make_room(person: Person, keep: String, shop: Vector2i) -> void:
	for attempt in 4:
		# Jednoduché kladivo, které slouží jen na to, co se právě bere, se nahradí.
		var mallet_stays: bool = person.tools.keys().any(func(t: String) -> bool: return t != keep and person.tools[t] == 1)
		var others := _slots(person).filter(func(t: String) -> bool: return t != keep and (t != "mallet" or mallet_stays))
		if others.size() < CARRIES:
			return
		var last := func(t: String) -> float:
			if t == "mallet":
				return maxf(person.used.get("axe", -1.0), person.used.get("hammer", -1.0))
			return person.used.get(t, -1.0)
		others.sort_custom(func(a: String, b: String) -> bool: return last.call(a) < last.call(b))
		var out: String = others[0]
		if out == "mallet":
			for tool: String in person.tools.keys():
				if person.tools[tool] == 1:
					person.tools.erase(tool)
			if shop != NONE:
				scrap.append({"cell": shop, "tool": "hammer", "pos": center(shop) + Vector2(112.0 + randf_range(-10, 14), 54.0 + randf_range(-8, 10)), "wait": 0.0})
		else:
			person.tools.erase(out)
			stock[out] = stock.get(out, 0) + 1


## Když na skládku u řezbáře leží lepší nástroj, nejdřív si pro něj dojde. Vrací true, když šel.
func _fetch(person: Person, tool: String, then: Callable) -> bool:
	if person.tools.get(tool, 0) >= 2 or stock.get(tool, 0) <= 0:
		return false
	var shop := _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] == "carver"))
	if shop == NONE:
		return false
	_let_go(person)
	stock[tool] -= 1
	person.state = "to_tool"
	person.want = tool
	person.after = then
	person.target = _free_place(person, [center(shop) + Vector2(76, 50), center(shop) + Vector2(40, 60), center(shop) + Vector2(100, 40)])
	return true


func _go_item(person: Person, cell: Vector2i) -> void:
	_let_go(person, true)
	person.tree = cell
	person.state = "to_item"
	person.target = spot(cell) + Vector2(-20 if person.pos.x < spot(cell).x else 20, 4)


func _go_branch(person: Person, cell: Vector2i) -> void:
	_let_go(person)
	person.tree = cell
	person.state = "to_branch"
	var at := spot(cell)
	person.target = _free_place(person, [at + Vector2(-34, 16), at + Vector2(34, 16), at + Vector2(0, 30)])


func _is_quarry(cell: Vector2i) -> bool:
	return buildings.get(cell, "") in ["quarry", "mine"]


func _quarry(person: Person) -> Vector2i:
	return _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return _is_quarry(c) and not demolish.has(c)))


## Z kamenolomu bude důl: zaplatí se a musí se postavit.
func upgrade_mine() -> void:
	var cell := picked
	if buildings.get(cell, "") != "quarry" or demolish.has(cell):
		return
	if wood < MINE_PRICE["wood"] or stone < MINE_PRICE["stone"]:
		hint.emit("Důl stojí %d dřeva a %d kamene" % [MINE_PRICE["wood"], MINE_PRICE["stone"]])
		return
	wood -= MINE_PRICE["wood"]
	stone -= MINE_PRICE["stone"]
	changed.emit(wood)
	stone_changed.emit(stone)
	buildings.erase(cell)
	sites[cell] = {"kind": "mine", "progress": 0.0, "crop": ""}
	sound(center(cell), "build")
	air.burst("land", center(cell), 0.8)
	things_changed(true)
	_pick_building(NONE)
	hint.emit("Základy dolu jsou hotové. Pošli na ně stavitele")


func miners_at(cell: Vector2i) -> int:
	return people.filter(func(p: Person) -> bool: return p.home == cell and (p.art == "miner" or p.state == "to_mine")).size()


func _mouth(cell: Vector2i) -> Vector2:
	return center(cell) + Vector2(-2, 46)


## Muž poslaný do dolu, kde už je kameník, se stane horníkem.
func _go_miner(person: Person, cell: Vector2i) -> void:
	_let_go(person)
	person.home = cell
	person.state = "to_mine"
	person.target = _mouth(cell)
	hint.emit("")
	_given()


## Horník stojí před dolem: když není potřeba vyztužit, jde dovnitř.
func _miner_think(person: Person) -> void:
	var cell := person.home
	if buildings.get(cell, "") != "mine" or demolish.has(cell):
		return
	if shore_due.has(cell) and wood >= SHORE_WOOD:
		_shore(cell)
	if person.pos.distance_to(_mouth(cell)) > 6.0:
		person.state = "to_mine"
		person.target = _mouth(cell)
		return
	person.state = "digging"
	person.timer = DIG_TIME / _speed(person, "hammer")


func _dug(person: Person) -> void:
	var cell := person.home
	person.state = "idle"
	if buildings.get(cell, "") != "mine":
		return
	mine_dug[cell] = mine_dug.get(cell, 0) + 1
	if mine_dug[cell] % SHORE_EVERY == 0:
		shore_due[cell] = true
		if wood >= SHORE_WOOD:
			_shore(cell)
		elif randf() < COLLAPSE:
			_collapse(cell, person)
			return
		else:
			hint.emit("Na výztuhy chybí %d dřeva, horníci kopou bez nich" % SHORE_WOOD)
	person.ore = 1
	person.state = "haul_ore"
	person.target = _free_place(person, [center(cell) + Vector2(-82, 24), center(cell) + Vector2(-60, 34), center(cell) + Vector2(-98, 12)])


func _shore(cell: Vector2i) -> void:
	wood -= SHORE_WOOD
	changed.emit(wood)
	shore_due.erase(cell)
	_gain(center(cell) + Vector2(0, -60), "wood", -SHORE_WOOD)
	sound(center(cell), "hammer")
	hint.emit("Důl vyztužen")


## Zával: zahynou horníci, kteří jsou zrovna uvnitř.
func _collapse(cell: Vector2i, last: Person) -> void:
	var buried := people.filter(func(p: Person) -> bool: return p == last or (p.home == cell and p.state == "digging"))
	for person: Person in buried:
		if selected == person:
			selected = null
		group.erase(person)
		people.erase(person)
		if person == buried.back():
			died_at.emit(_mouth(cell))
		popups.append([_mouth(cell) + Vector2(randf_range(-30, 30), -40), 0.0, -1, "stone"])
	shore_due.erase(cell)
	mine_dug[cell] = 0
	for i in 3:
		air.burst("dust", _mouth(cell) + Vector2((i - 1) * 34, -20), 3.0)
	sound(center(cell), "boom")
	hint.emit("Důl se zavalil! Zahynulo horníků: %d" % buried.size())


func _go_rock(person: Person, cell: Vector2i) -> void:
	_let_go(person)
	person.tree = cell
	person.state = "to_rock"
	var at := spot(cell)
	person.target = _free_place(person, [at + Vector2(-44, 12), at + Vector2(44, 12), at + Vector2(-20, 34), at + Vector2(24, 34)])


## Po odnesení kamene zpátky ke skále, nebo k nejbližší další.
func _next_rock(person: Person) -> void:
	var cell := person.tree
	person.state = "idle"
	if _fetch(person, "hammer", func() -> void:
			person.tree = cell
			_next_rock(person)):
		return
	if not things.get(cell, "") in ROCKS:
		cell = _nearest(person, things.keys().filter(func(c: Vector2i) -> bool:
			return things[c] in ROCKS and is_seen(c) and absi(c.x - person.tree.x) <= 6 and absi(c.y - person.tree.y) <= 6))
	if cell != NONE:
		_go_rock(person, cell)
	else:
		person.tree = NONE
		hint.emit("V okolí už není kámen")


func _mined(person: Person) -> void:
	var cell := person.tree
	var quarry := _quarry(person)
	if not things.get(cell, "") in ROCKS or quarry == NONE:
		_next_rock(person)
		return
	var left: int = rocks.get(cell, ROCK_STONE) - 1
	if left <= 0:
		rocks.erase(cell)
		things.erase(cell)
		things_changed(true)
		air.burst("dust", center(cell), 2.0)
	else:
		rocks[cell] = left
		things_changed()
	person.ore = 1
	person.state = "haul"
	person.drop = quarry
	person.target = _free_place(person, [center(quarry) + Vector2(-82, 24), center(quarry) + Vector2(-60, 34), center(quarry) + Vector2(-98, 12)])


# --- Řemeslníci ---

## Kdo v domě pracuje (lesník, řezbář, kameník), null = nikdo.
func _worker_at(cell: Vector2i) -> Person:
	for person in people:
		if person.home == cell and person.art in STAY and person.art != "miner":
			return person
	return null


## Řezbář a kameník: když je co dělat, stojí u svého domu a pracují.
func _craftsman_think(person: Person) -> void:
	var busy: bool = carving.has(person.home) if person.art == "carver" else _is_quarry(person.home) and raw.get(person.home, 0) > 0
	if not busy:
		# Řezbář bez práce si jde sednout do houpacího křesla před dílnou.
		var seat := center(person.home) + Vector2(64, 76)
		if person.art == "carver" and person.pos.distance_to(seat) > 4.0:
			person.state = "to_home"
			person.target = seat
		elif person.art == "carver":
			person.look = 1.0
		return
	var bench := center(person.home) + (Vector2(64, 46) if person.art == "carver" else Vector2(-46, 52))
	if person.pos.distance_to(bench) > 4.0:
		person.state = "to_home"
		person.target = bench
		return
	person.look = 1.0 if person.art == "carver" else -1.0
	person.state = "carving" if person.art == "carver" else "dressing"
	person.timer = DRESS_TIME


func _crafts(delta: float) -> void:
	for item: Dictionary in scrap:
		var carver := _worker_at(item["cell"])
		if carver == null or carver.art != "carver" or carver.state != "idle" or carving.has(item["cell"]):
			item["wait"] = 0.0
			continue
		item["wait"] += delta
		if item["wait"] < SCRAP_WAIT:
			continue
		var bench := center(item["cell"]) + Vector2(64, 46)
		if carver.pos.distance_to(bench) > 4.0:
			carver.state = "to_home"
			carver.target = bench
		else:
			carver.look = 1.0
			carver.state = "dismantling"
			carver.timer = DISMANTLE_TIME
	for cell: Vector2i in carving.keys():
		var shop: Dictionary = carving[cell]
		var man := _worker_at(cell)
		if man == null or man.state != "carving":
			continue
		shop["left"] -= delta
		if shop["left"] > 0.0:
			continue
		var tool: String = shop["queue"].pop_front()
		made.append([man.pos, tool, 0.0])
		sound(man.pos, "made")
		stock[tool] = stock.get(tool, 0) + int(CARVE[tool].get("makes", 1))
		air.burst("chips", center(cell) + Vector2(80, 20), 1.0)
		hint.emit("Řezbář vyrobil: %s" % CARVE[tool]["name"])
		if shop["queue"].is_empty():
			carving.erase(cell)
		else:
			shop["left"] = CARVE_TIME


## Kolik celých kusů surovin je potřeba (půlky se schovávají na ponku). Vrací prázdné, když není dost.
func _price_of(tool: String) -> Dictionary:
	var have := {"wood": wood, "stone": stone, "branch": branches, "food": larder, "hide": hides}
	var whole: Dictionary = {}
	for kind: String in CARVE[tool]["cost"]:
		var halves: int = CARVE[tool]["cost"][kind] - offcut[kind]
		var need := maxi(ceili(halves / 2.0), 0)
		if have[kind] < need:
			return {}
		whole[kind] = need
	return whole


func order(tool: String) -> void:
	if buildings.get(picked, "") != "carver" or demolish.has(picked):
		return
	if _worker_at(picked) == null:
		hint.emit("Nejdřív pošli do domu řezbáře (ťukni na muže a pak sem)")
		return
	if carving.get(picked, {}).get("queue", []).size() >= CARVE_MAX:
		hint.emit("Fronta je plná")
		return
	if CARVE[tool].has("once") and (stock.get(tool, 0) > 0 or carving.values().any(func(c: Dictionary) -> bool: return tool in c["queue"])):
		hint.emit("%s: stačí jednou" % CARVE[tool]["name"])
		return
	var price := _price_of(tool)
	if price.is_empty():
		var words := {"wood": "dřevo", "stone": "kámen", "branch": "větev", "food": "jídlo", "hide": "kůže"}
		var parts: Array = []
		for kind: String in CARVE[tool]["cost"]:
			parts.append("%s %s" % ["½" if CARVE[tool]["cost"][kind] == 1 else str(CARVE[tool]["cost"][kind] / 2), words[kind]])
		hint.emit("%s: potřeba %s" % [CARVE[tool]["name"], " + ".join(parts)])
		return
	for kind: String in CARVE[tool]["cost"]:
		offcut[kind] = offcut[kind] + price[kind] * 2 - CARVE[tool]["cost"][kind]
	wood -= price.get("wood", 0)
	stone -= price.get("stone", 0)
	branches -= price.get("branch", 0)
	larder -= price.get("food", 0)
	hides -= price.get("hide", 0)
	hides_changed.emit(hides)
	changed.emit(wood)
	stone_changed.emit(stone)
	branches_changed.emit(branches)
	larder_changed.emit(larder)
	if not carving.has(picked):
		carving[picked] = {"queue": [], "left": CARVE_TIME}
	carving[picked]["queue"].append(tool)
	hint.emit("%s: %s" % [CARVE[tool]["name"], CARVE[tool]["info"]])


## Ťuknutí na věc ve frontě: zruší ji a suroviny se vrátí.
func unorder(index: int) -> void:
	if not carving.has(picked) or index < 0 or index >= carving[picked]["queue"].size():
		return
	var queue: Array = carving[picked]["queue"]
	var cost: Dictionary = CARVE[queue[index]]["cost"]
	queue.remove_at(index)
	if index == 0:
		carving[picked]["left"] = CARVE_TIME
	if queue.is_empty():
		carving.erase(picked)
	wood += cost.get("wood", 0) / 2
	stone += cost.get("stone", 0) / 2
	branches += cost.get("branch", 0) / 2
	hides += cost.get("hide", 0) / 2
	hides_changed.emit(hides)
	changed.emit(wood)
	stone_changed.emit(stone)
	branches_changed.emit(branches)


# --- Mapa osady ---

func map_go(point: Vector2) -> void:
	_glide = Vector2.ZERO
	_scroll_to(VIEW / 2.0 - point * scale.x)


func map_pick(person: Person) -> void:
	if placing != "":
		cancel_build()
	_pick_building(NONE)
	group.clear()
	if not person.art in STAY and not person.state in HURT:
		selected = person
	map_go(person.pos)


# --- Práce ---

## Nechá všeho. Rozdělaný kmen se neztratí: buď už je u pily, nebo zůstane ležet tam, kde ho pustil.
func _let_go(person: Person, keep_load: bool = false) -> void:
	if person.state in ["to_tool", "taking"]:
		# Nástroj si nevzal, vrátí se na skládek.
		stock[person.want] = stock.get(person.want, 0) + 1
	person.ore = 0
	person.mode = ""
	# Nesené věci mu zůstávají (přičtou se, až je odnese). Kmen položí na zem.
	if person.state in WITH_LOG:
		_lay_log(person)
	person.state = "idle"
	person.prey = null
	person.farm = NONE
	person.tree = NONE
	person.site = NONE
	person.area = NONE


## Při téhle práci má nasbírané kameny a větve pořád u sebe.
const KEEPS_LOAD := ["idle", "walk", "to_item", "picking", "to_bush", "gather", "haul_item", "bring", "breaking", "to_branch", "to_hide", "entering", "hidden", "leaving", "fleeing", "hurt"]


## Kameny a větve z náruče spadnou na zem kolem; na skládek se tím nic nepřičte.
func _drop_load(person: Person) -> void:
	var here := Vector2i((person.pos / TILE).floor())
	for kind: String in person.load.keys():
		for i in int(person.load[kind]):
			var free := NONE
			for ring in 6:
				for y in range(-ring, ring + 1):
					for x in range(-ring, ring + 1):
						var cell := here + Vector2i(x, y)
						if free == NONE and maxi(absi(x), absi(y)) == ring and not things.has(cell) and cell_trouble(cell) == "":
							free = cell
				if free != NONE:
					break
			if free == NONE:
				return
			things[free] = "pebbles" if kind == "stone" else "stick"
			person.load[kind] = int(person.load[kind]) - 1
			air.burst("dust", spot(free), 0.6)
	person.load = {}
	things_changed()


## Začíná boj: všichni, co něco nesou v náruči, to upustí.
func drop_loads() -> void:
	for person in people:
		if not person.load.is_empty():
			_drop_load(person)


## Odloží kmen na nejbližší volné pole. Vrací false, když žádné není.
func _lay_log(person: Person) -> bool:
	var here := Vector2i((person.pos / TILE).floor())
	for ring in 8:
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var cell := here + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != ring or not _inside(cell):
					continue
				if _fallen.has(cell) and _fallen[cell]["logs"] in [1, 2, 3]:
					_fallen[cell]["logs"] += 1
					return true
				if not things.has(cell) and not buildings.has(cell) and not sites.has(cell):
					things[cell] = "fallen"
					_fallen[cell] = {"t": FALL_TIME * 2.0, "dir": 1.0, "cut": 1.0, "logs": 1, "loose": true}
					things_changed()
					return true
	return false


## Kmen je na hromadě: přibude dřevo a pila ho rozřeže.
func _store_log(person: Person) -> void:
	var pile := center(person.drop) + DROP_PILE if person.drop != NONE else person.pos
	air.burst("chips", pile + Vector2(0, -10), 0.8)
	if buildings.get(person.drop, "") == "sawmill":
		# Pila kmen nejdřív zpracuje, dřevo přibude až potom.
		milling[person.drop] = MILL_TIME
	else:
		_add_log(pile)


func _add_log(pile: Vector2) -> void:
	wood += LOG_WOOD
	changed.emit(wood)
	_gain(pile + Vector2(0, -34), "wood", LOG_WOOD)


## Na pile se ještě zpracovává, nebo tam někdo právě skládá.
func _mill_busy(cell: Vector2i, me: Person) -> bool:
	return buildings.get(cell, "") == "sawmill" and (milling.has(cell)
		or people.any(func(p: Person) -> bool: return p != me and p.state == "unload" and p.drop == cell))


func _drop_offs() -> Array:
	return buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] in DROP_OFF)


func _nearest(person: Person, cells: Array) -> Vector2i:
	var best := NONE
	var least := INF
	for cell: Vector2i in cells:
		var far := person.pos.distance_squared_to(center(cell))
		if far < least:
			least = far
			best = cell
	return best


## Muž poslaný do domu řemeslníka v něm zůstane (lesník, řezbář, kameník). V každém je jen jeden.
func _go_lodge(person: Person, cell: Vector2i) -> void:
	var role: String = ROLES[buildings[cell]]
	if _is_woman(person):
		hint.emit("%sem může být jen muž" % TITLES[role])
		return
	var there := people.filter(func(p: Person) -> bool: return p != person and p.home == cell and (p.art == role or p.state == "to_lodge"))
	var taken := there.size() >= (FORESTERS if buildings[cell] == "lodge" else 1)
	if taken and buildings[cell] == "mine" and miners_at(cell) < MINERS and not (person.home == cell and person.art in STAY):
		_go_miner(person, cell)
		return
	if taken:
		_pick_building(cell)
		selected = null
		hint.emit("%s už tu je" % TITLES[role])
		return
	_let_go(person)
	person.home = cell
	person.state = "to_lodge"
	person.target = center(cell) + Vector2(6 - 30 * mini(there.size(), 1), 26)
	hint.emit("")
	_given()


func _go_build(person: Person, cell: Vector2i) -> void:
	_let_go(person)
	person.site = cell
	person.state = "to_site"
	person.job = ""
	person.job_left = 0.0
	person.job_at = 0
	var at := center(cell)
	person.target = _free_place(person, [at + Vector2(-52, 36), at + Vector2(36, 36), at + Vector2(-18, 40), at + Vector2(66, 40), at + Vector2(-78, 42), at + Vector2(8, 46)])


func _build(person: Person, delta: float) -> void:
	if demolish.has(person.site) and sites.has(person.site):
		# Rozebírání: stavba se po krocích vrací zpátky.
		var half: float = BUILD_TIMES[sites[person.site]["kind"]] * 0.5
		sites[person.site]["progress"] -= delta * _speed(person, "hammer") / half
		if sites[person.site]["progress"] <= 0.0:
			_drop_site(person.site)
		else:
			_site_work(person, delta, WRECK_JOBS)
		return
	if demolish.has(person.site):
		demolish[person.site] += delta * _speed(person, "hammer") / (BUILD_TIMES[buildings[person.site]] * 0.5)
		if demolish[person.site] >= 1.0:
			_wrecked(person.site)
		else:
			_site_work(person, delta, WRECK_JOBS)
		return
	if not sites.has(person.site):
		person.state = "idle"
		return
	var site: Dictionary = sites[person.site]
	var time: float = BUILD_TIMES[site["kind"]]
	site["progress"] += delta * _speed(person, "hammer") / (time * (WOMAN_BUILD if _is_woman(person) else 1.0))
	if site["progress"] >= 1.0:
		_finish_site(person.site)
		return
	var steps: Array = JOBS["farm" if site["kind"] == "farm" else "house"]
	_site_work(person, delta, steps[clampi(int(site["progress"] * steps.size()), 0, steps.size() - 1)])


## Pár pohybů na místě, pak o kus dál. Pro polena si chodí na hromadu a nosí je.
func _site_work(person: Person, delta: float, plan: Array) -> void:
	var at := center(person.site)
	if person.pos != person.target:
		if _walk(person, WALK_SPEED * 0.55, delta):
			# Po příchodu se otočí ke stavbě (na hromadě k polenům).
			var face := at + PILE if person.job == "fetch" else at
			person.look = 1.0 if face.x >= person.pos.x else -1.0
		return
	person.job_left -= delta
	if person.job_left > 0.0:
		return
	if person.job == "fetch":
		person.job = "carry"
		person.target = _work_spot(person)
		return
	if person.job == "carry":
		person.job = "drop"
		person.job_left = DROP_TIME
		sound(person.pos, "log", -8.0)
		return
	person.job = plan[person.job_at % plan.size()]
	person.job_at += 1
	if person.job == "fetch":
		var pile := at + PILE
		person.target = _free_place(person, [pile + Vector2(30, 8), pile + Vector2(34, 24), pile + Vector2(8, 30), pile + Vector2(48, 14)])
		person.job_left = FETCH_TIME
	else:
		person.target = _work_spot(person)
		person.job_left = JOB_TIME[person.job]


func _work_spot(person: Person) -> Vector2:
	var at := center(person.site)
	var spots: Array = [at + Vector2(-52, 36), at + Vector2(36, 36), at + Vector2(-18, 42), at + Vector2(66, 40), at + Vector2(10, 48), at + Vector2(-64, 50)]
	spots = spots.filter(func(p: Vector2) -> bool: return p.distance_to(person.pos) > 30.0)
	spots.shuffle()
	# Místo, kam už míří nebo kde stojí druhý stavitel, se vynechá.
	var free := spots.filter(func(p: Vector2) -> bool:
		return not people.any(func(other: Person) -> bool: return other != person and other.site == person.site and other.state == "building" and other.target.distance_to(p) < 46.0))
	if not free.is_empty():
		spots = free
	return _free_place(person, spots)


func _finish_site(cell: Vector2i) -> void:
	var kind: String = sites[cell]["kind"]
	if kind == "farm" and sites[cell].get("crop", "") in CROPS:
		fields[cell] = {"crop": sites[cell]["crop"], "done": 0, "old": "", "fade": 0.0}
	sites.erase(cell)
	buildings[cell] = kind
	if picked == cell:
		_pick_building(NONE)
	fresh[cell] = 0.0
	parties[cell] = {"t": 0.0, "show": randi() % 3}
	things_changed(true)
	air.burst("land", center(cell) + Vector2(0, 14))
	sound(center(cell), "done")
	hint.emit("")
	_unlock(true)
	var builders := people.filter(func(p: Person) -> bool: return p.state in ["to_site", "building"] and p.site == cell)
	for person: Person in builders:
		_let_go(person)
	# Žena se po stavbě vrátí na volnou farmu.
	var free_women := builders.filter(_is_woman)
	match kind:
		"house":
			# Žena přijde jen z prvního domečku.
			if not people.any(_is_woman):
				free_women.append(_come_out("gatherer", "Žena", cell))
				if _free_farm() == NONE:
					hint.emit("Přišla žena. Postav farmu, ať má kde sbírat")
		"farm":
			free_women.append_array(people.filter(func(p: Person) -> bool: return _is_woman(p) and p.state == "idle" and not p in free_women))
			if not _pigs(cell) and free_women.is_empty():
				hint.emit("Na farmě sbírá jen žena")
	for woman: Person in free_women:
		if _free_farm() != NONE:
			_go_farm(woman, _free_farm())
	_work_after_build(cell, builders.filter(func(p: Person) -> bool: return not _is_woman(p) and not p.art in STAY))
	_make_way(cell)
	for person: Person in builders:
		# "walk" = jen uhýbá z cesty před hotovou budovou.
		if person in people and person.state in ["idle", "walk"] and person.mode == "" and not person.art in STAY:
			_next_site(person)


## Kdo po stavbě nemá co dělat, jde na nejbližší další staveniště (nejvýš BUILD_ROAM polí daleko).
func _next_site(person: Person) -> void:
	var near := NONE
	var best := float(BUILD_ROAM * TILE)
	for cell: Vector2i in sites:
		var far := person.pos.distance_to(center(cell))
		if not demolish.has(cell) and far <= best:
			near = cell
			best = far
	if near != NONE:
		_go_build(person, near)


## Po dostavbě jdou stavitelé v budově rovnou pracovat, pokud tam pro ně práce je.
func _work_after_build(cell: Vector2i, men: Array) -> void:
	var kind: String = buildings[cell]
	if ROLES.has(kind):
		var role: String = ROLES[kind]
		var free := men.duplicate()
		# Řemeslník je v domě jen jeden; už tam být může (důl z kamenolomu).
		if not free.is_empty() and not people.any(func(p: Person) -> bool: return p.home == cell and (p.art == role or p.state == "to_lodge")):
			_go_lodge(free.pop_front(), cell)
		if kind == "mine":
			for man: Person in free.slice(0, maxi(MINERS - miners_at(cell), 0)):
				_go_miner(man, cell)
		if not people.any(func(p: Person) -> bool: return p.home == cell):
			hint.emit("Stojí! Ťukni na muže a pak na dům, ať je z něj %s" % TITLES[role].to_lower())
	elif kind == "farm" and _pigs(cell):
		if men.is_empty():
			hint.emit("Farma se zvířaty: pošli k ní muže")
		else:
			_go_farm(men[0], cell)
	elif kind == "sawmill":
		# U pily se hned kácí.
		for man: Person in men:
			if man.tools.get("axe", 0) == 0 and stock.get("axe", 0) == 0:
				hint.emit("Nemá čím kácet: vyrob kladivo z kamene a větve")
				continue
			var tree := _tree_to_cut(man)
			if tree == NONE:
				continue
			if not _fetch(man, "axe", func() -> void:
					_go_chop(man, tree)
					man.area = tree):
				_go_chop(man, tree)
				man.area = tree


# --- Pole ---

## Stav pole: co na něm je, kolikrát už se sklízelo a prolnutí po změně.
func _field(cell: Vector2i) -> Dictionary:
	if not fields.has(cell):
		fields[cell] = {"crop": CROPS.pick_random(), "done": 0, "old": "", "fade": 0.0}
	return fields[cell]


## Další sklizeň hotová; po poslední na poli vyroste něco jiného.
func _harvested(person: Person) -> void:
	var field := _field(person.farm)
	field["done"] += 1
	if field["done"] >= HARVEST_SPOTS[field["crop"]].size():
		# Vše obrané: doroste to samé.
		field["old"] = field["crop"]
		field["done"] = 0
		field["fade"] = CROP_FADE
		var farm := person.farm
		if _fetch(person, "hoe", func() -> void:
				if buildings.get(farm, "") == "farm":
					_go_farm(person, farm)):
			# Pole mu mezitím zůstává.
			person.farm = farm
			return
	person.target = _harvest_spot(person.farm)


func _harvest_spot(cell: Vector2i) -> Vector2:
	var field := _field(cell)
	return center(cell) + HARVEST_SPOTS[field["crop"]][field["done"]]


func _farm_taken(cell: Vector2i) -> bool:
	return people.any(func(p: Person) -> bool: return p.farm == cell)


func _pigs(cell: Vector2i) -> bool:
	return _field(cell)["crop"] in HERDS


## Volné pole pro ženu (u prasat pracuje jen muž).
func _free_farm() -> Vector2i:
	for cell in buildings:
		if buildings[cell] == "farm" and not _farm_taken(cell) and not _pigs(cell):
			return cell
	return NONE


func _go_farm(person: Person, cell: Vector2i) -> void:
	_let_go(person)
	person.farm = cell
	var home := _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] in PANTRY))
	if person.basket > 0 and home != NONE:
		# Nejdřív odnese, co má v košíku, pak jde na farmu.
		person.state = "bring"
		person.target = _free_place(person, [center(home) + Vector2(4, 24), center(home) + Vector2(36, 26), center(home) + Vector2(-32, 26)])
		return
	person.state = "to_farm"
	person.target = _harvest_spot(cell)


# --- Kácení ---

func _go_chop(person: Person, cell: Vector2i) -> void:
	var area := person.area
	_let_go(person)
	person.area = area
	person.tree = cell
	person.state = "to_tree"
	# Stojí tak, aby sekera dosáhla právě na kmen.
	var at := spot(cell) + Vector2(2, CHOP_STAND.y)
	var side := CHOP_STAND.x * _chop_side(cell, person.pos.x)
	var other := CHOP_STAND.x * _chop_side(cell, at.x - side)
	person.target = _free_place(person, [at + Vector2(side, 0), at + Vector2(other, 0), at + Vector2(side, 24), at + Vector2(other, 24)].map(_on_map))


## Na které straně stromu stát, když přichází z místa x (-1 vlevo, 1 vpravo).
## Strom padá na druhou stranu a nesmí spadnout z mapy.
func _chop_side(cell: Vector2i, x: float) -> float:
	var tree := spot(cell).x
	var left := ORIGIN.x * TILE + TREE_REACH
	if tree < left or tree > (ORIGIN.x + SIZE.x) * TILE - TREE_REACH:
		return -1.0 if tree < left else 1.0
	return -1.0 if x < tree else 1.0


## Nejbližší práce, na které ještě není plno: nejdřív ležící kmeny, pak stojící stromy.
func _tree_to_cut(person: Person) -> Vector2i:
	var busy: Dictionary = {}
	for other in people:
		if other != person and other.tree != NONE and other.state in ["to_tree", "chop", "to_saw", "sawing"]:
			busy[other.tree] = busy.get(other.tree, 0) + 1
	var lying := _nearest(person, _fallen.keys().filter(func(c: Vector2i) -> bool:
		var logs: int = _fallen[c]["logs"]
		return is_seen(c) and _in_area(person, c) and busy.get(c, 0) < (2 if logs < 0 else logs)))
	if lying != NONE:
		return lying
	var trees := things.keys().filter(func(c: Vector2i) -> bool: return things[c] == "tree" and is_seen(c) and _in_area(person, c))
	if trees.is_empty() and person.area != NONE:
		# Oblast je vykácená: přestane pracovat.
		person.area = NONE
		return NONE
	var free := _nearest(person, trees.filter(func(c: Vector2i) -> bool: return not busy.has(c)))
	return free if free != NONE else _nearest(person, trees)


func _in_area(person: Person, cell: Vector2i) -> bool:
	return person.area == NONE or (absi(cell.x - person.area.x) <= AREA_REACH and absi(cell.y - person.area.y) <= AREA_REACH)


## Nejdřív dodělá rozpracovaný strom, teprve pak jde na další.
func _next_tree(person: Person) -> void:
	var tree := person.tree
	person.state = "idle"
	var area := person.area
	if _fetch(person, "axe", func() -> void:
			person.area = area
			_next_tree(person)):
		return
	if not things.get(tree, "") in ["tree", "fallen"]:
		tree = _tree_to_cut(person)
	if tree != NONE:
		_go_chop(person, tree)
	else:
		person.tree = NONE


## Strom padá na druhou stranu, než stojí dřevorubec, a ten vytáhne pilu.
func _chopped(person: Person) -> void:
	# Strom mohl mezitím porazit někdo jiný.
	if things.get(person.tree, "") != "tree":
		_next_tree(person)
		return
	var dir := -_chop_side(person.tree, person.pos.x)
	things[person.tree] = "fallen"
	_fallen[person.tree] = {"t": 0.0, "dir": dir, "cut": 0.0, "logs": -1, "loose": false}
	sound(person.pos, "fall")
	things_changed()
	_go_saw(person)


func _go_saw(person: Person) -> void:
	var dir: float = _fallen[person.tree]["dir"]
	var at := spot(person.tree)
	person.state = "to_saw"
	person.target = _free_place(person, [Vector2(_saw_stand(person.tree), at.y + SAW_STAND.y), at + Vector2(dir * 60.0, 34), at + Vector2(dir * 104.0, 36), at + Vector2(dir * 36.0, 48)])


## Kde stojí ten, kdo dělá právě rozdělaný řez.
func _saw_stand(cell: Vector2i) -> float:
	var trunk: Dictionary = _fallen[cell]
	return _on_map(spot(cell) + Vector2(trunk["dir"] * (SAW_STAND.x + SAW_STEP * mini(int(trunk["cut"] * LOGS), LOGS - 1)), 0)).x


func _saw(person: Person, delta: float) -> void:
	if not _fallen.has(person.tree):
		_next_tree(person)
		return
	var trunk: Dictionary = _fallen[person.tree]
	if trunk["logs"] > 0:
		_take_log(person)
		return
	if trunk["t"] < FALL_TIME:
		return
	var stand := _saw_stand(person.tree)
	# S pilou v osadě jde řezání rychleji.
	trunk["cut"] += delta / SAW_TIME * (1.5 if buildings.values().has("sawmill") else 1.0)
	if is_equal_approx(person.target.x, stand):
		# K dalšímu řezu popojde podél kmene.
		person.target.x = _saw_stand(person.tree)
	if trunk["cut"] >= 1.0:
		trunk["logs"] = LOGS
		branches += 1
		branches_changed.emit(branches)
		_gain(center(person.tree) + Vector2(trunk["dir"] * 110.0, -30), "branch", 1)
		_take_log(person)


func _take_log(person: Person) -> void:
	var cell := person.tree
	var trunk: Dictionary = _fallen[cell]
	trunk["logs"] -= 1
	person.state = "lift"
	person.timer = LIFT_TIME
	person.drop = _nearest(person, _drop_offs())
	if trunk["logs"] <= 0:
		_fallen.erase(cell)
		things.erase(cell)
		if not trunk["loose"]:
			stumps.append([cell, 0.0])
		things_changed()


## S kmenem na rameni k hromadě; když tam už někdo skládá, postaví se vedle.
func _carry(person: Person) -> void:
	person.state = "carry"
	var at := center(person.drop) + DROP_STAND
	person.target = _free_place(person, [at, at + Vector2(6, 26), at + Vector2(30, 12), at + Vector2(-14, 44), at + Vector2(24, 40)])


## Zvuk z osady: jen když je vidět, a jen z toho, co je na obrazovce (nebo kousek vedle).
func sound(at: Vector2, name_: String, volume: float = 0.0) -> void:
	if visible and view_rect().grow(150.0).has_point(at):
		Zvuk.play(name_, volume)


## Vyskočí "+N" na místě i nahoře u počítadla.
func _gain(at: Vector2, kind: String, amount: int) -> void:
	popups.append([at, 0.0, amount, kind])
	gained.emit(kind, amount)
	sound(at, {"wood": "log", "food": "food", "branch": "rustle", "stone": "log", "hide": "food"}[kind])


# --- Lesník ---

func _can_plant(cell: Vector2i) -> bool:
	if not bounds().grow(-1).has_point(cell) or things.has(cell):
		return false
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if things.get(cell + side, "") in ["tree", "sapling", "fallen"]:
			return false
	# Vyrostlý strom nesmí zakrýt skálu, keř ani zvěř nad sebou.
	for y in [1, 2]:
		if things.get(cell - Vector2i(0, y), "") in ["rock", "redrock", "ore", "berry"]:
			return false
	# Kolem staveb zůstává volno.
	for taken: Dictionary in [buildings, sites]:
		for other: Vector2i in taken:
			if absi(other.x - cell.x) <= 2 and cell.y - other.y >= -2 and cell.y - other.y <= 3:
				return false
	return true


func _plant_spot(middle: Vector2i) -> Vector2i:
	var spots: Array = []
	for x in range(-AREA_REACH, AREA_REACH + 1):
		for y in range(-AREA_REACH, AREA_REACH + 1):
			var cell := middle + Vector2i(x, y)
			if _can_plant(cell) and not people.any(func(p: Person) -> bool: return p.art == "forester" and p.state in ["to_plant", "planting"] and p.tree == cell):
				spots.append(cell)
	return spots.pick_random() if not spots.is_empty() else NONE


## Kam lesník dochází: ke dveřím hájovny.
func _lodge_door(person: Person) -> Vector2:
	return center(person.home) + Vector2(6, 26)


## Pro kbelík do hájovny a pak zalít stromek na daném poli.
func _go_water(person: Person, cell: Vector2i) -> void:
	person.tree = cell
	person.state = "to_bucket"
	person.target = _lodge_door(person)


## Obchůzka: dojde ke stromu ve své oblasti a chvíli se o něj stará.
func _go_check(person: Person, middle: Vector2i) -> void:
	var trees := things.keys().filter(func(c: Vector2i) -> bool:
		return things[c] == "tree" and is_seen(c) and absi(c.x - middle.x) <= AREA_REACH and absi(c.y - middle.y) <= AREA_REACH)
	person.state = "to_tend"
	if trees.is_empty():
		person.tree = NONE
		person.target = ways().open_place(center(person.home) + Vector2(randf_range(-150, 150), randf_range(80, 160)), person.pos)
	else:
		person.tree = trees.pick_random()
		person.target = spot(person.tree) + Vector2(-34, 8)


func _go_window(person: Person) -> void:
	person.state = "to_window"
	person.target = _lodge_door(person)


## Lesník pořád něco dělá: sází, zalévá, nebo kouká z okna hájovny.
func _forester_think(person: Person, delta: float) -> void:
	person.timer -= delta
	if person.timer > 0.0:
		return
	if person.area == NONE:
		person.area = person.home
	var middle := person.area
	var near := _saplings.keys().filter(func(c: Vector2i) -> bool: return absi(c.x - middle.x) <= AREA_REACH and absi(c.y - middle.y) <= AREA_REACH)
	for cell: Vector2i in near:
		if not _saplings[cell]["tended"] and not people.any(func(p: Person) -> bool: return p != person and p.art == "forester" and p.tree == cell):
			_go_water(person, cell)
			return
	var mates := people.filter(func(p: Person) -> bool: return p.art == "forester" and p.home == person.home).size()
	if near.size() < SAPLING_MAX * maxi(mates, 1):
		var place := _plant_spot(middle)
		if place != NONE:
			person.tree = place
			person.state = "to_plant"
			person.target = spot(place) + Vector2(-34, 8)
			return
	# Všechno zasazené a zalité: zalévá, kouká z okna, nebo obchází stromy. Z okna nikdy dvakrát po sobě.
	if not near.is_empty() and randf() < 0.5:
		person.rested = false
		_go_water(person, near.pick_random())
	elif not person.rested:
		_go_window(person)
	else:
		person.rested = false
		_go_check(person, middle)


func _forest(delta: float) -> void:
	for cell: Vector2i in _fallen:
		var trunk: Dictionary = _fallen[cell]
		if trunk["t"] < FALL_TIME and trunk["t"] + delta >= FALL_TIME:
			# Koruna dopadla: listí a prach.
			var crown := spot(cell) + Vector2(trunk["dir"] * 90.0, -6)
			air.burst("leaves", crown, 2.4)
			air.burst("dust", crown, 2.0)
		trunk["t"] += delta
	for cell: Vector2i in _saplings.keys():
		var sapling: Dictionary = _saplings[cell]
		sapling["grow"] += delta / GROW_TIME * (2.0 if sapling["tended"] else 1.0)
		if sapling["grow"] >= 1.0:
			_saplings.erase(cell)
			things[cell] = "tree"
			things_changed(true)
	if stumps.is_empty():
		return
	for stump in stumps:
		stump[1] += delta
	stumps = stumps.filter(func(st: Array) -> bool: return st[1] < 25.0 and not things.has(st[0]) and not buildings.has(st[0]) and not sites.has(st[0]))


# --- Zvířata ---

func _add_beast(kind: String, at: Vector2) -> Zvirata.Beast:
	var beast := Zvirata.Beast.new()
	beast.kind = kind
	beast.pos = at
	beast.home = at
	beast.target = at
	beast.timer = randf() * 5.0
	beast.look = 1.0 if randf() < 0.5 else -1.0
	beasts.append(beast)
	return beast


func species(beast: Zvirata.Beast) -> Dictionary:
	return Zvirata.SPECIES[beast.kind]


func _sight_of(beast: Zvirata.Beast) -> float:
	return species(beast)["sight"] * _level()["sight"] * TILE


func hunters(beast: Zvirata.Beast) -> Array:
	return people.filter(func(p: Person) -> bool: return p.prey == beast and p.state in HUNTING)


## Lovec vyrazí na zvíře hned, nečeká na ostatní.
func _go_hunt(person: Person, beast: Zvirata.Beast) -> void:
	_let_go(person)
	person.prey = beast
	person.state = "charge"
	person.timer = 0.0
	person.target = beast.pos


func _hunt(person: Person, delta: float) -> void:
	var beast := person.prey
	if beast == null or not beast in beasts:
		person.state = "idle"
		person.prey = null
		return
	person.timer -= delta
	if person.state != "charge":
		person.look = signf(beast.pos.x - person.pos.x) if absf(beast.pos.x - person.pos.x) > 1.0 else person.look
		return
	if person.pos.distance_to(beast.pos) < (BOW_RANGE if person.tools.get("bow", 0) > 0 else 0.8) * TILE:
		person.state = "fight"
		if beast.state != "held":
			beast.state = "held"
			beast.timer = 0.0
			# Kolik zvíře vydrží (hráči se to neříká).
			beast.hp = species(beast)["need"] * 5.0
			_voice(beast)
		return
	if person.timer <= 0.0:
		person.timer = 0.4
		person.target = beast.pos + (person.pos - beast.pos).normalized() * 0.5 * TILE
	_walk(person, WALK_SPEED * 1.35, delta)


## Jak silný je lovec: holé ruce 1, lepší zbraň víc.
func _power(person: Person) -> float:
	var best := 1.0
	for tool: String in POWER:
		if person.tools.get(tool, 0) > 0:
			best = maxf(best, POWER[tool])
	return best


## Souboj: lovci ubírají zvířeti sílu a zvíře po někom z nich jde. Čím víc a lépe vyzbrojených, tím bezpečnější.
func _held(beast: Zvirata.Beast, delta: float) -> void:
	var fighting := people.filter(func(p: Person) -> bool: return p.prey == beast and p.state == "fight")
	if fighting.is_empty():
		beast.state = "roam"
		return
	var info := species(beast)
	var power := 0.0
	for person: Person in fighting:
		power += _power(person)
	beast.look = signf(fighting[0].pos.x - beast.pos.x)
	if int(beast.timer * 2.5) != int((beast.timer + delta) * 2.5):
		air.burst("dust", beast.pos, 0.8)
		air.burst("blood", beast.pos + Vector2(0, -30), 0.6)
		sound(beast.pos, "hit", -4.0)
	beast.timer += delta
	beast.hp -= power * delta
	if beast.hp <= 0.0:
		_killed(beast)
		return
	if int(beast.timer / 1.4) == int((beast.timer - delta) / 1.4):
		return
	var victim: Person = fighting.pick_random()
	# Lovci neodbíhají, ran je tedy víc: každá je proto méně pravděpodobná.
	var chance := clampf(0.11 * info["need"] / power, 0.02, 0.4)
	chance *= {"attack": 1.0, "defend": 0.85, "flee": 0.12}[info["mode"]]
	# Lučištník střílí zpovzdálí, na toho dosáhne jen zřídka.
	if victim.tools.get("bow", 0) > 0:
		chance *= 0.35
	if randf() < chance:
		_maul(victim, beast)


func _killed(beast: Zvirata.Beast) -> void:
	for person: Person in people.filter(func(p: Person) -> bool: return p.prey == beast):
		_let_go(person)
	beasts.erase(beast)
	dead.append({"art": beast.kind, "at": beast.pos, "t": 0.0, "look": beast.look, "beast": true})
	air.burst("blood", beast.pos + Vector2(0, -30), 1.6)
	var meat: int = species(beast)["meat"]
	larder += meat
	larder_changed.emit(larder)
	air.burst("dust", beast.pos, 2.0)
	_gain(beast.pos + Vector2(0, -50), "food", meat)
	hint.emit("%s uloven: +%d jídla" % [species(beast)["name"], meat])


func start_research(what: String) -> void:
	if buildings.get(picked, "") != "library" or demolish.has(picked) or researched.has(what) or not found.has(RESEARCH[what]["need"]):
		return
	if not research.is_empty():
		hint.emit("Knihovna už něco zkoumá")
		return
	var price: Dictionary = RESEARCH[what]["cost"]
	var have := {"wood": wood, "stone": stone, "branch": branches, "food": larder}
	var words := {"wood": "dřeva", "stone": "kamenů", "branch": "větví", "food": "jídla"}
	var missing: Array = []
	for kind: String in price:
		if have[kind] < price[kind]:
			missing.append("%d %s" % [price[kind], words[kind]])
	if not missing.is_empty():
		hint.emit("%s: potřeba %s" % [RESEARCH[what]["name"], " a ".join(missing)])
		return
	wood -= price.get("wood", 0)
	stone -= price.get("stone", 0)
	branches -= price.get("branch", 0)
	larder -= price.get("food", 0)
	changed.emit(wood)
	stone_changed.emit(stone)
	branches_changed.emit(branches)
	larder_changed.emit(larder)
	research = {"what": what, "left": float(RESEARCH[what]["time"])}
	sound(center(picked), "build")


var _rare_in := 0.0


func _tick_library(delta: float) -> void:
	if not research.is_empty() and buildings.values().has("library"):
		research["left"] -= delta
		if research["left"] <= 0.0:
			var what: String = research["what"]
			researched[what] = true
			research = {}
			hint.emit("Vyzkoumáno: %s, platí v obraně" % RESEARCH[what]["name"].to_lower())
			Zvuk.play("made")
	# Hledá se jen občas: velký nový kraj má tisíce polí.
	_rare_in -= delta
	if _rare_in <= 0.0:
		_rare_in = 1.0
		_place_rare()
	var told := "%s|%s|%s|%d" % [found.keys(), researched.keys(), research.get("what", ""), ceili(research.get("left", 0.0))]
	if told != _told_library:
		_told_library = told
		library_changed.emit(found, researched, research)


## Nový kus mapy: které vzácné suroviny se v něm objeví. Všechny tři naráz jen výjimečně.
func _roll_rare(strip: Rect2i) -> void:
	var here := 0
	for res: String in RARE:
		if found.has(res) or rare_waiting.any(func(w: Dictionary) -> bool: return w["res"] == res):
			continue
		var count: int = rare_misses.get(res, 0) + 1
		var sure: bool = count >= RARE[res][1] and here < 2
		if sure or randf() < RARE[res][0] * [1.0, 0.25, 0.05][mini(here, 2)]:
			rare_waiting.append({"res": res, "rect": [strip.position.x, strip.position.y, strip.size.x, strip.size.y]})
			rare_misses.erase(res)
			here += 1
		else:
			rare_misses[res] = count


## Surovina se položí až do části, kterou už někdo objevil, takže ji nejde minout.
func _place_rare() -> void:
	for wait: Dictionary in rare_waiting.duplicate():
		var r: Array = wait["rect"]
		var open: Array = []
		for y in range(int(r[1]) + 1, int(r[1] + r[3]) - 1):
			for x in range(int(r[0]) + 1, int(r[0] + r[2]) - 1):
				var c := Vector2i(x, y)
				if is_seen(c) and not things.has(c) and not things.has(c + Vector2i.LEFT) and not things.has(c + Vector2i.RIGHT) \
						and not _near_built(c):
					open.append(c)
		if open.size() < 12:
			continue
		var res: String = wait["res"]
		things[open.pick_random()] = res
		rare_waiting.erase(wait)
		found[res] = true
		land_version += 1
		things_changed(true)
		hint.emit("Nález: %s! Postav knihovnu a vyzkoumej to" % RARE_NAMES[res].to_lower() if not buildings.values().has("library") \
				else "Nález: %s! Knihovna má nový výzkum" % RARE_NAMES[res].to_lower())
		Zvuk.play("made")


func _tick_dead(delta: float) -> void:
	for d: Dictionary in dead:
		var before: float = d["t"]
		d["t"] = before + delta
		if before < STRUGGLE and int(before / 0.3) != int((before + delta) / 0.3):
			air.burst("blood", d["at"] + Vector2(randf_range(-14, 14), -34), 1.0 if d["beast"] else 1.2)
			sound(d["at"], "hit", -5.0)
		if before < STRUGGLE and before + delta >= STRUGGLE:
			air.burst("dust", d["at"], 1.2)
	dead = dead.filter(func(d: Dictionary) -> bool: return d["t"] < DEAD_TIME)


## Zvíře někoho dostalo: zraní ho, na vyšší obtížnost i zabije. Posledního muže ani ženu nikdy.
func _maul(person: Person, beast: Zvirata.Beast) -> void:
	var who: String = species(beast)["name"]
	air.burst("blood", person.pos + Vector2(0, -36), 1.4)
	_voice(beast, 2.0)
	sound(person.pos, "swipe")
	sound(person.pos, "alarm")
	beast.bite = STRUGGLE
	beast.bite_at = person.pos
	beast.look = signf(person.pos.x - beast.pos.x) if absf(person.pos.x - beast.pos.x) > 1.0 else beast.look
	if randf() < _level()["kill"]:
		dead.append({"art": "gatherer" if _is_woman(person) else "worker", "at": person.pos, "t": 0.0, "look": person.look, "beast": false})
		if selected == person:
			selected = null
		_let_go(person)
		group.erase(person)
		people.erase(person)
		hint.emit("%s zabil člověka!" % who)
		died_at.emit(center(Vector2i((person.pos / TILE).floor())))
		return
	# Zraněný dělá dál, co dělal: bojuje, dokud hráč nedá jiný povel.
	hint.emit("%s zranil člověka!" % who)


func _step(beast: Zvirata.Beast, toward: Vector2, speed: float, delta: float) -> void:
	if beast.pos.distance_to(toward) < 2.0:
		return
	var grid := ways()
	var goal: Vector2 = grid.open_place(_on_map(toward), beast.pos)
	if not beast.way.is_empty() and (beast.way_to.distance_to(goal) > TILE or beast.way_age != _walls):
		beast.way = PackedVector2Array()
	if beast.way.is_empty() and not grid.clear(beast.pos, goal):
		beast.way = grid.path(beast.pos, goal)
		beast.way_to = goal
		beast.way_age = _walls
	while not beast.way.is_empty() and beast.pos.distance_to(beast.way[0]) < 2.0:
		beast.way.remove_at(0)
	var aim: Vector2 = goal if beast.way.is_empty() else beast.way[0]
	var next := _on_map(beast.pos + (aim - beast.pos).limit_length(speed * TILE * delta))
	# Nikam to nejde (třeba je cíl zavřený): zvíře si vybere jiný.
	if next.distance_to(beast.pos) < 0.01 or (grid.solid(next) and not grid.solid(beast.pos) and beast.way.is_empty()):
		beast.way = PackedVector2Array()
		beast.target = beast.pos
		return
	if absf(next.x - beast.pos.x) > 0.3:
		beast.look = signf(next.x - beast.pos.x)
	beast.pos = next
	beast.moving = true


## Koho zvíře vidí. Zranění už ho nezajímají.
func _spotted(beast: Zvirata.Beast, reach: float) -> Person:
	var best: Person = null
	var least := reach
	for person in people:
		if person.state in HURT or person.state in HIDDEN or person.state == "digging" or person.born > 0.0:
			continue
		var far := person.pos.distance_to(beast.pos)
		if far < least and (species(beast)["mode"] == "flee" or person.pos.distance_to(center(camp)) > SAFE):
			least = far
			best = person
	return best


## Jak které zvíře křičí; ostatní jsou zticha.
const VOICE := {"vlk": "wolf", "divocak": "boar", "medved": "bear", "ledni_medved": "bear", "tygr": "roar", "lev": "roar",
	"slon": "mammoth", "bizon": "hippo", "pizmon": "hippo", "krokodyl": "hippo", "had": "hiss", "kun": "neigh",
	"jelen": "bellow", "sob": "bellow", "los": "bellow"}

## Za jak dlouho se některé zvíře ozve samo.
var _call := 3.0


func _voice(beast: Zvirata.Beast, volume: float = 0.0) -> void:
	if VOICE.has(beast.kind):
		sound(beast.pos, VOICE[beast.kind], volume)


## Občas se ozve některé ze zvířat, která jsou zrovna vidět.
func _calls(delta: float) -> void:
	_call -= delta
	if _call > 0.0 or not visible:
		return
	_call = randf_range(4.0, 9.0)
	var view := view_rect()
	var near := beasts.filter(func(b: Zvirata.Beast) -> bool: return VOICE.has(b.kind) and view.has_point(b.pos))
	if not near.is_empty():
		_voice(near.pick_random(), -7.0)


func _beast(beast: Zvirata.Beast, delta: float) -> void:
	beast.moving = false
	beast.bite = maxf(beast.bite - delta, 0.0)
	if beast.state == "held":
		_held(beast, delta)
		return
	if beast.bite > 0.0:
		# Ještě trhá oběť, nikam nejde.
		if int(beast.bite / 0.35) != int((beast.bite + delta) / 0.35):
			air.burst("blood", beast.bite_at + Vector2(0, -30), 0.8)
		return
	var info := species(beast)
	var mode: String = info["mode"]
	var speed: float = info["speed"]
	if beast.state == "roam":
		var close := _spotted(beast, _sight_of(beast) if mode != "defend" else DEFEND_REACH)
		if close != null:
			if mode == "flee":
				if beast.breath > 0.0:
					beast.state = "flee"
					beast.victim = close
			else:
				beast.state = "attack"
				beast.victim = close
	match beast.state:
		"roam", "cool":
			beast.timer -= delta
			beast.breath = minf(beast.breath + delta * 0.5, 3.0)
			if beast.pos.distance_to(beast.target) < 4.0:
				if beast.timer <= 0.0:
					if beast.state == "cool":
						beast.state = "roam"
					beast.timer = randf_range(3.0, 9.0)
					beast.target = _on_map(beast.home + Vector2(randf_range(-3, 3), randf_range(-2, 2)) * TILE)
			else:
				_step(beast, beast.target, speed * 0.35, delta)
		"flee":
			var from := _spotted(beast, _sight_of(beast) * 1.4)
			beast.breath -= delta
			if from == null or beast.breath <= 0.0:
				beast.state = "tired"
				beast.timer = 4.0
				return
			_step(beast, beast.pos + (beast.pos - from.pos).normalized() * 2.0 * TILE, speed, delta)
		"tired":
			beast.timer -= delta
			if beast.timer <= 0.0:
				beast.breath = 3.0
				beast.state = "roam"
				beast.home = beast.pos
				beast.target = beast.pos
		"attack":
			var victim := beast.victim as Person
			if victim == null or not victim in people or victim.state in HURT or victim.state in HIDDEN or victim.pos.distance_to(center(camp)) <= SAFE \
					or victim.pos.distance_to(beast.pos) > _sight_of(beast) * 2.0 + TILE or beast.pos.distance_to(beast.home) > 10.0 * TILE:
				beast.state = "cool"
				beast.timer = 6.0
				beast.target = beast.home
				return
			_step(beast, victim.pos, speed, delta)
			if beast.pos.distance_to(victim.pos) < 0.6 * TILE:
				_maul(victim, beast)
				beast.state = "cool"
				beast.timer = 8.0
				beast.target = beast.home


func _beast_at(point: Vector2) -> Zvirata.Beast:
	var best: Zvirata.Beast = null
	for beast in beasts:
		var size: float = Zvirata.SIZE[beast.kind]
		if Rect2(beast.pos - Vector2(size * 0.45, size * 0.65), Vector2(size * 0.9, size * 0.85)).has_point(point) \
				and is_seen(Vector2i((beast.pos / TILE).floor())) and (best == null or beast.pos.y > best.pos.y):
			best = beast
	return best


# --- Keře ---

func bush_left(cell: Vector2i) -> int:
	return BUSH_PICKS - int(bushes.get(cell, {}).get("done", 0))


func _go_bush(person: Person, cell: Vector2i) -> void:
	_let_go(person)
	person.tree = cell
	person.state = "to_bush"
	var at := spot(cell)
	person.target = _free_place(person, [at + Vector2(-27, 8), at + Vector2(27, 8), at + Vector2(-20, 24), at + Vector2(20, 24)])


## Nejbližší keř s plody kolem místa "around", na kterém nikdo jiný nesbírá.
func _free_bush(person: Person, around: Vector2i, reach: int) -> Vector2i:
	return _nearest(person, things.keys().filter(func(c: Vector2i) -> bool:
		return things[c] == "berry" and is_seen(c) and bush_left(c) > 0 and (reach == 0 or (absi(c.x - around.x) <= reach and absi(c.y - around.y) <= reach)) \
			and not people.any(func(p: Person) -> bool: return p != person and p.tree == c and p.state in ["to_bush", "gather"])))


func _next_bush(person: Person, around: Vector2i) -> void:
	person.state = "idle"
	var bush := _free_bush(person, around, 6)
	if bush != NONE:
		_go_bush(person, bush)
	else:
		person.tree = NONE
		hint.emit("V okolí už nejsou plody")


func _deliver(person: Person) -> void:
	if person.basket <= 0:
		return
	var amount := person.basket
	person.basket = 0
	larder += amount
	larder_changed.emit(larder)
	_gain(person.pos + Vector2(0, -90), "food", amount)


# --- Čas ---

func _process(delta: float) -> void:
	_clock += delta
	mark_left = maxf(mark_left - delta * 2.5, 0.0)
	for item: Array in made:
		item[2] += delta
	made = made.filter(func(item: Array) -> bool: return item[2] < MADE_TIME)
	# Podržený prst bez posunu začne obkružovat.
	if _pressed and not _dragged and not _lassoing and placing == "" and not _drag_ghost:
		_press_clock += delta
		if _press_clock >= HOLD_TIME and flag_from == NONE and _explain(_press_local):
			# Vysvětlení místo ťuknutí i obkružování.
			_dragged = true
		elif _press_clock >= HOLD_TIME:
			_lassoing = true
			lasso = PackedVector2Array([_press_local])
			sound(_press_local, "tap")
	for field: Dictionary in fields.values():
		field["fade"] = maxf(field["fade"] - delta, 0.0)
	_tick_dead(delta)
	_tick_library(delta)
	for person in people.duplicate():
		if person.born > 0.0:
			person.born = maxf(person.born - delta, 0.0)
			if person.born > 1.0:
				continue
		_update(person, delta)
	for beast: Zvirata.Beast in beasts.duplicate():
		if beast.state == "roam" and not people.any(func(p: Person) -> bool: return absf(p.pos.x - beast.pos.x) < AWAKE and absf(p.pos.y - beast.pos.y) < AWAKE):
			continue
		_beast(beast, delta)
	_calls(delta)
	for cell: Vector2i in bushes.keys():
		bushes[cell]["t"] += delta
		if bushes[cell]["t"] >= BUSH_REGROW:
			bushes.erase(cell)
			things_changed()
	_crafts(delta)
	_restock(delta)
	for cell: Vector2i in parties.keys():
		parties[cell]["t"] += delta
		if parties[cell]["t"] > PARTY:
			parties.erase(cell)
	_see_in -= delta
	if _see_in <= 0.0:
		_see_in = 0.15
		_see()
	_train(delta)
	_forest(delta)
	for cell: Vector2i in fresh.keys():
		fresh[cell] += delta
		if fresh[cell] > 1.0:
			fresh.erase(cell)
	for cell: Vector2i in milling.keys():
		milling[cell] -= delta
		if milling[cell] <= 0.0:
			milling.erase(cell)
			_add_log(center(cell) + DROP_PILE)
	if not popups.is_empty():
		for popup in popups:
			popup[1] += delta
		popups = popups.filter(func(p: Array) -> bool: return p[1] < 1.6)
	_tell()
	if visible and not _pressed and _glide != Vector2.ZERO:
		# Dojezd mapy nezávisí na rychlosti hry.
		var real := delta / Engine.time_scale
		_scroll_to(position + _glide * real)
		_glide *= pow(0.015, real)
		if _glide.length() < 12.0:
			_glide = Vector2.ZERO


## Rozhraní se dozví jen o změnách.
func _tell() -> void:
	var now := [placing != "", placing != "" and ghost != NONE and _room_for(ghost)]
	if now != _told_placing:
		_told_placing = now
		placing_changed.emit(now[0], now[1])
	if not group.is_empty() and (selected == null or not group.has(selected)):
		group.clear()
	var free := func(p: Person) -> bool: return p in people and not p.state in HURT and not p.state in HIDDEN and p.state != "digging" and not p.art in STAY
	group = group.filter(free)
	if selected != null and not free.call(selected):
		selected = group[0] if not group.is_empty() else null
	if lasso_ready and not visible:
		set_lasso(false)
	var who := "" if selected == null else ("woman" if _is_woman(selected) else "man")
	if _grouped():
		# Smíšená skupina ukáže povely pro muže i ženy.
		var women := group.filter(func(p: Person) -> bool: return _is_woman(p)).size()
		who = "woman" if women == group.size() else "man" if women == 0 else "man:woman"
	if selected != null:
		# Kterou první výrobu ještě potřebuje.
		for what: String in CRAFT:
			# Muži kladivo i kácí, proto se nabídne i tomu, kdo má na stavbu, ale na strom ne.
			var tool_: String = CRAFT[what]["tool"]
			var no_build: bool = selected.tools.get(tool_, 0) == 0 and stock.get(tool_, 0) == 0
			var no_chop: bool = not _is_woman(selected) and selected.tools.get("axe", 0) == 0 and stock.get("axe", 0) == 0
			if no_build or no_chop:
				who += ":" + what
	var queue: Array = carving.get(picked, {}).get("queue", [])
	var shop := "%s|%s" % [stock, queue]
	if shop != _told_carver:
		_told_carver = shop
		carver_changed.emit(stock, queue)
	if not queue.is_empty():
		carving_progress.emit(clampf(1.0 - float(carving[picked]["left"]) / CARVE_TIME, 0.0, 1.0))
	if who != _told_person:
		_told_person = who
		person_changed.emit(who)
	var inside := hiding(picked, true) if buildings.get(picked, "") == "house" else 0
	if inside != _told_inside:
		_told_inside = inside
		inside_changed.emit(inside)
	var waiting := queue_of(picked)
	if waiting != _told_queue:
		_told_queue = waiting.duplicate()
		queue_changed.emit(_told_queue)
	var count := [people.size(), people.filter(func(p: Person) -> bool: return p.state == "idle" and p.mode == "" and not p.art in STAY).size(), people_max()]
	if count != _told_people:
		_told_people = count
		people_changed.emit(count[0], count[1], count[2])
	var part := recruit_part()
	if absf(part - _told_recruit) > 0.004:
		_told_recruit = part
		recruiting.emit(part)


func recruit_part() -> float:
	var best := -1.0
	var soonest := INF
	for cell: Vector2i in training:
		if not RECRUIT.has(buildings.get(cell, "")):
			continue
		var left: float = training[cell]["left"]
		if left < soonest:
			soonest = left
			best = clampf(1.0 - left / RECRUIT[buildings[cell]]["time"], 0.0, 1.0)
	return best


func _update(person: Person, delta: float) -> void:
	# Práce, na kterou potřebuje ruce: nasbírané nejdřív upustí.
	if not person.load.is_empty() and not person.state in KEEPS_LOAD:
		_drop_load(person)
	# Košík se vyndá a zandá za pohybu.
	var basket_out := person.basket > 0 or person.state in ["to_bush", "gather", "bring"]
	person.bag = move_toward(person.bag, 1.0 if basket_out else 0.0, delta * 2.2)
	person.climb = maxf(person.climb - delta, 0.0)
	if person.facing != person.look:
		person.facing = move_toward(person.facing, person.look, delta * 12.0)
	if _changing(person, delta):
		return
	if person.state == "to_saw" and _fallen.has(person.tree) and _fallen[person.tree]["t"] < FALL_TIME:
		# Počká stranou, až strom dopadne.
		return
	if person.state in HIDDEN:
		if person.state != "hidden":
			person.timer -= delta
			if person.timer <= 0.0:
				if person.state == "entering":
					person.state = "hidden"
				else:
					person.state = "idle"
					person.pos = entry_point(person.home, "house")
					person.target = person.pos
					person.home = NONE
		return
	if person.state in HUNTING:
		_hunt(person, delta)
		return
	if person.state == "hurt":
		person.timer -= delta
		if person.timer <= 0.0:
			person.state = "idle"
		return
	if person.state in WALKING:
		if _walk(person, CARRY_SPEED if person.state == "carry" else WALK_SPEED, delta):
			_arrived(person)
		return
	# Kdo má volno a jen jednoduché nářadí, dojde si pro lepší, když leží u řezbáře.
	if person.state == "idle" and person.mode == "" and person != selected and not group.has(person):
		for tool: String in ["axe", "hammer"]:
			if person.tools.get(tool, 0) == 1 and _fetch(person, tool, func() -> void: pass):
				return
	match person.state:
		"idle":
			if person.mode != "":
				# Průzkum a sběr pokračují samy, dokud nedostane jiný povel.
				person.search_in -= delta
				if person.search_in <= 0.0:
					person.search_in = 0.4
					_roam(person)
				return
			if person.art == "forester":
				_forester_think(person, delta)
			elif person.art == "miner":
				_miner_think(person)
			elif person.art in STAY:
				_craftsman_think(person)
			elif not demolish.is_empty() and person != selected and person.tools.get("hammer", 0) > 0:
				_go_build(person, _nearest(person, demolish.keys()))
			return
		"sawing":
			if person.pos == person.target:
				_saw(person, delta)
			elif _walk(person, WALK_SPEED * 0.6, delta) and _fallen.has(person.tree):
				person.look = _fallen[person.tree]["dir"]
			return
		"building":
			_build(person, delta)
			return
		"farming":
			# Přechod na další místo se počítá do času sklizně.
			if person.pos != person.target and _walk(person, WALK_SPEED * 0.6, delta):
				person.look = 1.0
	person.timer -= delta
	if person.timer <= 0.0:
		_done(person)


## Posune člověka po cestě k cíli, vrací true, když tam došel.
func _walk(person: Person, speed: float, delta: float) -> bool:
	if person.way_to != person.target or person.way_age != _walls or person.way.is_empty():
		person.way = ways().path(person.pos, person.target)
		person.way_to = person.target
		person.way_age = _walls
	var left := speed * delta
	if person.climb > 0.0:
		left *= 0.45 if _is_woman(person) else 0.9
	var over := ways().fence(person.pos)
	if over and not person.on_fence and person.climb <= 0.0:
		person.climb_time = CLIMB_WOMAN if _is_woman(person) else CLIMB_MAN
		person.climb = person.climb_time
		sound(person.pos, "rustle", -6.0)
	person.on_fence = over
	while not person.way.is_empty():
		var next := person.way[0]
		var far := person.pos.distance_to(next)
		if absf(next.x - person.pos.x) > 1.0:
			person.look = signf(next.x - person.pos.x)
		if far > left:
			person.pos += (next - person.pos) * (left / far)
			return false
		left -= far
		person.pos = next
		person.way.remove_at(0)
	return true


## Vypršel čas činnosti.
func _done(person: Person) -> void:
	match person.state:
		"taking":
			var shop := _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] == "carver"))
			_make_room(person, person.want, shop)
			person.used[person.want] = _clock
			# Jednoduché kladivo zůstává, dokud slouží aspoň na jednu práci.
			var still: bool = person.tools.keys().any(func(t: String) -> bool: return t != person.want and person.tools[t] == 1)
			if person.tools.get(person.want, 0) == 1 and shop != NONE and not still:
				# Prosté nářadí odloží řezbáři, ten ho rozebere.
				scrap.append({"cell": shop, "tool": person.want, "pos": center(shop) + Vector2(112.0 + randf_range(-10, 14), 54.0 + randf_range(-8, 10)), "wait": 0.0})
				sound(person.pos, "log", -8.0)
			person.tools[person.want] = 2
			person.state = "idle"
			if person.after.is_valid():
				person.after.call()
		"dismantling":
			for i in scrap.size():
				if scrap[i]["cell"] == person.home:
					air.burst("chips", scrap[i]["pos"], 1.0)
					scrap.remove_at(i)
					sound(person.pos, "log", -6.0)
					break
			person.state = "idle"
		"chop":
			_chopped(person)
		"crafting":
			person.state = "idle"
			if stone >= 1 and branches >= 1:
				stone -= 1
				branches -= 1
				stone_changed.emit(stone)
				branches_changed.emit(branches)
				person.tools[CRAFT[person.want]["tool"]] = maxi(person.tools.get(CRAFT[person.want]["tool"], 0), 1)
				if not _is_woman(person):
					person.tools["axe"] = maxi(person.tools.get("axe", 0), 1)
				person.used["hammer"] = _clock
				person.used["axe"] = _clock
				_make_room(person, "mallet", _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] == "carver")))
				hint.emit("Vyrobeno: %s" % CRAFT[person.want]["name"])
				made.append([person.pos, "mallet", 0.0])
				sound(person.pos, "made")
		"picking":
			person.state = "idle"
			var found: String = things.get(person.tree, "")
			if found in LOOSE:
				things.erase(person.tree)
				things_changed()
				person.tree = NONE
				_take(person, "stone" if found == "pebbles" else "branch")
			else:
				person.tree = NONE
				if not person.load.is_empty():
					_haul(person)
		"breaking":
			person.state = "idle"
			person.tree = NONE
			_take(person, "branch")
		"mining":
			_mined(person)
		"digging":
			_dug(person)
		"carving":
			person.state = "idle"
		"dressing":
			person.state = "idle"
			if raw.get(person.home, 0) > 0:
				raw[person.home] -= 1
				stone += 1
				stone_changed.emit(stone)
				_gain(center(person.home) + Vector2(70, -20), "stone", 1)
		"lift":
			_carry(person)
		"unload":
			_store_log(person)
			_next_tree(person)
		"planting":
			if _can_plant(person.tree):
				things[person.tree] = "sapling"
				_saplings[person.tree] = {"grow": 0.0, "tended": false}
				things_changed()
			# Hned ho jde zalít.
			person.state = "idle"
			person.timer = 0.5
		"tending":
			if _saplings.has(person.tree):
				_saplings[person.tree]["tended"] = true
			_go_window(person)
		"window":
			person.state = "idle"
			person.rested = true
			person.timer = 0.0
		"gather":
			var bush := person.tree
			if things.get(bush, "") == "berry" and bush_left(bush) > 0:
				bushes[bush] = {"done": BUSH_PICKS - bush_left(bush) + 1, "t": 0.0}
				things_changed()
				person.basket = BUSH_FOOD
			if person.mode == "collect" or not person.load.is_empty():
				# Sbírá i kameny a větve: s jídlem ještě pokračuje, je-li co poblíž.
				person.state = "idle"
				person.tree = NONE
				_after_pick(person)
				return
			var pantry := _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] in PANTRY))
			if pantry == NONE:
				_deliver(person)
				_next_bush(person, bush)
			else:
				person.state = "bring"
				person.target = _free_place(person, [center(pantry) + Vector2(4, 24), center(pantry) + Vector2(36, 26), center(pantry) + Vector2(-32, 26)])
		"farming":
			person.timer += FARM_TIME
			var food := FARM_FOOD + (1 if person.tools.get("hoe", 0) > 0 else 0)
			if person.tools.has("hoe"):
				person.used["hoe"] = _clock
			larder += food
			larder_changed.emit(larder)
			_gain(person.pos + Vector2(0, -90), "food", food)
			if _pigs(person.farm):
				_pig_rounds += 1
				if _pig_rounds % HIDE_EVERY == 0:
					hides += 1
					hides_changed.emit(hides)
					_gain(person.pos + Vector2(0, -124), "hide", 1)
			_harvested(person)


func _arrived(person: Person) -> void:
	match person.state:
		"to_hide":
			if buildings.get(person.home, "") == "house" and not demolish.has(person.home):
				_go_in(person)
			else:
				person.state = "idle"
		"walk":
			person.state = "idle"
		"haul_item":
			person.state = "idle"
			_deposit(person)
			_deliver(person)
		"to_tree":
			if _fallen.has(person.tree):
				if _fallen[person.tree]["logs"] < 0:
					_go_saw(person)
				else:
					_take_log(person)
			elif things.get(person.tree, "") == "tree":
				person.state = "chop"
				person.look = signf(spot(person.tree).x + 2.0 - person.pos.x)
				# S pilou jde kácení dvakrát rychleji.
				person.timer = CHOP_TIME / (2.0 if buildings.values().has("sawmill") else 1.0) / _speed(person, "axe")
			else:
				_next_tree(person)
		"to_saw":
			if _fallen.has(person.tree):
				person.state = "sawing"
				person.look = _fallen[person.tree]["dir"]
			else:
				_next_tree(person)
		"to_bush":
			var full := _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] in PANTRY))
			if person.basket > 0 and full != NONE:
				person.state = "bring"
				person.target = _free_place(person, [center(full) + Vector2(4, 24), center(full) + Vector2(36, 26), center(full) + Vector2(-32, 26)])
			elif things.get(person.tree, "") == "berry" and bush_left(person.tree) > 0:
				person.state = "gather"
				person.timer = BUSH_TIME
				person.look = signf(spot(person.tree).x - person.pos.x)
			else:
				_next_bush(person, person.tree)
		"bring":
			var bush := person.tree
			_deliver(person)
			if person.farm != NONE:
				_go_farm(person, person.farm)
			else:
				_next_bush(person, bush)
		"fleeing":
			person.state = "hurt"
		"to_lodge":
			person.state = "idle"
			if ROLES.has(buildings.get(person.home, "")):
				person.art = ROLES[buildings[person.home]]
				person.title = TITLES[person.art]
				person.timer = 1.0
				person.area = person.home
				# Druhý lesník pracuje pod stejným praporkem.
				for other: Person in people:
					if other != person and other.art == "forester" and other.home == person.home and other.area != NONE:
						person.area = other.area
		"to_bucket":
			if _saplings.has(person.tree):
				person.state = "to_tend"
				person.target = spot(person.tree) + Vector2(-34, 8)
			else:
				person.state = "idle"
		"to_window":
			person.state = "window"
			person.timer = WINDOW_REST
			person.tree = NONE
		"to_home":
			person.state = "idle"
		"to_mine":
			person.state = "idle"
			if buildings.get(person.home, "") == "mine" and person.art != "miner":
				person.art = "miner"
				person.title = "Horník"
		"haul_ore":
			person.state = "idle"
			if buildings.get(person.home, "") == "mine":
				raw[person.home] = raw.get(person.home, 0) + person.ore
				sound(person.pos, "log")
			person.ore = 0
		"to_tool":
			# Sáhne na skládek pro nářadí.
			person.state = "taking"
			person.timer = TAKE_TIME
			person.look = -1.0
			sound(person.pos, "tap")
		"to_item":
			if things.get(person.tree, "") in LOOSE:
				person.state = "picking"
				person.timer = PICK_TIME
				person.look = signf(spot(person.tree).x - person.pos.x)
			else:
				person.state = "idle"
		"to_branch":
			person.state = "breaking"
			person.timer = BREAK_TIME
			person.look = signf(spot(person.tree).x - person.pos.x)
		"to_rock":
			if things.get(person.tree, "") in ROCKS:
				person.state = "mining"
				person.timer = MINE_TIME / _speed(person, "hammer")
				person.look = signf(spot(person.tree).x - person.pos.x)
			else:
				_next_rock(person)
		"haul":
			if _is_quarry(person.drop):
				raw[person.drop] = raw.get(person.drop, 0) + person.ore
				sound(person.pos, "log")
			person.ore = 0
			_next_rock(person)
		"to_plant":
			person.state = "planting"
			person.look = 1.0
			person.timer = PLANT_TIME
		"to_tend":
			person.state = "tending"
			person.look = 1.0
			person.timer = TEND_TIME
		"to_site":
			person.state = "building" if sites.has(person.site) or demolish.has(person.site) else "idle"
			person.look = -1.0 if person.pos.x > center(person.site).x else 1.0
		"to_farm":
			person.state = "farming"
			person.timer = FARM_TIME
			person.look = 1.0
		"carry":
			# Dokud pila pracuje, čeká s kmenem na rameni.
			if _mill_busy(person.drop, person):
				return
			# Kmen se skládá na hromadu pomalu.
			person.state = "unload"
			person.timer = UNLOAD_TIME
			person.look = -1.0


# --- Posouvání mapy ---

## Co je právě vidět, v souřadnicích osady.
func view_rect() -> Rect2:
	return Rect2(-position / scale.x, VIEW / scale.x)


## Přiblíží nebo oddálí tak, že místo pod prsty (na obrazovce) zůstane pod nimi.
func zoom_by(factor: float, at: Vector2) -> void:
	var before := scale.x
	var now := clampf(before * factor, ZOOM_MIN, ZOOM_MAX)
	var local := (at - position) / before
	scale = Vector2(now, now)
	_scroll_to(at - local * now)
	_glide = Vector2.ZERO


func _scroll_to(target: Vector2) -> void:
	var from := Vector2(ORIGIN * TILE) * scale.x
	var to := Vector2((ORIGIN + SIZE) * TILE) * scale.x
	position = Vector2(
		clampf(target.x, VIEW.x - to.x, -from.x),
		clampf(target.y, VIEW.y - BOTTOM - to.y, BAR - from.y))


func _notification(what: int) -> void:
	# Po zastavení nebo schování osady prst mapu nedrží.
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_pressed = false
		_drag_ghost = false
		_glide = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if Priblizeni.held:
		# Druhý prst: nic se neposouvá ani neťuká.
		_lassoing = false
		lasso = PackedVector2Array()
		_pressed = false
		_drag_ghost = false
		flag_from = NONE
		_glide = Vector2.ZERO
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var was := _pressed
		_pressed = event.pressed
		var local := (make_input_local(event) as InputEventMouseButton).position
		if event.pressed:
			_press = event.position
			_dragged = false
			_glide = Vector2.ZERO
			_press_clock = 0.0
			_press_local = local
			_drag_ghost = _on_ghost(local)
			flag_from = NONE if placing != "" or lasso_ready else _flag_under(local)
			if flag_from != NONE:
				flag_at = flag_foot(flag_from)
				_flag_grab = flag_at - local
			if _drag_ghost:
				_grab = center(ghost) - local
			if lasso_ready:
				_drag_ghost = false
				_lassoing = true
				lasso = PackedVector2Array([local])
		else:
			if _lassoing:
				_lassoing = false
				set_lasso(false)
				_take_lasso()
			elif was and not _dragged:
				tap_at(local)
			elif flag_from != NONE:
				_drop_flag()
			flag_from = NONE
			_drag_ghost = false
	elif event is InputEventMouseMotion and _pressed:
		if _lassoing:
			var point := (make_input_local(event) as InputEventMouseMotion).position
			if lasso.is_empty() or point.distance_to(lasso[lasso.size() - 1]) > 8.0:
				lasso.append(point)
			return
		if _dragged or event.position.distance_to(_press) > 24.0:
			_dragged = true
			# Tažení za náhled ho posouvá, jinde se posouvá mapa.
			if flag_from != NONE:
				flag_at = (make_input_local(event) as InputEventMouseMotion).position + _flag_grab
			elif _drag_ghost:
				var at := (make_input_local(event) as InputEventMouseMotion).position + _grab
				_move_ghost(Vector2i((at / TILE).floor()))
			else:
				_scroll_to(position + event.relative)
				_glide = _glide.lerp(event.velocity.limit_length(2600.0), 0.5)


# --- Vysvětlení po podržení ---

const ABOUT_PLACES := {"tent": "Sem se nosí nasbírané plody.", "sawmill": "Nosí se sem dřevo. Kácení je 2× rychlejší.",
	"farm": "Dává jídlo.", "house": "Tady přicházejí noví lidé.", "townhall": "Levnější a rychlejší verbování, víc lidí.",
	"lodge": "Lesník tu sází a ošetřuje stromy.", "quarry": "Kameník tu opracovává kámen.", "mine": "Horníci těží hodně kamene.",
	"carver": "Řezbář tu vyrábí nářadí.", "library": "Zkoumá vylepšení do obrany."}
const ABOUT_THINGS := {"tree": ["Strom", "Pokácej ho a máš dřevo."], "fallen": ["Kmen", "Spadlý strom, ještě se rozřeže."],
	"sapling": ["Stromek", "Ještě roste."], "rock": ["Skála", "Z ní se těží kámen."], "redrock": ["Skála", "Z ní se těží kámen."],
	"ore": ["Skála", "Z ní se těží kámen."], "berry": ["Keř s plody", "Žena z něj sbírá jídlo."],
	"pebbles": ["Kamínky", "Seber je, hodí se na nářadí."], "stick": ["Větev", "Seber ji, hodí se na nářadí."],
	"tar": ["Dehet", "Na ohnivé šípy."], "poison": ["Jedovaté borůvky", "Na jedovaté ostny."],
	"sandstone": ["Pískovec", "Na ostření zbraní."], "cactus": ["Kaktus", "Jen překáží."], "water": ["Voda", "Tudy se nedá."],
	"mountain": ["Hora", "Tudy se nedá."]}


## Ukáže bublinu k tomu, co je pod prstem. false = není co vysvětlit.
func _explain(point: Vector2) -> bool:
	if lasso_ready:
		return false
	var cell := Vector2i((point / TILE).floor())
	if _person_at(point) != null:
		return false
	var animal := _beast_at(point)
	if animal != null and selected == null and _any_bow():
		hunt_with_bows(animal, true)
		return true
	var house := _building_at(point)
	if house != NONE and is_seen(house):
		var kind: String = buildings[house]
		var price := ""
		if RECRUIT.has(kind):
			price = "%d jídla, trvá %d s" % [RECRUIT[kind]["cost"], int(RECRUIT[kind]["time"])]
		held.emit([NAMES[kind], ABOUT_PLACES.get(kind, ""), price], center(house), 100.0)
		return true
	var site := _site_at(point)
	if site != NONE:
		held.emit(["Staveniště", "Rozestavěná budova. Pošli sem člověka."], center(site), 80.0)
		return true
	# Strom je vyšší než dlaždice.
	for y in [0, 1, 2]:
		var at := cell + Vector2i(0, y)
		var thing: String = things.get(at, "")
		if ABOUT_THINGS.has(thing) and is_seen(at) and (y == 0 or thing == "tree"):
			held.emit(ABOUT_THINGS[thing], center(at), 90.0 if thing == "tree" else 34.0)
			return true
	return false


# --- Praporek kácení ---

## Je tenhle člověk právě označený (sám, nebo ve skupině)?
func is_marked(person: Person) -> bool:
	return person == selected or (selected != null and group.has(selected) and group.has(person))


const FLAG := Vector2(-30, 14)
## V jakých stavech je praporek vidět.
const FLAGGED := ["to_tree", "chop", "to_saw", "sawing", "lift", "carry", "unload"]


func flag_foot(cell: Vector2i) -> Vector2:
	# Na poli s budovou stojí praporek vedle ní, ať do ní nezasahuje.
	if buildings.has(cell):
		return center(cell) + Vector2(-86, 50)
	return spot(cell) + FLAG


## Pole, na kterém má praporek, po kterém hráč sáhl (nebo NONE).
func _flag_under(point: Vector2) -> Vector2i:
	for person in people:
		if flag_shown(person) and Rect2(flag_foot(person.area) + Vector2(-30, -68), Vector2(78, 84)).has_point(point):
			return person.area
	return NONE


## Má tenhle člověk právě vidět praporek? Lesníkův i při vybrané hájovně.
func flag_shown(person: Person) -> bool:
	if person.area == NONE:
		return false
	if person.art == "forester":
		return is_marked(person) or (picked != NONE and picked == person.home)
	return person.state in FLAGGED and is_marked(person)


## Puštěný praporek: dřevorubci od něj se přesunou kácet tam.
func _drop_flag() -> void:
	var cell := Vector2i(((flag_at - FLAG) / TILE).floor())
	var foresters := people.filter(func(p: Person) -> bool: return p.art == "forester" and p.area == flag_from and flag_shown(p))
	if not foresters.is_empty():
		if not is_seen(cell) or not _inside(cell):
			hint.emit("Tam ještě není vidět")
			return
		for person: Person in foresters:
			person.area = cell
			if person.state in ["to_plant", "planting", "to_bucket", "to_tend", "tending"]:
				person.state = "idle"
				person.timer = 0.3
				person.target = person.pos
		hint.emit("")
		return
	var near := func(c: Vector2i) -> bool: return absi(c.x - cell.x) <= AREA_REACH and absi(c.y - cell.y) <= AREA_REACH
	var trees := things.keys().filter(func(c: Vector2i) -> bool: return things[c] == "tree" and is_seen(c) and near.call(c))
	if not is_seen(cell) or trees.is_empty():
		hint.emit("Tam žádný strom není")
		return
	for person in people:
		if person.area != flag_from or not person.state in FLAGGED:
			continue
		person.area = cell
		# Kdo nese dřevo nebo řeže kmen, nejdřív dodělá; ostatní jdou hned.
		if person.state in ["to_tree", "chop"]:
			var tree := _tree_to_cut(person)
			if tree != NONE:
				_go_chop(person, tree)
	hint.emit("")


# --- Uložení a načtení ---

func _xy(cell: Vector2i) -> Array:
	return [cell.x, cell.y]


var _old_save := false


func _cell_of(value: Array) -> Vector2i:
	var cell := Vector2i(int(value[0]), int(value[1]))
	return NONE if _old_save and cell == Vector2i(-1, -1) else cell


## Slovník podle polí -> řádky [x, y, ...].
func _to_rows(from: Dictionary, rest: Callable) -> Array:
	return from.keys().map(func(cell: Vector2i) -> Array: return _xy(cell) + rest.call(from[cell]))


func to_save() -> Dictionary:
	return {
		"open": true, "biome": biome, "difficulty": difficulty, "size": [SIZE.x, SIZE.y], "origin": _xy(ORIGIN), "camp": _xy(camp), "seen": Marshalls.raw_to_base64(seen),
		"fords": fords.map(func(c: Vector2i) -> Array: return _xy(c)),
		"beasts": beasts.map(func(b: Zvirata.Beast) -> Array: return [b.kind, b.pos.x, b.pos.y, b.home.x, b.home.y]),
		"bushes": _to_rows(bushes, func(b: Dictionary) -> Array: return [b["done"], b["t"]]),
		"found": found.keys(), "researched": researched.keys(), "research": research, "rare_misses": rare_misses, "rare_waiting": rare_waiting,
		"stone": stone, "offcut": offcut, "bow_party": bow_party, "stock": _stock_to_save(), "hides": hides, "pig_rounds": _pig_rounds, "ever": ever.keys(),
		"mine_dug": _to_rows(mine_dug, func(n: int) -> Array: return [n]),
		"shore": _to_rows(shore_due, func(_on: bool) -> Array: return [1]),
		"carving": _to_rows(carving, func(c: Dictionary) -> Array: return [c["left"]] + c["queue"]),
		"raw": _to_rows(raw, func(n: int) -> Array: return [n]),
		"rocks": _to_rows(rocks, func(n: int) -> Array: return [n]),
		"wood": wood + LOG_WOOD * milling.size(), "branches": branches, "larder": larder, "view": [position.x, position.y], "zoom": scale.x,
		"people": people.map(func(p: Person) -> Dictionary: return {
			"art": p.art, "title": p.title, "x": p.pos.x, "y": p.pos.y, "basket": p.basket, "tools": p.tools, "used": p.used, "ore": p.ore, "load": p.load, "mode": p.mode,
			"state": "idle" if p.state in HUNTING or p.state in ["to_tool", "taking", "dismantling", "crafting"] else "hurt" if p.state == "fleeing" else p.state, "tx": p.target.x, "ty": p.target.y,
			"tree": _xy(p.tree), "site": _xy(p.site), "farm": _xy(p.farm), "home": _xy(p.home), "drop": _xy(p.drop),
			"timer": p.timer, "look": p.look, "outfit": p.outfit, "area": _xy(p.area)}),
		"buildings": _to_rows(buildings, func(kind: String) -> Array: return [kind]),
		"things": _to_rows(things, func(kind: String) -> Array: return [kind]),
		"training": _to_rows(training, func(t: Dictionary) -> Array: return [t["art"], t["left"]] + t["queue"]),
		"fields": _to_rows(fields, func(f: Dictionary) -> Array: return [f["crop"], f["done"]]),
		"demolish": _to_rows(demolish, func(p: float) -> Array: return [p]),
		"sites": _to_rows(sites, func(s: Dictionary) -> Array: return [s["kind"], s["progress"], s.get("crop", "")]),
		"fallen": _to_rows(_fallen, func(f: Dictionary) -> Array: return [f["dir"], f["cut"], f["logs"], f["loose"]]),
		"saplings": _to_rows(_saplings, func(s: Dictionary) -> Array: return [s["grow"], s["tended"]]),
	}


## Nástroje, pro které někdo teprve jde, patří pořád na skládek.
func _stock_to_save() -> Dictionary:
	var out := stock.duplicate()
	for person in people:
		if person.state in ["to_tool", "taking"]:
			out[person.want] = out.get(person.want, 0) + 1
	return out


## Čeká zkontrolovaný tvar ze save.gd, prázdný slovník = nová osada.
func from_save(state: Dictionary) -> void:
	if state.is_empty():
		return
	for store: Dictionary in [buildings, things, _fallen, _saplings, fields, sites, training, demolish, bushes, stock, carving, raw, rocks, parties, mine_dug, shore_due]:
		store.clear()
	beasts.clear()
	dead.clear()
	# Starší uložení značilo „nikam“ jako -1, -1.
	_old_save = not state.has("open")
	var size: Variant = state.get("size")
	var origin: Variant = state.get("origin")
	_resize(Vector2i(int(size[0]), int(size[1])) if size is Array and size.size() == 2 else Vector2i(40, 24),
		_cell_of(origin) if origin is Array and origin.size() == 2 else Vector2i.ZERO)
	biome = str(state.get("biome", "les"))
	if not Krajiny.BIOMES.has(biome):
		biome = "les"
	difficulty = str(state.get("difficulty", "stredni"))
	if not Zvirata.DIFFICULTY.has(difficulty):
		difficulty = "stredni"
	camp = _cell_of(state["camp"]) if state.get("camp") is Array else ORIGIN + SIZE / 2
	fords = state.get("fords", []).map(func(v: Array) -> Vector2i: return _cell_of(v))
	found.clear()
	researched.clear()
	research.clear()
	rare_misses.clear()
	rare_waiting.clear()
	var listed: Variant = state.get("found")
	for res: Variant in (listed if listed is Array else []):
		if RARE.has(res):
			found[res] = true
	listed = state.get("researched")
	for what: Variant in (listed if listed is Array else []):
		if RESEARCH.has(what):
			researched[what] = true
	var saved: Variant = state.get("research")
	if saved is Dictionary and RESEARCH.has(saved.get("what")) and saved.get("left") is float:
		research = {"what": saved["what"], "left": saved["left"]}
	saved = state.get("rare_misses")
	if saved is Dictionary:
		for res: Variant in saved:
			if RARE.has(res):
				rare_misses[res] = int(saved[res])
	listed = state.get("rare_waiting")
	for wait: Variant in (listed if listed is Array else []):
		if wait is Dictionary and RARE.has(wait.get("res")) and wait.get("rect") is Array and wait["rect"].size() == 4:
			rare_waiting.append(wait)
	var bytes := Marshalls.base64_to_raw(str(state.get("seen", "")))
	if bytes.size() == SIZE.x * SIZE.y:
		seen = bytes
	else:
		# Stará hra mlhu neměla.
		seen.fill(1)
	for item: Array in state.get("beasts", []):
		if item.size() >= 5 and Zvirata.SPECIES.has(item[0]):
			_add_beast(item[0], Vector2(item[1], item[2])).home = Vector2(item[3], item[4])
	people.clear()
	stumps.clear()
	selected = null
	wood = maxi(int(state["wood"]), 0)
	branches = maxi(int(state.get("branches", 0)), 0)
	larder = maxi(int(state.get("larder", 0)), 0)
	stone = maxi(int(state.get("stone", 0)), 0)
	hides = maxi(int(state.get("hides", 0)), 0)
	_pig_rounds = maxi(int(state.get("pig_rounds", 0)), 0)
	ever.clear()
	for kind: Variant in state.get("ever", []):
		ever[str(kind)] = true
	var saved_offcut: Variant = state.get("offcut")
	for kind: String in offcut:
		offcut[kind] = clampi(int(saved_offcut.get(kind, 0)), 0, 1) if saved_offcut is Dictionary else 0
	bow_party = clampi(int(state.get("bow_party", 0)), 0, 5)
	var saved_stock: Variant = state.get("stock")
	if saved_stock is Dictionary:
		for tool: String in saved_stock:
			if CARVE.has(tool):
				stock[tool] = maxi(int(saved_stock[tool]), 0)
	for item in state["buildings"]:
		if COSTS.has(item[2]):
			buildings[_cell_of(item)] = item[2]
	for item in state["things"]:
		if item[2] in ["tree", "rock", "berry", "redrock", "ore", "mountain", "cactus", "water", "pebbles", "stick"]:
			things[_cell_of(item)] = item[2]
		elif item[2] == "deer":
			# Jeleni ze starších her teď žijí.
			_add_beast("jelen", center(_cell_of(item)))
	for item in state.get("bushes", []):
		if item.size() >= 4:
			bushes[_cell_of(item)] = {"done": int(item[2]), "t": float(item[3])}
	for item in state.get("fallen", []):
		things[_cell_of(item)] = "fallen"
		_fallen[_cell_of(item)] = {"t": FALL_TIME * 2.0, "dir": float(item[2]), "cut": float(item[3]), "logs": int(item[4]),
			"loose": item.size() > 5 and item[5] == true}
	for item in state.get("saplings", []):
		things[_cell_of(item)] = "sapling"
		_saplings[_cell_of(item)] = {"grow": float(item[2]), "tended": bool(item[3])}
	for item in state.get("fields", []):
		if item[2] in CROPS:
			fields[_cell_of(item)] = {"crop": item[2], "done": clampi(int(item[3]), 0, HARVEST_SPOTS[item[2]].size() - 1), "old": "", "fade": 0.0}
	for item in state.get("sites", []):
		if COSTS.has(item[2]):
			sites[_cell_of(item)] = {"kind": item[2], "progress": float(item[3]), "crop": str(item[4]) if item.size() > 4 else ""}
	for item in state.get("demolish", []):
		if buildings.has(_cell_of(item)) or sites.has(_cell_of(item)):
			demolish[_cell_of(item)] = float(item[2])
	for item in state.get("training", []):
		if RECRUIT.has(buildings.get(_cell_of(item), "")):
			training[_cell_of(item)] = {"art": item[2], "left": float(item[3]),
				"queue": item.slice(4).filter(func(a: Variant) -> bool: return str(a) in ["worker", "gatherer"])}
	for item in state.get("carving", []):
		if buildings.get(_cell_of(item), "") == "carver":
			var queue: Array = item.slice(3).filter(func(t: Variant) -> bool: return CARVE.has(str(t)))
			if not queue.is_empty():
				carving[_cell_of(item)] = {"left": float(item[2]), "queue": queue}
	for item in state.get("raw", []):
		raw[_cell_of(item)] = int(item[2])
	for item in state.get("mine_dug", []):
		mine_dug[_cell_of(item)] = int(item[2])
	for item in state.get("shore", []):
		shore_due[_cell_of(item)] = true
	for item in state.get("rocks", []):
		rocks[_cell_of(item)] = int(item[2])
	for item in state["people"]:
		_load_person(item)
	_pick_building(NONE)
	var near: float = state.get("zoom", 1.0)
	scale = Vector2.ONE * clampf(near, ZOOM_MIN, ZOOM_MAX)
	_scroll_to(Vector2(state["view"][0], state["view"][1]))
	land_version += 1
	things_changed(true)
	changed.emit(wood)
	stone_changed.emit(stone)
	hides_changed.emit(hides)
	branches_changed.emit(branches)
	larder_changed.emit(larder)
	hint.emit("")
	_unlock(false)


func _load_person(item: Dictionary) -> void:
	var art: String = item["art"] if item["art"] in ["gatherer", "forester", "carver", "mason", "miner"] else "worker"
	var p := _add_person(art, TITLES.get(art, "Žena" if art == "gatherer" else "Muž"), Vector2(item["x"], item["y"]))
	# Lidé ze starších her už sekeru i kladivo mají.
	var tools: Variant = item.get("tools", {"axe": 2, "hammer": 2})
	if tools is Dictionary:
		for tool: String in tools:
			p.tools[tool] = clampi(int(tools[tool]), 0, 2)
	# Dřívější pazourek nahradilo kladivo: kdo měl jen jedno z toho, umí teď obojí.
	if not _is_woman(p) and (p.tools.get("axe", 0) == 1 or p.tools.get("hammer", 0) == 1):
		p.tools["axe"] = maxi(p.tools.get("axe", 0), 1)
		p.tools["hammer"] = maxi(p.tools.get("hammer", 0), 1)
	var used: Variant = item.get("used", {})
	if used is Dictionary:
		for tool: String in used:
			p.used[tool] = float(used[tool])
	if _slots(p).size() > CARRIES:
		_make_room(p, _slots(p)[-1], NONE)
	p.ore = int(item.get("ore", 0))
	var carried: Variant = item.get("load", {})
	if carried is Dictionary:
		for what: String in ["stone", "branch"]:
			if int(carried.get(what, 0)) > 0:
				p.load[what] = int(carried[what])
	elif carried in ["stone", "branch"]:
		p.load[carried] = 1
	if item.get("mode", "") in ["explore", "collect"]:
		p.mode = item["mode"]
	p.state = item["state"]
	p.target = Vector2(item["tx"], item["ty"])
	p.tree = _cell_of(item["tree"])
	p.site = _cell_of(item["site"])
	p.farm = _cell_of(item["farm"])
	p.timer = item["timer"]
	p.look = -1.0 if item["look"] < 0.0 else 1.0
	p.facing = p.look
	p.outfit = str(item.get("outfit", ""))
	if item.get("area") is Array:
		p.area = _cell_of(item["area"])
	if item.get("home") is Array:
		p.home = _cell_of(item["home"])
	# Hry ze starší verze měly rozestavěnou stavbu u člověka.
	if COSTS.has(item.get("site_kind", "")) and not buildings.has(p.site):
		sites[p.site] = {"kind": item["site_kind"], "progress": 0.0}
	p.drop = _cell_of(item["drop"]) if item.get("drop") is Array else NONE
	if p.state in WITH_LOG and not buildings.get(p.drop, "") in DROP_OFF:
		p.drop = _nearest(p, _drop_offs())
	# Práci, kterou dělat nesmí nebo nemůže, pustí.
	var known: bool = p.state in WALKING or p.state in ["idle", "chop", "sawing", "lift", "unload", "building", "farming", "planting", "tending", "gather", "hurt",
		"picking", "breaking", "mining", "carving", "dressing", "digging", "entering", "hidden", "leaving", "window"]
	if not known or p.state in (MEN_ONLY if _is_woman(p) else WOMEN_ONLY) or (p.state in WITH_LOG and p.drop == NONE):
		p.state = "idle"
	if (p.state == "to_hide" or p.state in HIDDEN) and buildings.get(p.home, "") != "house":
		p.state = "idle"
	if p.state == "entering":
		p.state = "hidden"
	p.basket = int(item.get("basket", 0))
	if not p.state in ["to_farm", "farming"] or buildings.get(p.farm, "") != "farm" or _pigs(p.farm) == _is_woman(p):
		p.farm = NONE
		if p.state in ["to_farm", "farming"]:
			p.state = "idle"
