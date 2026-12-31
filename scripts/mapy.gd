extends RefCounted
## Mapy do obrany. Souřadnice jsou v polích mřížky 20×9; trasa vede středem cesty široké 2 pole.

const ORDER := ["udoli", "soutez", "brod", "pravek", "les"]
## Mapa se otevře, až je dohraná ta před ní.
static func unlocked(id: String) -> bool:
	var i := ORDER.find(id)
	return Settings.test_mode or i <= 0 or ORDER[i - 1] in Settings.won or id in Settings.won


## Mapa, která se otevře dohráním téhle ("" = žádná další).
static func after(id: String) -> String:
	var i := ORDER.find(id)
	return ORDER[i + 1] if i >= 0 and i + 1 < ORDER.size() else ""

## Překážky: druh podle obrázku. time = kolik sekund se odstraňuje, cost = kolik jídla stojí.
const CLEARING := {
	"wood": {"time": 10.0, "cost": 30, "tool": "axe", "name": "Dřevo"},
	"stone": {"time": 15.0, "cost": 50, "tool": "pick", "name": "Kámen"},
	"ore": {"time": 25.0, "cost": 80, "tool": "pick", "name": "Ruda"},
	"bush": {"time": 5.0, "cost": 15, "tool": "axe", "name": "Porost"},
}
const KIND := {"tree": "wood", "tree2": "wood", "drytree": "wood", "acacia": "wood", "baobab": "wood", "cactus": "wood",
	"log": "wood", "stump": "wood", "cycad": "wood", "fern": "wood", "rock": "stone", "redrock": "stone", "bones": "stone", "ore": "ore",
	"birch": "wood", "strasidlo_1": "wood", "strasidlo_2": "wood", "strasidlo_3": "wood", "hrob_1": "stone", "hrob_2": "stone", "lebky": "stone", "deco_log": "wood", "berry": "bush", "deco_fern": "bush", "deco_tall": "bush"}
## Jak široká je překážka na bojišti (body).
const SIZE := {"tree": 104.0, "tree2": 104.0, "drytree": 100.0, "acacia": 112.0, "baobab": 112.0, "cactus": 70.0, "log": 70.0,
	"stump": 52.0, "strasidlo_1": 100.0, "strasidlo_2": 100.0, "strasidlo_3": 100.0, "hrob_1": 70.0, "hrob_2": 70.0, "lebky": 56.0, "cycad": 92.0, "fern": 74.0, "rock": 70.0, "redrock": 72.0, "bones": 84.0, "ore": 66.0,
	"birch": 100.0, "deco_log": 70.0, "berry": 60.0, "deco_fern": 66.0, "deco_tall": 66.0}

## Rozpočet vln: po které vlně je dohráno ("goal") a kolik má vlna dohromady síly ("force" = životy × rychlost
## × cena druhu), masa ("food") a jak dlouho vybíhá ("time", sekundy). Šest hodnot rovnoměrně od první do poslední
## vlny. Životy zvířat se z toho dopočítají, takže nové zvíře mapu neulehčí ani neztíží.
## "beat" = každá kolikátá vlna je silnější, kolikrát, a kolikrát slabší je ta po ní.
## "boss_hp" = životy bosse v poslední vlně, "chief" = kdo je boss, když nejde o zvláštního finálního.
const MAPS := {
	"udoli": {
		"name": "Údolí", "info": "Klidná louka s rybníkem. Jen pár překážek, které jdou rozbít, dobré na začátek.",
		"goal": 20,
		"force": [230, 1250, 5300, 25500, 72000, 165000],
		"food": [20, 115, 320, 625, 890, 1110], "time": [4, 19, 48, 65, 72, 90], "beat": [5, 1.12, 0.92],
		"boss_hp": 42000,
		## Kdo přiletí jako poslední v poslední vlně.
		"boss": "vrana_prokleta",
		"routes": {"main": [[0, 3], [6, 3], [6, 6], [13, 6], [13, 3], [20, 3]]},
		"camp": [18.6, 2.2],
		"ground": "4d8040", "blot": ["6b9e4d", "2e5c29"], "path": "b89966", "worn": "d1b580", "edge": "80633d",
		"tufts": true, "seed": 5,
		"waves": {"jelen": 3, "los": 9, "larva": 6, "sob": 0},
		# Jak se může mapa pokaždé trochu lišit: překlopit, posunout ohyby, přidat překážky.
		"flip": true, "bends": {6: [5, 6, 7], 13: [12, 13, 14]},
		"extra": ["rock", "stump", "log"],
		## Výzdoba v koutech daleko od cesty: [obrázek, sloupec, řádek, velikost]. Stojí uprostřed políčka a nestaví se na ni.
		"pond": [[1.1, 8.05, 140, 96], [1.95, 8.25, 110, 80], [1.8, 7.7, 100, 70]],
		"pond_cells": [[0, 7], [1, 7], [2, 7], [0, 8], [1, 8], [2, 8]],
		"beast": "fish",
		"scenery": [["tree", 0, 0, 64], ["tree2", 1, 0, 62], ["tree", 9, 0, 64], ["birch", 8, 8, 62], ["tree", 16, 7, 64], ["birch", 19, 7, 62],
			["deco_reed", 0, 7, 40], ["deco_reed", 2, 8, 40], ["deco_lily", 1, 8, 30], ["deco_lily", 2, 7, 24]],
	},
	"brod": {
		"name": "Brod", "info": "Brod zpomaluje a hroch s krokodýlem se v něm potopí. Každou 4. vlnu je povodeň. Na konci vyrazí z tůňky aligátor.",
		"goal": 25,
		"force": [112, 1520, 9000, 34000, 79000, 215000],
		"food": [20, 155, 480, 820, 1100, 1435], "time": [4, 24, 56, 68, 79, 104], "beat": [4, 1.25, 0.85],
		"boss_hp": 155000,
		"routes": {
			"main": [[0, 4], [4, 4], [4, 2], [13, 2], [13, 4], [17, 4], [17, 6], [20, 6]],
			"bridge": [[0, 4], [4, 4], [4, 7], [13, 7], [13, 4], [17, 4], [17, 6], [20, 6]],
		},
		"camp": [18.6, 5.2],
		"ground": "b89a4a", "blot": ["cdb05c", "97863a"], "path": "d6b67e", "worn": "e8cf9c", "edge": "8d6c42",
		"tufts": true, "seed": 12,
		"only": true,
		"waves": {"vydra": 1, "tapir": 2, "pakun": 3, "buvol": 4, "plamenak": 4, "krokodyl": 5, "cap": 7, "hippo": 7, "rak": 8, "varan": 9, "ropucha": 10},
		"seldom": {"obri_orel": [1, 2, 12, 24]},
		"boss": "aligator",
		# Tůňka u vstupu: [sloupec, řádek, o kolik polí od začátku cesty aligátor vyrazí].
		"lair": [1.0, 7.5, 2.0],
		"bends": {4: [3, 4, 5], 13: [12, 13, 14]},
		# Řeka se kreslí jako plynulý pás těmito body; políčka vody níž jen říkají, kde se nedá stavět.
		"river": [[10.0, -0.6], [10.0, 0.6], [10.0, 2.0], [9.1, 3.4], [9.1, 4.3], [9.9, 5.4], [9.6, 6.8], [9.9, 8.2], [10.0, 9.6]],
		"frog": [8.55, 4.45], "beast": "fish",
		"water": [[9, 0], [10, 0], [8, 3], [9, 3], [8, 4], [9, 4], [9, 5], [10, 5], [9, 8], [10, 8], [0, 7], [1, 7], [0, 8], [1, 8], [0, 6]],
		"ford": [[9, 1], [10, 1], [9, 2], [10, 2]],
		"bridge": [[8, 6], [9, 6], [10, 6], [8, 7], [9, 7], [10, 7]],
		"blocked": [[1, 6]],
		"obstacles": [["tree2", 1, 1], ["tree", 2, 2], ["tree2", 6, 4], ["redrock", 6, 5], ["tree", 11, 4], ["log", 11, 5],
			["drytree", 15, 2], ["rock", 7, 0], ["ore", 12, 0], ["log", 2, 6], ["stump", 14, 6], ["ore", 15, 7], ["rock", 16, 7],
			["acacia", 2, 0], ["acacia", 6, 8], ["acacia", 12, 8], ["baobab", 19, 8]],
	},
	"soutez": {
		"name": "Soutěska", "info": "Dlouhá klikatá cesta. V tunelu na zvířata nedosáhneš.",
		"goal": 22,
		"force": [220, 1170, 7100, 23500, 73000, 190000],
		"food": [20, 118, 300, 620, 850, 1080], "time": [4, 20, 37, 48, 53, 66], "beat": [5, 1.25, 0.85],
		"boss_hp": 165000,
		"routes": {"main": [[0, 2], [5, 2], [5, 7], [10, 7], [10, 2], [15, 2], [15, 6], [20, 6]]},
		"camp": [18, 5], "camp_size": 2.0,
		# Všechno sedí přesně do políček (hory, tunel, kameny i stan).
		"tight": true,
		"ground": "a9764c", "blot": ["bd8a5c", "87593a"], "path": "d2ad7a", "worn": "e2c394", "edge": "7b5434",
		"tufts": false, "seed": 21,
		"waves": {"wolf": 0, "boar": 0, "holub": 0, "orel": 0, "sup": 0, "lisaj": 0, "kondor": 0, "bear": 0, "mammoth": 0, "vrana_kralovna": 0,
			"dingo": 1, "hyena": 2, "papousek": 4, "zirafa": 4, "slon": 10, "marabu": 12,
			"bizon": 5, "tygr": 8, "turtle_a": 0, "turtle_c": 8, "stegosaurus": 0, "triceratops": 0, "brachiosaurus": 0, "tyrannosaurus": 0, "compsognathus": 0, "velociraptor": 0},
		"boss": "nosorozec",
		# Ochutnávka Pravěku: jen ti malí a jen málokdy (od které vlny, šance na vlnu).
		"rare": {"compsognathus": [10, 0.05], "velociraptor": [16, 0.03]},
		"flip": true, "bends": {5: [4, 5], 15: [15, 16]},
		"tunnel": [[6, 6], [7, 6], [8, 6], [6, 7], [7, 7], [8, 7]],
		# Napajedlo v rohu, daleko od cesty. Po 12 ťuknutích z něj vyrazí krokodýl.
		"pond": [[1.0, 8.0, 104, 96], [0.82, 7.86, 76, 70], [1.2, 8.14, 72, 64]],
		"pond_cells": [[0, 7], [1, 7], [0, 8], [1, 8]],
		"beast": "croc",
		"murky": true,
		"blocked": [[1, 4], [2, 4], [1, 5], [2, 5], [6, 3], [7, 3], [8, 3], [6, 4], [7, 4], [8, 4], [6, 5], [7, 5], [8, 5],
			[12, 4], [13, 4], [12, 5], [13, 5], [17, 1], [18, 1], [17, 2], [18, 2]],
		"decor": [["mountain", 2.0, 5.0, 128], ["mountain", 7.5, 4.5, 192], ["mountain", 13.0, 5.0, 128], ["mountain", 18.0, 2.0, 128]],
		"obstacles": [["redrock", 3, 0], ["rock", 7, 1], ["redrock", 3, 6], ["rock", 11, 6], ["redrock", 17, 4], ["ore", 12, 3],
			["ore", 6, 2], ["cactus", 1, 0], ["cactus", 8, 0], ["cactus", 2, 8], ["cactus", 18, 8], ["cactus", 19, 3],
			["log", 13, 7], ["drytree", 0, 5]],
	},
	"pravek": {
		"name": "Pravěk", "info": "Dinosauři už od 3. vlny. Dehtová jáma zpomaluje, gejzír zraňuje. Od 10. vlny lezou i z jeskyně.",
		"goal": 28,
		"force": [125, 1600, 9300, 52000, 198000, 600000],
		"food": [20, 195, 690, 1110, 1760, 2340], "time": [4, 28, 62, 84, 120, 164], "beat": [5, 1.25, 0.85],
		"routes": {"main": [[0, 7], [5, 7], [5, 1], [8, 1], [8, 7], [12, 7], [12, 1], [15, 1], [15, 5], [18, 5], [18, 3], [20, 3]],
			"cave": [[18, 7], [15, 7], [15, 5], [18, 5], [18, 3], [20, 3]]},
		"camp": [18.6, 2.2],
		"ground": "5d6b3a", "blot": ["768447", "3b3f2c"], "path": "9c8266", "worn": "b39a7c", "edge": "57432f",
		"tufts": true, "seed": 33,
		"tar": [[11, 3], [12, 3], [11, 4], [12, 4]],
		"geyser": [6.5, 4.5],
		"blocked": [[1, 1], [2, 1], [3, 1], [1, 2], [2, 2], [3, 2], [1, 3], [2, 3], [3, 3]],
		"decor": [["volcano", 2.5, 2.3, 270], ["geyser", 6.5, 4.5, 80], ["cave", 18.25, 7.9, 130]],
		"obstacles": [["bones", 10, 4], ["cycad", 6, 5], ["rock", 6, 2], ["fern", 10, 2], ["fern", 3, 5], ["bones", 1, 5], ["cycad", 0, 3], ["cycad", 3, 0], ["bones", 13, 3], ["fern", 13, 5], ["rock", 12, 8], ["ore", 16, 1], ["cycad", 10, 0], ["fern", 19, 0], ["rock", 19, 5], ["cycad", 16, 8], ["log", 9, 8], ["fern", 3, 8]],
		## Kdy kdo přijde (0 = vůbec), ostatní jako jinde.
		"waves": {"compsognathus": 3, "velociraptor": 7, "stegosaurus": 11, "triceratops": 14, "brachiosaurus": 18,
			"tyrannosaurus": 22, "pterodaktyl": 9, "parasaurolophus": 13, "dilophosaurus": 16, "bear": 0, "hippo": 0, "pizmon": 5, "turtle_a": 0, "turtle_b": 8, "srsen": 6},
		"flip": true, "bends": {8: [8, 9]},
	},
	"les": {
		"name": "Temný les", "info": "Dva vchody. Za úplňku lezou z hrobů zombie, občas padne tma. Na konci obří had.",
		"goal": 30,
		"force": [175, 1530, 14500, 40500, 83000, 155000],
		"food": [16, 180, 385, 570, 800, 1150], "time": [3, 24, 46, 66, 87, 112], "beat": [5, 1.25, 0.85],
		"boss_hp": 140000, "chief": "had",
		"routes": {
			"main": [[0, 1], [3, 1], [3, 4], [9, 4], [9, 2], [13, 2], [13, 7], [17, 7], [17, 3], [20, 3]],
			"second": [[0, 7], [6, 7], [6, 4], [9, 4], [9, 2], [13, 2], [13, 7], [17, 7], [17, 3], [20, 3]],
		},
		"camp": [18.6, 2.2],
		"ground": "202b27", "blot": ["2b3b2e", "161a22"], "path": "50423a", "worn": "645446", "edge": "17110f",
		"tufts": false, "seed": 47, "dark": true, "night": true,
		"swamp": [[0, 3], [0, 4], [15, 1], [15, 2]],
		"obstacles": [["hrob_1", 5, 1], ["hrob_2", 8, 6], ["hrob_1", 11, 7], ["hrob_2", 14, 0],
			["strasidlo_1", 5, 0], ["strasidlo_2", 11, 0], ["strasidlo_3", 8, 8], ["strasidlo_1", 19, 6]],
		"webs": 3, "glows": 2,
		"flip": true, "bends": {13: [12, 13, 14]},
		"only": true,
		"waves": {"kostlivec": 1, "netopyr": 2, "sklipkan": 3, "komar": 4, "zombivlk": 4, "svab": 5, "vdova": 6, "cerv": 7,
			"smrtak": 8, "snek": 9, "upir": 10, "smrtihlav": 15, "had": 20},
	},
}


static func get_map(id: String) -> Dictionary:
	return MAPS.get(id, MAPS["udoli"])


## Mapa pro jednu obranu: stejné vlastnosti, pokaždé trochu jiná. seed 0 = základní podoba.
static func variant(id: String, seed_: int) -> Dictionary:
	var info: Dictionary = get_map(id).duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	if seed_ != 0:
		info["seed"] = int(info["seed"]) + seed_ % 100000
		_bend(info, rng)
		if info.get("flip", false) and rng.randf() < 0.5:
			_flip(info)
		_scatter(info, rng)
	_dress(info, rng)
	_open_peaks(info)
	return info


## Velká hora je nahoře špičatá: po stranách vrcholu je místo, kam se dá stavět.
static func _open_peaks(info: Dictionary) -> void:
	for item: Array in info.get("decor", []):
		if item[0] != "mountain" or float(item[3]) < 192.0:
			continue
		var left := int(float(item[1]) - 1.5 + 0.01)
		var top := int(float(item[2]) - 1.5 + 0.01)
		info["blocked"] = (info.get("blocked", []) as Array).filter(func(pair: Array) -> bool:
			return int(pair[1]) != top or (int(pair[0]) != left and int(pair[0]) != left + 2))


## Posune některé svislé úseky cesty o pole doleva nebo doprava.
static func _bend(info: Dictionary, rng: RandomNumberGenerator) -> void:
	var bends: Dictionary = info.get("bends", {})
	var moved := {}
	for x: int in bends:
		var choices: Array = bends[x]
		moved[x] = choices[rng.randi() % choices.size()]
	for route: Array in info["routes"].values():
		for point: Array in route:
			point[0] = moved.get(int(point[0]), point[0])


## Zrcadlově nahoře a dole.
static func _flip(info: Dictionary) -> void:
	for route: Array in info["routes"].values():
		for point: Array in route:
			point[1] = 9 - int(point[1])
	info["camp"][1] = 9.0 - float(info.get("camp_size", 1.5)) - float(info["camp"][1])
	for key: String in ["water", "ford", "bridge", "tunnel", "tar", "blocked", "pond_cells", "swamp"]:
		for pair: Array in info.get(key, []):
			pair[1] = 8 - int(pair[1])
	for key: String in ["scenery", "obstacles"]:
		for item: Array in info.get(key, []):
			item[2] = 8 - int(item[2])
	for item: Array in info.get("decor", []):
		# Hory a sopka mají těžiště pod středem obrázku, ať po překlopení nelezou do cesty.
		var low: float = {"volcano": 0.058}.get(item[0], 0.0)
		item[2] = 9.0 - float(item[2]) - 2.0 * low * float(item[3]) / 64.0
	for blob: Array in info.get("pond", []):
		blob[1] = 9.0 - float(blob[1])
	for point: Array in info.get("river", []):
		point[1] = 9.0 - float(point[1])
	if info.has("frog"):
		info["frog"][1] = 9.0 - float(info["frog"][1])
	if info.has("geyser"):
		info["geyser"][1] = 9.0 - float(info["geyser"][1])


## Políčka pod cestou (šířka 2) pro všechny trasy.
static func path_of(info: Dictionary) -> Dictionary:
	var out := {}
	for route: Array in info["routes"].values():
		for i in route.size() - 1:
			var a := Vector2i(route[i][0], route[i][1])
			var b := Vector2i(route[i + 1][0], route[i + 1][1])
			for x in range(maxi(mini(a.x, b.x) - 1, 0), mini(maxi(a.x, b.x) + 1, 20)):
				for y in range(maxi(mini(a.y, b.y) - 1, 0), mini(maxi(a.y, b.y) + 1, 9)):
					out[Vector2i(x, y)] = true
	return out


## Obsazená políčka, kam už nic dalšího nepatří.
static func _taken(info: Dictionary) -> Dictionary:
	var out := path_of(info)
	for key: String in ["water", "ford", "bridge", "blocked", "pond_cells", "swamp"]:
		out.merge(cells(info, key))
	for item: Array in info.get("scenery", []):
		out[Vector2i(item[1], item[2])] = true
	var camp := Vector2(info["camp"][0], info["camp"][1])
	for x in range(int(camp.x), mini(int(camp.x + 1.5) + 1, 20)):
		for y in range(int(camp.y), mini(int(camp.y + 1.5) + 1, 9)):
			out[Vector2i(x, y)] = true
	return out


## Překážky se rozhodí jinam; polovina k cestě, kde opravdu překážejí.
static func _scatter(info: Dictionary, rng: RandomNumberGenerator) -> void:
	var road := path_of(info)
	# Co by teď leželo v cestě, zmizí.
	for key: String in ["scenery", "swamp"]:
		if info.has(key):
			info[key] = (info[key] as Array).filter(func(item: Array) -> bool:
				return not road.has(Vector2i(item[1], item[2]) if key == "scenery" else Vector2i(item[0], item[1])))
	var kinds: Array = (info.get("obstacles", []) as Array).map(func(item: Array) -> String: return item[0])
	kinds.append_array(info.get("extra", []))
	info["obstacles"] = []
	var taken := _taken(info)
	var near: Array[Vector2i] = []
	var far: Array[Vector2i] = []
	for y in 9:
		for x in 20:
			var cell := Vector2i(x, y)
			if taken.has(cell):
				continue
			var beside := road.has(cell + Vector2i.LEFT) or road.has(cell + Vector2i.RIGHT) or road.has(cell + Vector2i.UP) or road.has(cell + Vector2i.DOWN)
			(near if beside else far).append(cell)
	var used := {}
	# Hroby musí být u cesty, ne hned u vchodu ani u stanu; stromy v lese radši stranou.
	var camp := Vector2(info["camp"][0], info["camp"][1])
	var graves: Array[Vector2i] = []
	for cell in near:
		if cell.x >= 3 and cell.x <= 14 and Vector2(cell).distance_to(camp) > 4.0:
			graves.append(cell)
	for i in kinds.size():
		var pool: Array[Vector2i] = near if i % 2 == 0 or far.is_empty() else far
		if str(kinds[i]).begins_with("hrob"):
			pool = graves
		elif info.get("night", false) and not far.is_empty():
			pool = far
		for attempt in 30:
			if pool.is_empty():
				break
			var cell: Vector2i = pool[rng.randi() % pool.size()]
			# Ať nestojí jedna na druhé ani hned vedle sebe.
			if attempt < 29 and (used.has(cell) or used.has(cell + Vector2i.LEFT) or used.has(cell + Vector2i.RIGHT) or used.has(cell + Vector2i.UP) or used.has(cell + Vector2i.DOWN)):
				continue
			if not used.has(cell):
				used[cell] = true
				info["obstacles"].append([kinds[i], cell.x, cell.y])
			break


## Pavučiny a svítící houby v lese (jen na ozdobu, stavět se na nich dá).
static func _dress(info: Dictionary, rng: RandomNumberGenerator) -> void:
	if not info.has("webs"):
		return
	var taken := _taken(info)
	for item: Array in info.get("obstacles", []):
		# Strom i náhrobek přesahují nahoru, ať do nich nic neleze.
		taken[Vector2i(item[1], item[2])] = true
		taken[Vector2i(item[1], item[2] - 1)] = true
	var free: Array[Vector2i] = []
	for y in 9:
		for x in 20:
			if not taken.has(Vector2i(x, y)):
				free.append(Vector2i(x, y))
	var decor: Array = info.get("decor", [])
	for i in int(info["webs"]) + int(info["glows"]):
		if free.is_empty():
			break
		var cell: Vector2i = free.pop_at(rng.randi() % free.size())
		var web := i < int(info["webs"])
		var art := "pavucina_%d" % (i % 3 + 1) if web else "houby"
		decor.append([art, cell.x + 0.5, cell.y + 0.5, 62.0 if web else 50.0])
	info["decor"] = decor


static func cells(info: Dictionary, key: String) -> Dictionary:
	var out := {}
	for pair: Array in info.get(key, []):
		out[Vector2i(pair[0], pair[1])] = true
	return out
