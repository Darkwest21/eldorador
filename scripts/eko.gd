extends Node2D
## Osada: velká mapa. Běží pořád, i když je hráč na bojišti.

signal changed(wood: int)
signal branches_changed(count: int)
## Přibyla surovina: "food", "wood" nebo "branch".
signal gained(kind: String, amount: int)
## Rozmisťuje se stavba (a vejde se tam, kde stojí náhled).
signal placing_changed(active: bool, fits: bool)
## Koho má hráč označeného: "", "man" nebo "woman".
signal person_changed(kind: String)
signal hint(text: String)
## Jídlo z farmy, jde do zásoby pro boj.
signal food(amount: int)
## Hráč ťuknul na budovu, kde se dá verbovat ("" = nikam).
signal building_picked(kind: String)

const Art := preload("res://scripts/art.gd")

const TILE := 64
const SIZE := Vector2i(40, 24)
const VIEW := Vector2(1280, 720)
const BAR := 72.0
## Chůze klidným krokem, s kmenem na ramenou pomaleji.
const WALK_SPEED := 1.3 * TILE
const CARRY_SPEED := 0.62 * TILE
const CHOP_TIME := 6.0
const LIFT_TIME := 1.2
const UNLOAD_TIME := 2.0
## Kde stojí nosič u pily a kam kmen položí (od středu budovy).
const DROP_STAND := Vector2(104, 20)
const DROP_PILE := Vector2(68, 6)
const FALL_TIME := 0.9
const SAW_TIME := 6.0
## Ze stromu jsou čtyři kmeny, každý po dvou dřevech.
const LOGS := 4
const LOG_WOOD := 2
const PLANT_TIME := 2.5
const TEND_TIME := 2.5
## Za jak dlouho vyroste stromek; po ošetření roste dvakrát rychleji.
const GROW_TIME := 90.0
const LODGE_REACH := 5
const SAPLING_MAX := 6
## Kolik sekund trvá stavba jednomu staviteli; víc lidí ji dá rychleji.
const BUILD_TIMES := {"sawmill": 30.0, "farm": 36.0, "house": 60.0, "lodge": 60.0, "townhall": 120.0}
## Stavba roste po šesti částech.
const PARTS := 6
## Kresba budovy v mřížce 64×64: kraje zdí, horní hrana zdí a vrchol střechy (pro rozestavěné části).
const SHAPES := {"sawmill": [9.0, 44.0, 35.0, 12.0], "house": [9.0, 55.0, 35.0, 7.0], "lodge": [9.0, 49.0, 35.0, 8.0], "townhall": [10.0, 54.0, 35.0, 4.0]}
const FARM_TIME := 6.0
## Ženě trvá stavění o 5 % déle.
const WOMAN_BUILD := 1.05
## Verbování: cena v jídle a za jak dlouho člověk přijde. Radnice je o 70 % rychlejší.
const RECRUIT := {"house": {"cost": 10, "time": 30.0}, "townhall": {"cost": 5, "time": 9.0}}
const FARM_FOOD := 3
## Co na poli roste. Po HARVESTS sklizních se náhodně změní.
const CROPS := ["apples", "wheat", "corn", "pigs", "chickens"]
const HARVESTS := 4
const CROP_FADE := 1.2
## Jak se jmenují obrázky ženy při sklizni.
const HARVEST_ART := {"apples": "picker", "wheat": "reaper", "corn": "cobber", "pigs": "feeder", "chickens": "sower"}
## Kde při které sklizni stojí (od středu pole).
const HARVEST_SPOTS := {
	"apples": [Vector2(-62, 24), Vector2(-24, 14), Vector2(24, 14), Vector2(62, 24)],
	"wheat": [Vector2(-62, 22), Vector2(-24, 4), Vector2(20, 22), Vector2(60, 4)],
	"corn": [Vector2(-60, 24), Vector2(-20, 4), Vector2(20, 24), Vector2(60, 4)],
	"pigs": [Vector2(-6, -16), Vector2(-48, 18), Vector2(30, 14), Vector2(52, -20)],
	"chickens": [Vector2(16, -12), Vector2(-22, 20), Vector2(42, 8), Vector2(10, 22)],
}
## Zvířata ve výběhu: místo v obrázku pole (mřížka 128), velikost, kouká doleva, obrázek.
const PIGS := [[72, 46, 0.55, true, "pig"], [96, 52, 0.5, true, "pig"], [55, 75, 0.6, false, "pig"], [96, 78, 0.6, true, "pig"],
	[34, 82, 0.55, false, "pig"], [60, 90, 0.36, false, "pig"], [72, 87, 0.36, true, "pig"]]
const HENS := [[68, 45, 0.5, false, "hen_white"], [94, 48, 0.5, true, "hen_black"], [72, 68, 0.55, false, "hen_brown"],
	[92, 66, 0.55, true, "hen_white"], [34, 87, 0.5, false, "hen_black"], [64, 87, 0.55, false, "hen_white"],
	[76, 62, 0.3, false, "chick"], [82, 68, 0.3, true, "chick"], [75, 75, 0.3, false, "chick"]]
## Jeden dílek obrázku pole (mřížka 128) v pixelech mapy.
const FIELD_UNIT := Vector2(1.875, 1.64)
const NAMES := {"sawmill": "Pila", "farm": "Farma", "house": "Domeček", "townhall": "Radnice", "lodge": "Hájovna"}
const COSTS := {"sawmill": 2, "farm": 5, "house": 10, "townhall": 15, "lodge": 10}
## Kam se nosí dřevo.
const DROP_OFF := ["sawmill", "house"]
const PERSON_SIZE := 100.0
const CHANGE_TIME := 2.0
const WALKING := ["walk", "to_tree", "to_saw", "to_site", "carry", "to_farm", "to_plant", "to_tend"]


class Person:
	var art: String
	var title: String
	var pos := Vector2.ZERO
	var state: String = "idle"
	var target := Vector2.ZERO
	var tree := Vector2i(-1, -1)
	## Základy, na kterých staví.
	var site := Vector2i.ZERO
	var farm := Vector2i(-1, -1)
	var timer: float = 0.0
	var look: float = 1.0
	## Hájovna, ke které patří lesník.
	var home := Vector2i(-1, -1)
	## Co má na sobě, z čeho se převléká a kolik sekund ještě.
	var outfit: String = ""
	var old_outfit: String = ""
	var change: float = 0.0


var wood: int = 2
## Vybraná stavba k umístění, "" = nic.
var placing: String = ""
var buildings: Dictionary = {}
## Co na mapě leží: pole -> "tree", "rock", "berry", "deer".
var things: Dictionary = {}
var people: Array[Person] = []
## Komu hráč právě dává příkazy, null = nikdo.
var selected: Person

## Zaplatí jídlem, vrací false, když není dost.
var pay: Callable
## Kdo je na cestě: pole budovy -> {"art": ..., "left": sekundy}.
var training: Dictionary = {}
var picked := Vector2i(-1, -1)

var _clock: float = 0.0
## Kde stojí náhled stavby, x < 0 = nikde.
var ghost := Vector2i(-1, -1)
## Prst drží náhled stavby a táhne ho; _grab je posun od prstu ke středu pole.
var _drag_ghost: bool = false
var _grab := Vector2.ZERO
var _told_placing := [false, false]
var _told_person: String = ""
## Rozestavěné stavby: pole -> {"kind": druh, "progress": 0..1}.
var sites: Dictionary = {}
var _ground: Node2D
## Pokácené stromy: pole -> {"t": stáří, "dir": kam spadl, "cut": rozřezáno 0..1, "logs": zbylé kmeny, -1 = celý kmen}.
var _fallen: Dictionary = {}
## Pole: buňka -> co na něm roste.
var fields := {}
## Stromky od lesníka: pole -> {"grow": 0..1, "tended": bool}.
var _saplings: Dictionary = {}
## Pařezy po odklizeném stromu: [pole, stáří].
var _stumps: Array = []
## Větve ze stromů, zatím se jen sbírají.
var branches: int = 0
## Vyskakující "+N": [pozice, stáří, kolik, surovina].
var _popups: Array = []
var _press := Vector2.ZERO
var _pressed: bool = false
var _dragged: bool = false


func _ready() -> void:
	# Zem se nemění, nakreslí se jen jednou pod vším ostatním.
	_ground = Node2D.new()
	_ground.show_behind_parent = true
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	_generate()
	var first := _add_person("worker", "Muž", center(SIZE / 2))
	_scroll_to(VIEW / 2.0 - first.pos)


func _add_person(art: String, title: String, at: Vector2) -> Person:
	var person := Person.new()
	person.art = art
	person.title = title
	person.pos = at
	people.append(person)
	return person


## Kdo to je, se pozná podle art: "gatherer" = žena, jinak muž.
func _is_woman(person: Person) -> bool:
	return person.art == "gatherer"


## Oblečení podle toho, co zrovna dělá.
func _clothes(person: Person) -> String:
	var female := _is_woman(person)
	if person.art == "forester":
		return "forester"
	if person.state in ["lift", "carry", "unload"]:
		return "carrier"
	if person.state in ["to_saw", "sawing"]:
		return "sawyer"
	if person.state in ["to_site", "building"]:
		return "builder_woman" if female else "builder"
	if female:
		return "gatherer" if person.state in ["to_farm", "farming"] else "woman"
	return "worker" if person.state in ["to_tree", "chop"] else "man"


## Oblečení bez ohledu na nástroj: pila i nošení jsou v pracovním.
func _outfit(person: Person) -> String:
	# Bez práce se nepřevléká zpátky, zůstane v tom, co má.
	if person.outfit != "" and person.state in ["idle", "walk"]:
		return person.outfit
	var clothes := _clothes(person)
	return "worker" if clothes in ["sawyer", "carrier"] else clothes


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


## Staré oblečení se prolne do nového a kolem poletují kousky látky.
func _draw_change(person: Person) -> void:
	var t := 1.0 - person.change / CHANGE_TIME
	_sprite(person.old_outfit + "_ch", person.pos, PERSON_SIZE, person.look)
	_sprite(person.outfit + "_ch", person.pos, PERSON_SIZE, person.look, clampf((t - 0.3) / 0.4, 0.0, 1.0))
	var middle := person.pos + Vector2(0, -34)
	for i in 6:
		var angle := _clock * 3.0 + i * TAU / 6.0
		var spot := middle + Vector2(cos(angle) * 22.0, sin(angle) * 9.0 + (i % 3) * 8.0 - 8.0)
		draw_circle(spot, 2.0 + (i % 2) * 1.5, Color(0.93, 0.85, 0.66, sin(t * PI) * 0.9))


func center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE


func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Shluky: les, skály, keře s bobulemi, stáda.
	for group in [["tree", 18, 16, 3], ["rock", 6, 8, 2], ["berry", 6, 6, 2], ["deer", 5, 3, 2]]:
		for i in group[1]:
			var mid := Vector2i(rng.randi_range(2, SIZE.x - 3), rng.randi_range(2, SIZE.y - 3))
			for j in group[2]:
				var spread: int = group[3]
				var cell := mid + Vector2i(rng.randi_range(-spread, spread), rng.randi_range(-spread, spread))
				_add(cell, group[0])
	# Lesík hned u startu, ať má člověk kam jít.
	for offset in [Vector2i(-5, -1), Vector2i(-5, 0), Vector2i(-6, 0), Vector2i(-5, 1), Vector2i(-6, 1)]:
		things[SIZE / 2 + offset] = "tree"
	# Stromy jsou vysoké: nesmí zakrýt skály, keře ani zvěř pod sebou.
	for cell in things.keys():
		if things.get(cell, "tree") != "tree":
			for y in [1, 2]:
				if things.get(cell + Vector2i(0, y), "") == "tree":
					things.erase(cell + Vector2i(0, y))
	# Volné místo kolem začátku.
	for x in range(-4, 5):
		for y in range(-3, 5):
			things.erase(SIZE / 2 + Vector2i(x, y))


func _add(cell: Vector2i, kind: String) -> void:
	# Stromy se nelepí těsně vedle sebe v jedné řadě.
	if kind == "tree" and (things.has(cell + Vector2i.LEFT) or things.has(cell + Vector2i.RIGHT)):
		return
	if Rect2i(Vector2i.ZERO, SIZE).has_point(cell) and not things.has(cell):
		things[cell] = kind


func _pick_building(cell: Vector2i) -> void:
	picked = cell
	building_picked.emit(buildings.get(cell, ""))


func _building_at(point: Vector2) -> Vector2i:
	for cell in buildings:
		if not RECRUIT.has(buildings[cell]):
			continue
		var tall := 200.0 if buildings[cell] == "townhall" else 130.0
		if Rect2(center(cell) - Vector2(90, tall), Vector2(180, tall + 40)).has_point(point):
			return cell
	return Vector2i(-1, -1)


## art: "worker" = muž, "gatherer" = žena.
func recruit(art: String) -> void:
	if not buildings.has(picked):
		return
	if training.has(picked):
		hint.emit("Tady už někdo přichází")
		return
	var info: Dictionary = RECRUIT[buildings[picked]]
	if not pay.call(info["cost"]):
		hint.emit("Potřebuješ %d jídla" % info["cost"])
		return
	training[picked] = {"art": art, "left": info["time"]}
	hint.emit("Přijde za %d s" % int(info["time"]))


func _train(delta: float) -> void:
	for cell in training.keys():
		training[cell]["left"] -= delta
		if training[cell]["left"] > 0.0:
			continue
		var art: String = training[cell]["art"]
		training.erase(cell)
		var person := _add_person(art, "Žena" if art == "gatherer" else "Muž", center(cell) + Vector2(randf_range(-50, 50), 50))
		if _is_woman(person) and _free_farm().x >= 0:
			_go_farm(person, _free_farm())
			hint.emit("")
		else:
			hint.emit("%s: ťukni a dej práci" % ("Nová žena" if _is_woman(person) else "Nový muž"))


func choose(kind: String) -> void:
	ghost = Vector2i(-1, -1)
	placing = ""
	if kind == "townhall":
		if not buildings.values().has("house"):
			hint.emit("Nejdřív postav domeček")
			return
		if buildings.values().has("townhall") or sites.values().any(func(v: Dictionary) -> bool: return v["kind"] == "townhall"):
			hint.emit("Radnice už je")
			return
	_pick_building(Vector2i(-1, -1))
	if wood < COSTS[kind]:
		hint.emit("Potřebuješ %d dřeva" % COSTS[kind])
		return
	selected = null
	placing = kind
	ghost = _free_spot()
	hint.emit("%s: přetáhni prstem nebo ťukni jinam, pak potvrď fajfkou" % NAMES[kind])


## Volné místo uprostřed obrazovky, kde se náhled ukáže hned.
func _free_spot() -> Vector2i:
	var start := Vector2i(((VIEW / 2.0 - position) / TILE).floor())
	for ring in range(0, 9):
		for y in range(-ring, ring + 1):
			for x in ([ring, -ring] if absi(y) < ring else range(-ring, ring + 1)):
				var cell := start + Vector2i(x, y)
				if Rect2i(Vector2i.ZERO, SIZE).has_point(cell) and _room_for(cell):
					return cell
	return start


func _move_ghost(cell: Vector2i) -> void:
	if cell == ghost or not Rect2i(Vector2i.ZERO, SIZE).has_point(cell):
		return
	ghost = cell
	hint.emit("" if _room_for(cell) else "Tady není dost místa")


## Je bod na obrázku náhledu?
func _on_ghost(point: Vector2) -> bool:
	if placing == "" or ghost.x < 0:
		return false
	var tall := 220.0 if placing == "townhall" else 160.0
	return Rect2(center(ghost) - Vector2(100, tall), Vector2(200, tall + 60)).has_point(point)


func confirm_build() -> void:
	if placing != "" and ghost.x >= 0:
		_place_site(ghost)


func cancel_build() -> void:
	placing = ""
	ghost = Vector2i(-1, -1)
	hint.emit("")


func _site_at(point: Vector2) -> Vector2i:
	for cell in sites:
		if Rect2(center(cell) - Vector2(96, 90), Vector2(192, 130)).has_point(point):
			return cell
	return Vector2i(-1, -1)


## Ťuknutí do mapy (souřadnice na mapě v pixelech).
func tap_at(point: Vector2) -> void:
	var cell := Vector2i((point / TILE).floor())
	if not Rect2i(Vector2i.ZERO, SIZE).has_point(cell):
		return
	if placing != "":
		# Ťuknutí náhled jen přesune, staví se tlačítkem.
		_move_ghost(cell)
		return
	for person in people:
		if Rect2(person.pos - Vector2(30, 82), Vector2(60, 100)).has_point(point):
			if person.art == "forester":
				hint.emit("Lesník se o stromy stará sám")
				return
			_pick_building(Vector2i(-1, -1))
			if person == selected:
				selected = null
				hint.emit("")
			else:
				selected = person
				hint.emit("")
			return
	var house := _building_at(point)
	_pick_building(house)
	if house.x >= 0:
		selected = null
		if training.has(house):
			hint.emit("Přijde za %d s" % ceili(training[house]["left"]))
		else:
			hint.emit(NAMES[buildings[house]] + ": koho naverbovat?")
		return
	var site := _site_at(point)
	if selected == null:
		if site.x >= 0:
			hint.emit("Ťukni na člověka a dej kladivo")
		elif things.get(cell, "") in ["tree", "fallen"]:
			hint.emit("Nejdřív ťukni na člověka")
		return
	if site.x >= 0:
		_go_build(selected, site)
		hint.emit("")
		return
	for place in buildings:
		if buildings[place] == "farm" and Rect2(center(place) - Vector2(90, 100), Vector2(180, 140)).has_point(point):
			if not _is_woman(selected):
				hint.emit("Na poli sbírá jen žena")
			elif _farm_taken(place) and selected.farm != place:
				hint.emit("Na téhle farmě už někdo pracuje")
			else:
				_release(selected)
				_go_farm(selected, place)
				hint.emit("")
			return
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
	if things.get(cell, "") == "sapling":
		hint.emit("Stromek ještě roste")
	elif things.get(cell, "") in ["tree", "fallen"]:
		if _is_woman(selected):
			hint.emit("Žena nekácí, pošli muže")
		elif _drop_offs().is_empty():
			hint.emit("Nejdřív musí stát pila")
		else:
			_release(selected)
			_go_chop(selected, cell)
			hint.emit("")
	elif things.has(cell):
		hint.emit({"rock": "Kámen", "berry": "Bobule", "deer": "Zvěř"}[things[cell]] + " půjde těžit později")
	else:
		_release(selected)
		selected.state = "walk"
		selected.farm = Vector2i(-1, -1)
		selected.tree = Vector2i(-1, -1)
		selected.target = center(cell)


## Položí základy. Stavět je musí někdo, koho tam hráč pošle.
func _place_site(cell: Vector2i) -> void:
	if not _room_for(cell):
		hint.emit("Tady není dost místa")
		return
	if wood < COSTS[placing]:
		hint.emit("Potřebuješ %d dřeva" % COSTS[placing])
		placing = ""
		return
	wood -= COSTS[placing]
	changed.emit(wood)
	sites[cell] = {"kind": placing, "progress": 0.0}
	placing = ""
	ghost = Vector2i(-1, -1)
	hint.emit("Základy připravené. Ťukni na člověka a dej kladivo")


## Příkaz z tlačítek pod označeným člověkem.
func command(what: String) -> void:
	if selected == null:
		return
	var person := selected
	match what:
		"back":
			selected = null
			hint.emit("")
		"stop":
			_release(person)
			person.state = "idle"
			person.farm = Vector2i(-1, -1)
			person.tree = Vector2i(-1, -1)
			hint.emit("")
		"build":
			var site := _nearest(person, sites.keys())
			if site.x < 0:
				hint.emit("Nejdřív umísti stavbu: šipka zpět a vyber budovu")
			else:
				_go_build(person, site)
				hint.emit("")
		"chop":
			var tree := _nearest(person, _fallen.keys())
			if tree.x < 0:
				tree = _nearest(person, things.keys().filter(func(c: Vector2i) -> bool: return things[c] == "tree"))
			if _drop_offs().is_empty():
				hint.emit("Nejdřív musí stát pila")
			elif tree.x < 0:
				hint.emit("Žádný strom k pokácení")
			else:
				_release(person)
				_go_chop(person, tree)
				hint.emit("")
		"farm":
			var free := _nearest(person, buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] == "farm" and (not _farm_taken(c) or person.farm == c)))
			if free.x < 0:
				hint.emit("Žádná volná farma")
			else:
				_release(person)
				_go_farm(person, free)
				hint.emit("")


## Když nosič dostane jiný rozkaz, kmen nezmizí, zůstane ležet.
func _release(person: Person) -> void:
	if not person.state in ["lift", "carry", "unload"] or person.tree.x < 0:
		return
	var cell := person.tree
	if _fallen.has(cell):
		if _fallen[cell]["logs"] >= 0:
			_fallen[cell]["logs"] += 1
	elif not things.has(cell) and not buildings.has(cell) and not sites.has(cell):
		things[cell] = "fallen"
		_fallen[cell] = {"t": FALL_TIME, "dir": 1.0, "cut": 1.0, "logs": 1}
	person.state = "idle"


func _go_build(person: Person, cell: Vector2i) -> void:
	_release(person)
	person.farm = Vector2i(-1, -1)
	person.tree = Vector2i(-1, -1)
	person.site = cell
	person.state = "to_site"
	person.target = center(cell) + Vector2(randf_range(-60, 40), 34)


func _build(person: Person, delta: float) -> void:
	if not sites.has(person.site):
		person.state = "idle"
		return
	var site: Dictionary = sites[person.site]
	var time: float = BUILD_TIMES[site["kind"]]
	site["progress"] += delta / (time * (WOMAN_BUILD if _is_woman(person) else 1.0))
	if site["progress"] >= 1.0:
		_finish_site(person.site)


## Stavba je velká: potřebuje volno i po stranách a nad sebou.
func _room_for(cell: Vector2i) -> bool:
	for x in [-1, 0, 1]:
		# Radnice je vyšší než ostatní stavby.
		for y in ([-2, -1, 0] if placing == "townhall" else [-1, 0]):
			if things.has(cell + Vector2i(x, y)):
				return false
	var taken: Array = buildings.keys() + sites.keys()
	for other in taken:
		# Kolem radnice je potřeba víc místa, ať nezakrývá sousedy.
		var hall: bool = buildings.get(other, sites.get(other, {}).get("kind", "")) == "townhall"
		var dy: int = other.y - cell.y
		var wide := 3 if hall or placing == "townhall" else 2
		if absi(other.x - cell.x) <= wide and dy >= (-2 if placing == "townhall" else -1) and dy <= (2 if hall else 1):
			return false
	return true


func _drop_offs() -> Array:
	return buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] in DROP_OFF)


## Stav pole: co na něm je, kolikrát už se sklízelo a prolnutí po změně.
func _field(cell: Vector2i) -> Dictionary:
	if not fields.has(cell):
		fields[cell] = {"crop": CROPS[randi() % CROPS.size()], "done": 0, "old": "", "fade": 0.0}
	return fields[cell]


## Další sklizeň hotová; po poslední na poli vyroste něco jiného.
func _harvested(person: Person) -> void:
	var field := _field(person.farm)
	field["done"] += 1
	if field["done"] >= HARVESTS:
		var others := CROPS.filter(func(c: String) -> bool: return c != field["crop"])
		field["old"] = field["crop"]
		field["crop"] = others[randi() % others.size()]
		field["done"] = 0
		field["fade"] = CROP_FADE
	person.target = center(person.farm) + HARVEST_SPOTS[field["crop"]][field["done"]]


func _field_rect(at: Vector2) -> Rect2:
	return Rect2(at - Vector2(64, 77.5) * FIELD_UNIT, Vector2(128, 128) * FIELD_UNIT)


## Pole se zemí a plotem vzadu; sklizená část se odkrývá zleva.
func _draw_field(cell: Vector2i) -> void:
	var field := _field(cell)
	var crop: String = field["crop"]
	var rect := _field_rect(center(cell))
	var fade: float = 1.0 - field["fade"] / CROP_FADE
	if fade < 1.0:
		var before := "field_" + str(field["old"])
		draw_texture_rect(Art.named(before + "_done" if Art.named(before + "_done") != null else before), rect, false)
	draw_texture_rect(Art.named("field_" + crop), rect, false, Color(1, 1, 1, fade))
	var done := Art.named("field_" + crop + "_done")
	if done != null and field["done"] > 0:
		var cut: float = [14.0, 42.0, 64.0, 86.0, 114.0][field["done"]] / 128.0
		var src := done.get_size()
		draw_texture_rect_region(done, Rect2(rect.position, Vector2(rect.size.x * cut, rect.size.y)), Rect2(0, 0, src.x * cut, src.y))


## Prasata a slepice se po výběhu pomalu procházejí a zobou.
func _draw_animals(cell: Vector2i) -> void:
	var field := _field(cell)
	var crop: String = field["crop"]
	if crop != "pigs" and crop != "chickens":
		return
	var origin := _field_rect(center(cell)).position
	var alpha: float = 1.0 - field["fade"] / CROP_FADE
	var herd: Array = PIGS if crop == "pigs" else HENS
	for i in herd.size():
		var animal: Array = herd[i]
		var speed := 0.45 if crop == "pigs" else 0.8
		var walk := sin(_clock * speed + i * 2.3)
		var at := origin + Vector2(animal[0] + walk * 2.5, animal[1]) * FIELD_UNIT
		var left: bool = animal[3]
		var moving := absf(cos(_clock * speed + i * 2.3)) > 0.55
		# Když jde, kouká po směru; když stojí, ryje nebo zobe.
		if moving:
			left = cos(_clock * speed + i * 2.3) < 0.0
		var tilt := 0.0
		if moving:
			at.y -= absf(sin(_clock * 7.0 + i)) * 2.0
		elif fmod(_clock * 0.7 + i * 0.31, 1.0) < 0.45:
			tilt = 0.22 if crop == "pigs" else 0.4 * absf(sin(_clock * 8.0 + i))
		var tex := Art.named(animal[4])
		var box := Rect2(-20, -18, 40, 32) if crop == "pigs" else Rect2(-13, -16, 28, 26)
		var size: float = animal[2]
		draw_set_transform(at, -tilt if left else tilt, Vector2(-1.0 if left else 1.0, 1.0))
		draw_texture_rect(tex, Rect2(box.position * size * FIELD_UNIT, box.size * size * FIELD_UNIT), false, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)


func _farm_taken(cell: Vector2i) -> bool:
	return people.any(func(p: Person) -> bool: return p.farm == cell)


func _go_farm(person: Person, cell: Vector2i) -> void:
	person.farm = cell
	person.tree = Vector2i(-1, -1)
	person.state = "to_farm"
	var field := _field(cell)
	person.target = center(cell) + HARVEST_SPOTS[field["crop"]][field["done"]]


func _go_chop(person: Person, cell: Vector2i) -> void:
	person.farm = Vector2i(-1, -1)
	person.tree = cell
	person.state = "to_tree"
	# Sekáč stojí vedle stromu, na straně, ze které přišel.
	var side := -1.0 if person.pos.x < center(cell).x else 1.0
	person.target = center(cell) + Vector2(side * 40.0, 10)


func _nearest(person: Person, cells: Array) -> Vector2i:
	var best := Vector2i(-1, -1)
	for cell in cells:
		if best.x < 0 or person.pos.distance_squared_to(center(cell)) < person.pos.distance_squared_to(center(best)):
			best = cell
	return best


## Nejdřív dodělá rozpracovaný strom, teprve pak kácí další.
func _next_tree(person: Person) -> void:
	if not things.get(person.tree, "") in ["tree", "fallen"]:
		var next := _nearest(person, _fallen.keys())
		if next.x < 0:
			next = _nearest(person, things.keys().filter(func(c: Vector2i) -> bool: return things[c] == "tree"))
		person.tree = next
	if person.tree.x < 0:
		person.state = "idle"
	else:
		_go_chop(person, person.tree)


func _go_saw(person: Person) -> void:
	var dir: float = _fallen[person.tree]["dir"]
	person.state = "to_saw"
	person.target = center(person.tree) + Vector2(dir * 14.0, 28)


func _take_log(person: Person) -> void:
	var cell := person.tree
	_fallen[cell]["logs"] -= 1
	person.state = "lift"
	person.timer = LIFT_TIME
	person.target = center(_nearest(person, _drop_offs())) + DROP_STAND
	if _fallen[cell]["logs"] <= 0:
		_fallen.erase(cell)
		things.erase(cell)
		_stumps.append([cell, 0.0])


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
	# S pilou v osadě jde řezání rychleji.
	trunk["cut"] += delta / SAW_TIME * (1.5 if buildings.values().has("sawmill") else 1.0)
	if trunk["cut"] >= 1.0:
		trunk["logs"] = LOGS
		branches += 1
		branches_changed.emit(branches)
		_gain(center(person.tree) + Vector2(trunk["dir"] * 110.0, -30), "branch", 1)
		_take_log(person)


## Vyskočí "+N" na místě i nahoře u počítadla.
func _gain(at: Vector2, kind: String, amount: int) -> void:
	_popups.append([at, 0.0, amount, kind])
	gained.emit(kind, amount)


# --- Lesník ---

func _in_reach(home: Vector2i, cell: Vector2i) -> bool:
	return absi(cell.x - home.x) <= LODGE_REACH and absi(cell.y - home.y) <= LODGE_REACH


func _can_plant(cell: Vector2i) -> bool:
	if not Rect2i(Vector2i.ONE, SIZE - Vector2i(2, 2)).has_point(cell) or things.has(cell):
		return false
	for x in [-1, 1]:
		if things.get(cell + Vector2i(x, 0), "") in ["tree", "sapling", "fallen"]:
			return false
	# Vyrostlý strom nesmí zakrýt skálu, keř ani zvěř nad sebou.
	for y in [1, 2]:
		if things.get(cell - Vector2i(0, y), "") in ["rock", "berry", "deer"]:
			return false
	# Kolem staveb zůstává volno.
	var taken: Array = buildings.keys() + sites.keys()
	for other in taken:
		if absi(other.x - cell.x) <= 2 and cell.y - other.y >= -2 and cell.y - other.y <= 3:
			return false
	return true


func _plant_spot(home: Vector2i) -> Vector2i:
	var spots: Array = []
	for x in range(-LODGE_REACH, LODGE_REACH + 1):
		for y in range(-LODGE_REACH, LODGE_REACH + 1):
			if _can_plant(home + Vector2i(x, y)):
				spots.append(home + Vector2i(x, y))
	return spots.pick_random() if not spots.is_empty() else Vector2i(-1, -1)


func _forester_think(person: Person, delta: float) -> void:
	person.timer -= delta
	if person.timer > 0.0:
		return
	var near := _saplings.keys().filter(func(c: Vector2i) -> bool: return _in_reach(person.home, c))
	for cell in near:
		if not _saplings[cell]["tended"] and not people.any(func(p: Person) -> bool: return p != person and p.art == "forester" and p.tree == cell):
			person.tree = cell
			person.state = "to_tend"
			person.target = center(cell) + Vector2(-34, 8)
			return
	if near.size() < SAPLING_MAX:
		var spot := _plant_spot(person.home)
		if spot.x >= 0:
			person.tree = spot
			person.state = "to_plant"
			person.target = center(spot) + Vector2(-34, 8)
			return
	person.timer = 4.0


func _forest(delta: float) -> void:
	for cell in _fallen:
		_fallen[cell]["t"] += delta
	for cell in _saplings.keys():
		var sapling: Dictionary = _saplings[cell]
		sapling["grow"] += delta / GROW_TIME * (2.0 if sapling["tended"] else 1.0)
		if sapling["grow"] >= 1.0:
			_saplings.erase(cell)
			things[cell] = "tree"
	for stump in _stumps:
		stump[1] += delta
	_stumps = _stumps.filter(func(st: Array) -> bool: return st[1] < 25.0 and not things.has(st[0]) and not buildings.has(st[0]) and not sites.has(st[0]))


func _process(delta: float) -> void:
	for field in fields.values():
		field["fade"] = maxf(field["fade"] - delta, 0.0)
	_clock += delta
	for person in people:
		_update(person, delta)
	_train(delta)
	_forest(delta)
	var now := [placing != "", placing != "" and ghost.x >= 0 and _room_for(ghost)]
	if now != _told_placing:
		_told_placing = now
		placing_changed.emit(now[0], now[1])
	var who := "" if selected == null else ("woman" if _is_woman(selected) else "man")
	if who != _told_person:
		_told_person = who
		person_changed.emit(who)
	for popup in _popups:
		popup[1] += delta
	_popups = _popups.filter(func(p: Array) -> bool: return p[1] < 1.6)
	if visible:
		queue_redraw()


func _update(person: Person, delta: float) -> void:
	if _changing(person, delta):
		return
	if person.state in WALKING:
		if absf(person.target.x - person.pos.x) > 1.0:
			person.look = signf(person.target.x - person.pos.x)
		person.pos = person.pos.move_toward(person.target, (CARRY_SPEED if person.state == "carry" else WALK_SPEED) * delta)
		if person.pos.is_equal_approx(person.target):
			_arrived(person)
		return
	if person.state == "idle":
		if person.art == "forester":
			_forester_think(person, delta)
		return
	if person.state == "sawing":
		_saw(person, delta)
		return
	if person.state == "building":
		_build(person, delta)
		return
	if person.state == "farming" and not person.pos.is_equal_approx(person.target):
		person.look = signf(person.target.x - person.pos.x) if absf(person.target.x - person.pos.x) > 1.0 else person.look
		person.pos = person.pos.move_toward(person.target, WALK_SPEED * 0.6 * delta)
		if person.pos.is_equal_approx(person.target):
			person.look = 1.0
		return
	person.timer -= delta
	if person.timer > 0.0:
		return
	match person.state:
		"chop":
			_chopped(person)
		"lift":
			person.state = "carry"
		"unload":
			wood += LOG_WOOD
			changed.emit(wood)
			_gain(person.target - DROP_STAND + DROP_PILE + Vector2(0, -34), "wood", LOG_WOOD)
			_next_tree(person)
		"planting":
			if _can_plant(person.tree):
				things[person.tree] = "sapling"
				_saplings[person.tree] = {"grow": 0.0, "tended": false}
			person.state = "idle"
			person.timer = 1.0
		"tending":
			if _saplings.has(person.tree):
				_saplings[person.tree]["tended"] = true
			person.state = "idle"
			person.timer = 1.0
		"farming":
			person.timer = FARM_TIME
			food.emit(FARM_FOOD)
			_gain(person.pos + Vector2(0, -90), "food", FARM_FOOD)
			_harvested(person)


func _arrived(person: Person) -> void:
	match person.state:
		"walk":
			person.state = "idle"
		"to_tree":
			if _fallen.has(person.tree):
				if _fallen[person.tree]["logs"] < 0:
					_go_saw(person)
				else:
					_take_log(person)
			elif things.get(person.tree, "") == "tree":
				person.state = "chop"
				person.look = signf(center(person.tree).x - person.pos.x)
				# S pilou jde kácení dvakrát rychleji.
				person.timer = CHOP_TIME / (2.0 if buildings.values().has("sawmill") else 1.0)
			else:
				_next_tree(person)
		"to_saw":
			if _fallen.has(person.tree):
				person.state = "sawing"
				person.look = _fallen[person.tree]["dir"]
			else:
				_next_tree(person)
		"to_plant":
			person.state = "planting"
			person.look = 1.0
			person.timer = PLANT_TIME
		"to_tend":
			person.state = "tending"
			person.look = 1.0
			person.timer = TEND_TIME
		"to_site":
			person.state = "building" if sites.has(person.site) else "idle"
			person.look = -1.0 if person.pos.x > center(person.site).x else 1.0
		"to_farm":
			person.state = "farming"
			person.timer = FARM_TIME
			person.look = 1.0
		"carry":
			# Kmen se skládá na hromadu pomalu.
			person.state = "unload"
			person.timer = UNLOAD_TIME
			person.look = -1.0


## Strom padá na druhou stranu, než stojí dřevorubec, a ten vytáhne pilu.
func _chopped(person: Person) -> void:
	# Strom mohl mezitím porazit někdo jiný.
	if things.get(person.tree, "") != "tree":
		_next_tree(person)
		return
	var dir := -1.0 if person.pos.x > center(person.tree).x else 1.0
	things[person.tree] = "fallen"
	_fallen[person.tree] = {"t": 0.0, "dir": dir, "cut": 0.0, "logs": -1}
	_go_saw(person)


func _finish_site(cell: Vector2i) -> void:
	var kind: String = sites[cell]["kind"]
	sites.erase(cell)
	buildings[cell] = kind
	var builders := people.filter(func(p: Person) -> bool: return p.state in ["to_site", "building"] and p.site == cell)
	for person in builders:
		person.state = "idle"
		person.pos += Vector2(0, TILE * 0.4)
	match kind:
		"sawmill":
			hint.emit("")
		"house":
			# Žena přijde jen z prvního domečku.
			if people.any(_is_woman):
				hint.emit("")
			else:
				var woman := _add_person("gatherer", "Žena", center(cell) + Vector2(0, 50))
				var free := _free_farm()
				if free.x >= 0:
					_go_farm(woman, free)
					hint.emit("")
				else:
					hint.emit("Přišla žena. Postav farmu, ať má kde sbírat")
		"farm":
			hint.emit("Na farmě sbírá jen žena")
			for other in people:
				if _is_woman(other) and other.state == "idle":
					_go_farm(other, cell)
					hint.emit("")
					break
		"townhall":
			hint.emit("")
		"lodge":
			var forester := _add_person("forester", "Lesník", center(cell) + Vector2(0, 50))
			forester.home = cell
			hint.emit("")
	# Žena se po stavbě vrátí na volnou farmu.
	for person in builders:
		if _is_woman(person) and person.state == "idle" and _free_farm().x >= 0:
			_go_farm(person, _free_farm())


func _free_farm() -> Vector2i:
	for cell in buildings:
		if buildings[cell] == "farm" and not _farm_taken(cell):
			return cell
	return Vector2i(-1, -1)


func _scroll_to(target: Vector2) -> void:
	var full := Vector2(SIZE * TILE)
	position = Vector2(
		clampf(target.x, VIEW.x - full.x, 0.0),
		clampf(target.y, VIEW.y - BAR - full.y, BAR))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var was := _pressed
		_pressed = event.pressed
		var local := (make_input_local(event) as InputEventMouseButton).position
		if event.pressed:
			_press = event.position
			_dragged = false
			_drag_ghost = _on_ghost(local)
			if _drag_ghost:
				_grab = center(ghost) - local
		else:
			if was and not _dragged:
				tap_at(local)
			_drag_ghost = false
	elif event is InputEventMouseMotion and _pressed:
		if _dragged or event.position.distance_to(_press) > 24.0:
			_dragged = true
			# Tažení za náhled ho posouvá, jinde se posouvá mapa.
			if _drag_ghost:
				var at := (make_input_local(event) as InputEventMouseMotion).position + _grab
				_move_ghost(Vector2i((at / TILE).floor()))
			else:
				_scroll_to(position + event.relative)


func _draw_ground() -> void:
	_ground.draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE * TILE)), Color(0.36, 0.56, 0.27))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# Světlejší a tmavší fleky trávy.
	for i in 260:
		var at := Vector2(rng.randf() * SIZE.x, rng.randf() * SIZE.y) * TILE
		var shade := Color(0.45, 0.65, 0.3, 0.22) if i % 2 == 0 else Color(0.2, 0.4, 0.18, 0.2)
		_ground.draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
		_ground.draw_circle(Vector2.ZERO, rng.randf_range(30, 90), shade)
	_ground.draw_set_transform(Vector2.ZERO)
	# Udusaná hlína na místě prvního tábora.
	for i in 9:
		var at := center(SIZE / 2) + Vector2(rng.randf_range(-90, 90), rng.randf_range(-40, 60))
		_ground.draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
		_ground.draw_circle(Vector2.ZERO, rng.randf_range(40, 80), Color(0.62, 0.5, 0.3, 0.28))
	_ground.draw_set_transform(Vector2.ZERO)
	for i in 900:
		var at := Vector2(rng.randf() * SIZE.x, rng.randf() * SIZE.y) * TILE
		for blade in [-4, 0, 4]:
			_ground.draw_line(at, at + Vector2(blade, -9 + absi(blade)), Color(0.24, 0.43, 0.18), 2.0)
	for i in 160:
		var at := Vector2(rng.randf() * SIZE.x, rng.randf() * SIZE.y) * TILE
		var petal := Color(0.95, 0.92, 0.75) if i % 3 > 0 else Color(0.95, 0.78, 0.25)
		for k in 3:
			_ground.draw_circle(at + Vector2(k * 7 - 7, (k % 2) * 5), 2.6, petal)


## Kreslí se odzadu dopředu, ať stromy a domy správně zakrývají to za sebou.
func _draw() -> void:
	var view := Rect2(-position, VIEW).grow(200.0)
	var items: Array = []
	for cell in buildings:
		if buildings[cell] == "farm":
			# Zem a zadní plot jsou pod lidmi, přední plot před nimi.
			items.append([center(cell).y - 100.0, "@field", cell, 0.0, 1.0])
			items.append([center(cell).y - 30.0, "@animals", cell, 0.0, 1.0])
			items.append([center(cell).y + 39.0, "@fence", cell, 0.0, 1.0])
			continue
		var depth := 20.0
		items.append([center(cell).y + depth, buildings[cell], center(cell), 270.0 if buildings[cell] == "townhall" else 190.0, 1.0])
	for cell in things:
		if not view.has_point(center(cell)):
			continue
		var kind: String = things[cell]
		var at := _spot(cell)
		if kind == "fallen":
			items.append([at.y, "@fallen", cell, 0.0, 1.0])
		elif kind == "sapling":
			var grow: float = _saplings[cell]["grow"] if _saplings.has(cell) else 0.0
			if grow < 0.6:
				items.append([at.y, "sapling", at, 44.0 + grow * 70.0, 1.0])
			else:
				items.append([at.y, _tree_file(cell), at, _tree_size(cell) * (0.35 + 0.65 * grow), 1.0])
		elif kind == "tree":
			items.append([at.y, _tree_file(cell), at, _tree_size(cell), 1.0])
		else:
			items.append([at.y, kind, at, {"rock": 70.0, "berry": 58.0, "deer": 64.0}[kind], 1.0])
	for cell in sites:
		# Základy leží na zemi, stavitelé stojí před nimi.
		items.append([center(cell).y - 40.0, "@site", cell, 0.0, 1.0])
	for stump in _stumps:
		var at := _spot(stump[0])
		items.append([at.y, "stump", at + Vector2(0, 6), 56.0, 1.0])
	for i in people.size():
		var person := people[i]
		var bob := absf(sin(_clock * (5.0 if person.state == "carry" else 7.5) + i)) * 2.5 if person.state in WALKING and person.change <= 0.0 else 0.0
		items.append([person.pos.y + 1.0, "@change" if person.change > 0.0 else _picture(person, i), person.pos - Vector2(0, bob), PERSON_SIZE, person.look, person])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for item in items:
		if selected != null and item.size() > 5 and item[5] == selected:
			# Kroužek pod vybraným člověkem.
			draw_set_transform(selected.pos + Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
			draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 40, Color(1, 0.9, 0.2), 6.0, true)
		if item[1] == "@site":
			_draw_site(item[2])
			continue
		if item[1] == "@fallen":
			_draw_fallen(item[2])
			continue
		if item[1] == "@field":
			_draw_field(item[2])
			continue
		if item[1] == "@animals":
			_draw_animals(item[2])
			continue
		if item[1] == "@fence":
			draw_texture_rect(Art.named("field_front"), _field_rect(center(item[2])), false)
			continue
		if item[1] == "@change":
			_draw_change(item[5])
			continue
		var at: Vector2 = item[2]
		# Kácený strom se při ráně zachvěje.
		if str(item[1]).begins_with("tree") and _is_hit(at):
			at.x += sin(_clock * 60.0) * 3.0
		_sprite(item[1], at, item[3], item[4])
	for i in people.size():
		_work_effects(people[i], i)
	_draw_ghost()
	for person in people:
		# Položený kmen na hromadě u pily.
		if person.state == "unload" and _done(person, UNLOAD_TIME) >= 0.72:
			_sprite("log", person.target - DROP_STAND + DROP_PILE + Vector2(0, 14), 72.0)
	for cell in training:
		var info: Dictionary = training[cell]
		var total: float = RECRUIT[buildings[cell]]["time"]
		var at := center(cell) + Vector2(-50, 42)
		draw_rect(Rect2(at, Vector2(100, 14)), Color(0.1, 0.07, 0.05, 0.8))
		draw_rect(Rect2(at + Vector2(2, 2), Vector2(96.0 * (1.0 - info["left"] / total), 10)), Color(1, 0.8, 0.2))
		_text(at + Vector2(-10, 40), "%d s" % ceili(info["left"]), Color.WHITE)
	for popup in _popups:
		var rise: Vector2 = popup[0] + Vector2(-34, -popup[1] * 26.0)
		var fade := clampf((1.6 - popup[1]) * 2.0, 0.0, 1.0)
		var text := "+%d" % popup[2]
		draw_string_outline(ThemeDB.fallback_font, rise, text, HORIZONTAL_ALIGNMENT_RIGHT, 40, 24, 6, Color(0, 0, 0, fade))
		draw_string(ThemeDB.fallback_font, rise, text, HORIZONTAL_ALIGNMENT_RIGHT, 40, 24, Color(0.55, 1.0, 0.4, fade))
		draw_texture_rect(Art.named("ico_" + popup[3]), Rect2(rise + Vector2(44, -22), Vector2(28, 28)), false, Color(1, 1, 1, fade))


## Základy: udusaná hlína, kolíky, trámy a cedulka; budova přibývá po částech.
func _draw_site(cell: Vector2i) -> void:
	var at := center(cell)
	var kind: String = sites[cell]["kind"]
	var parts := int(sites[cell]["progress"] * PARTS)
	var plot := Rect2(at - Vector2(84, 44), Vector2(168, 78))
	draw_rect(plot, Color(0.55, 0.42, 0.24, 0.85))
	draw_rect(plot.grow(-10), Color(0.63, 0.5, 0.3, 0.8))
	draw_rect(plot, Color(0.95, 0.9, 0.7, 0.9), false, 2.0)
	for corner in [plot.position, Vector2(plot.end.x, plot.position.y), plot.end, Vector2(plot.position.x, plot.end.y)]:
		_beam(corner + Vector2(0, 4), corner + Vector2(0, -16), 9.0)
	# Zásoba trámů ubývá, jak se staví.
	for k in maxi(3 - parts / 2, 0):
		_beam(at + Vector2(-76, 12 + k * 9), at + Vector2(-18, 6 + k * 9), 9.0)
	var tex := Art.named(kind)
	var size := 270.0 if kind == "townhall" else 190.0
	if kind == "farm":
		# Pole přibývá zleva doprava.
		if parts > 0:
			var part := parts / float(PARTS)
			var src := tex.get_size()
			var rect := _field_rect(at)
			draw_texture_rect_region(tex, Rect2(rect.position, Vector2(rect.size.x * part, rect.size.y)),
				Rect2(0, 0, src.x * part, src.y))
	else:
		_draw_parts(tex, at, size, SHAPES[kind], parts)
	# Malá cedulka s obrázkem budovy, která tu bude.
	var foot := at + Vector2(72, 36)
	_beam(foot, foot + Vector2(0, -12), 7.0)
	var board := Rect2(foot + Vector2(-13, -34), Vector2(26, 23))
	draw_rect(board, Color(0.86, 0.69, 0.43))
	draw_rect(board, Color(0.17, 0.11, 0.07), false, 2.0)
	draw_texture_rect(tex, Rect2(board.position + Vector2(2, 0), Vector2(22, 22)), false)


func _beam(from: Vector2, to: Vector2, width: float) -> void:
	draw_line(from, to, Color(0.17, 0.11, 0.07), width)
	draw_line(from, to, Color(0.7, 0.5, 0.28), width - 4.0)


## 1 kamenný základ, 2 kostra z trámů, 3 spodek zdí, 4 celé zdi, 5 krovy, 6 střecha (hotovo).
func _draw_parts(tex: Texture2D, at: Vector2, size: float, shape: Array, parts: int) -> void:
	if parts < 1:
		return
	var left: float = shape[0]
	var right: float = shape[1]
	var top: float = shape[2]
	var peak: float = shape[3]
	# Bod kresby 64×64 na mapě.
	var point := func(u: float, v: float) -> Vector2: return at + Vector2((u - 32.0) / 64.0 * size, (v / 64.0 - 0.8) * size)
	var x := left
	while x < right - 1.0:
		var stone := Rect2(point.call(x, 52.0), Vector2(size * minf(7.0, right - x) / 64.0, size * 5.0 / 64.0))
		draw_rect(stone, Color(0.62, 0.63, 0.6))
		draw_rect(stone, Color(0.17, 0.11, 0.07), false, 3.0)
		x += 7.0
	if parts >= 2:
		for u in [left, (left + right) / 2.0, right]:
			_beam(point.call(u, 53.0), point.call(u, top), 10.0)
		_beam(point.call(left, top), point.call(right, top), 10.0)
	if parts >= 3:
		var v := top if parts >= 4 else (top + 57.0) / 2.0
		var src := tex.get_size()
		draw_texture_rect_region(tex, Rect2(at + Vector2(-size / 2.0, size * (v / 64.0 - 0.8)), Vector2(size, size * (1.0 - v / 64.0))),
			Rect2(0, src.y * v / 64.0, src.x, src.y * (1.0 - v / 64.0)))
	if parts >= 5:
		var tip: Vector2 = point.call((left + right) / 2.0, peak)
		for u in [left - 4.0, (left * 3.0 + right) / 4.0, (left + right) / 2.0, (left + right * 3.0) / 4.0, right + 4.0]:
			_beam(point.call(u, top), tip, 8.0)


## Kde na poli věc stojí (drobně rozházené, ať nejsou v mřížce).
func _spot(cell: Vector2i) -> Vector2:
	var seed_value := absi(hash(cell))
	return center(cell) + Vector2(seed_value % 17 - 8, (seed_value / 17) % 9 - 4)


func _tree_file(cell: Vector2i) -> String:
	return "tree2" if absi(hash(cell)) % 3 == 0 else "tree"


func _tree_size(cell: Vector2i) -> float:
	return 150.0 + absi(hash(cell)) % 30 - 12


## Padající strom, pak ležící kmen s řezy a nakonec čtyři kmeny a větve.
func _draw_fallen(cell: Vector2i) -> void:
	var data: Dictionary = _fallen[cell]
	var dir: float = data["dir"]
	var at := _spot(cell)
	var foot := at + Vector2(0, 6)
	_sprite("stump", foot, 56.0)
	if data["t"] < FALL_TIME:
		var size := _tree_size(cell)
		var fall := pow(data["t"] / FALL_TIME, 2.0)
		draw_set_transform(at + Vector2(0, size * 0.1), dir * PI / 2.0 * fall, Vector2.ONE)
		draw_texture_rect(Art.named(_tree_file(cell) + "_down"), Rect2(-size / 2.0, -size * 0.9, size, size), false)
		draw_set_transform(Vector2.ZERO)
		return
	if data["logs"] < 0:
		var size := 156.0
		var k := size / 128.0
		draw_set_transform(foot + Vector2(dir * 12.0, -2), 0.0, Vector2(dir, 1.0))
		draw_texture_rect(Art.named("trunk"), Rect2(-6.0 * k, -64.0 * k, size, size), false)
		# Řezy přibývají, jak pila postupuje.
		for i in [1, 2, 3]:
			if data["cut"] >= i / 4.0:
				var x: float = 19.5 * i * k
				draw_line(Vector2(x, -11), Vector2(x, 11), Color(0.17, 0.11, 0.07), 4.0)
				draw_line(Vector2(x + 2, -10), Vector2(x + 2, 10), Color(0.93, 0.8, 0.55), 2.0)
		draw_set_transform(Vector2.ZERO)
		return
	_sprite("branches", foot + Vector2(dir * 140.0, 4), 70.0)
	var places := [Vector2(34, -8), Vector2(92, -8), Vector2(34, 16), Vector2(92, 16)]
	for i in int(data["logs"]):
		_sprite("log", foot + Vector2(places[i].x * dir, places[i].y), 72.0)


## Jak daleko je s činností, 0..1.
func _done(person: Person, total: float) -> float:
	return clampf(1.0 - person.timer / total, 0.0, 1.0)


## Obrázek postavy: oblečení + snímek pohybu.
func _picture(person: Person, index: int) -> String:
	match person.state:
		"lift":
			# Sehne se pro kmen a pomalu se s ním narovná.
			return "carrier_a2" if _done(person, LIFT_TIME) < 0.55 else "carrier_a1"
		"unload":
			var t := _done(person, UNLOAD_TIME)
			if t < 0.2:
				return "carrier"
			if t < 0.48:
				return "carrier_a1"
			return "carrier_a2" if t < 0.72 else "worker_ch"
	if person.state == "farming":
		if not person.pos.is_equal_approx(person.target):
			return "gatherer" + ["_w1", "", "_w2", ""][int(_clock * 6.0 + index) % 4]
		return HARVEST_ART[_field(person.farm)["crop"]] + _frame(person, index)
	var clothes := _clothes(person)
	if person.outfit != "" and person.outfit != ("worker" if clothes == "sawyer" else clothes):
		clothes = person.outfit
	return clothes + _frame(person, index)


## Který snímek pohybu teď ukázat (přípona souboru).
func _frame(person: Person, index: int) -> String:
	if person.state in WALKING:
		return ["_w1", "", "_w2", ""][int(_clock * (3.3 if person.state == "carry" else 6.0) + index) % 4]
	if person.state in ["chop", "building"]:
		var t := _swing_phase(index)
		if t < 0.4 or t >= 0.9:
			return "_a1"
		return "_a2" if t >= 0.55 and t < 0.75 else "_am"
	if person.state == "sawing":
		return ["_a1", "_am", "_a2", "_am"][int(_clock * 5.0 + index) % 4]
	if person.state in ["farming", "planting", "tending"]:
		return "_a1" if fmod(_clock * 0.8 + index, 1.0) < 0.6 else "_a2"
	return ""


## 0..1 během jednoho máchnutí; od 0.55 je nástroj dole.
func _swing_phase(index: int) -> float:
	return fmod(_clock * 1.1 + index * 0.37, 1.0)


func _is_hit(tree_at: Vector2) -> bool:
	for i in people.size():
		var p := people[i]
		if p.state == "chop" and _swing_phase(i) > 0.55 and _swing_phase(i) < 0.75 and center(p.tree).distance_to(tree_at) < TILE * 0.5:
			return true
	return false


## Třísky od sekery, prach od palice.
func _work_effects(person: Person, index: int) -> void:
	if person.state == "sawing":
		for k in 6:
			var age := fmod(_clock * 1.0 + k / 6.0, 1.0)
			var at := person.pos + Vector2((29.0 + (k % 3) * 4.0) * person.look, -15.0 + 20.0 * age)
			draw_circle(at, 3.0 * (1.0 - age) + 1.0, Color(0.91, 0.76, 0.47, 1.0 - age))
		return
	if person.state == "farming":
		if person.pos.is_equal_approx(person.target) and person.change <= 0.0:
			_harvest_effects(person, index)
		return
	if not person.state in ["chop", "building"]:
		return
	var t := (_swing_phase(index) - 0.55) / 0.45
	if t < 0.0:
		return
	var from := person.pos + Vector2(20.0 * person.look, -11)
	var color := Color(0.85, 0.66, 0.36) if person.state == "chop" else Color(0.82, 0.76, 0.62)
	for k in 5:
		var dir := Vector2.from_angle(-PI * (0.15 + k * 0.17))
		var at := from + dir * (8.0 + 30.0 * t) + Vector2(0, 26.0 * t * t)
		draw_circle(at, 4.5 * (1.0 - t) + 1.0, Color(color, 1.0 - t))


## Padající jablka, stébla, klasy, krmení a zrní.
func _harvest_effects(person: Person, index: int) -> void:
	var crop: String = _field(person.farm)["crop"]
	for k in 4:
		var t := fmod(_clock * 0.9 + k * 0.25 + index * 0.1, 1.0)
		var from := Vector2.ZERO
		var to := Vector2.ZERO
		var arc := 0.0
		var color := Color.WHITE
		var size := 3.0
		match crop:
			"apples":
				from = Vector2(-14.0 + k * 9.0, -74)
				to = Vector2(27, -10)
				color = Color(0.78, 0.2, 0.17)
				size = 4.0
			"wheat":
				from = Vector2(20, -20)
				to = Vector2(34.0 + k * 5.0, 6)
				arc = 22.0
				color = Color(0.95, 0.82, 0.35)
				size = 2.5
			"corn":
				if k > 1:
					continue
				from = Vector2(24, -42)
				to = Vector2(27, -10)
				arc = 18.0
				color = Color(0.97, 0.8, 0.25)
				size = 4.5
			"pigs":
				from = Vector2(30, -30)
				to = Vector2(38.0 + k * 3.0, 6)
				arc = 8.0
				color = Color(0.72, 0.58, 0.3)
			"chickens":
				from = Vector2(-26, -34)
				to = Vector2(-44.0 - k * 6.0, 8)
				arc = 14.0
				color = Color(0.97, 0.87, 0.42)
				size = 2.2
		var at := from.lerp(to, t) + Vector2(0, -sin(t * PI) * arc)
		at.x *= person.look
		draw_circle(person.pos + at, size + 1.0, Color(0.2, 0.13, 0.08, 0.8))
		draw_circle(person.pos + at, size, color)


## Průhledný dům tam, kde bude stát: zelený = jde to, červený = nejde.
func _draw_ghost() -> void:
	if placing == "" or ghost.x < 0:
		return
	var ok := _room_for(ghost)
	var at := center(ghost)
	var size := 270.0 if placing == "townhall" else 190.0
	var mark := Color(0.35, 1.0, 0.35) if ok else Color(1.0, 0.3, 0.25)
	var plot := Rect2(at - Vector2(80, 40), Vector2(160, 70))
	draw_rect(plot, Color(mark, 0.35))
	draw_rect(plot, mark, false, 4.0)
	var spot := _field_rect(at) if placing == "farm" else Rect2(at - Vector2(size / 2.0, size * 0.8), Vector2(size, size))
	draw_texture_rect(Art.named(placing), spot, false,
		Color(1, 1, 1, 0.65) if ok else Color(1.0, 0.55, 0.5, 0.6))


func _text(at: Vector2, text: String, color: Color) -> void:
	draw_string_outline(ThemeDB.fallback_font, at - Vector2(40, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 200, 24, 6, Color.BLACK)
	draw_string(ThemeDB.fallback_font, at - Vector2(40, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 200, 24, color)


## "at" je střed spodku obrázku (kde stojí na zemi).
func _sprite(file: String, at: Vector2, size: float, mirror: float = 1.0, alpha: float = 1.0) -> void:
	draw_set_transform(at, 0.0, Vector2(mirror, 1.0))
	draw_texture_rect(Art.named(file), Rect2(-size / 2.0, -size * 0.8, size, size), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)


# --- Uložení a načtení ---

func _xy(cell: Vector2i) -> Array:
	return [cell.x, cell.y]


func _cell_of(value: Array) -> Vector2i:
	return Vector2i(int(value[0]), int(value[1]))


func to_save() -> Dictionary:
	var crew: Array = []
	for p in people:
		crew.append({"art": p.art, "title": p.title, "x": p.pos.x, "y": p.pos.y, "state": p.state,
			"tx": p.target.x, "ty": p.target.y, "tree": _xy(p.tree), "site": _xy(p.site),
			"farm": _xy(p.farm), "timer": p.timer, "look": p.look, "home": _xy(p.home), "outfit": p.outfit})
	return {
		"wood": wood, "people": crew,
		"training": training.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, training[c]["art"], training[c]["left"]]), "selected": people.find(selected), "view": [position.x, position.y],
		"buildings": buildings.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, buildings[c]]),
		"things": things.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, things[c]]),
		"branches": branches,
		"fields": fields.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, fields[c]["crop"], fields[c]["done"]]),
		"sites": sites.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, sites[c]["kind"], sites[c]["progress"]]),
		"fallen": _fallen.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, _fallen[c]["dir"], _fallen[c]["cut"], _fallen[c]["logs"]]),
		"saplings": _saplings.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, _saplings[c]["grow"], _saplings[c]["tended"]]),
	}


func from_save(state: Dictionary) -> void:
	if state.is_empty():
		return
	wood = int(state["wood"])
	buildings.clear()
	for item in state["buildings"]:
		buildings[_cell_of(item)] = item[2]
	things.clear()
	for item in state["things"]:
		things[_cell_of(item)] = item[2]
	branches = int(state.get("branches", 0))
	_fallen.clear()
	for item in state.get("fallen", []):
		_fallen[_cell_of(item)] = {"t": FALL_TIME, "dir": float(item[2]), "cut": float(item[3]), "logs": int(item[4])}
	_saplings.clear()
	for item in state.get("saplings", []):
		_saplings[_cell_of(item)] = {"grow": float(item[2]), "tended": bool(item[3])}
	fields.clear()
	for item in state.get("fields", []):
		fields[_cell_of(item)] = {"crop": item[2], "done": int(item[3]), "old": "", "fade": 0.0}
	_stumps.clear()
	sites.clear()
	for item in state.get("sites", []):
		sites[_cell_of(item)] = {"kind": item[2], "progress": float(item[3])}
	selected = null
	training.clear()
	for item in state.get("training", []):
		training[_cell_of(item)] = {"art": item[2], "left": float(item[3])}
	_pick_building(Vector2i(-1, -1))
	people.clear()
	for item in state["people"]:
		var p := _add_person(item["art"], item["title"], Vector2(item["x"], item["y"]))
		p.state = item["state"]
		p.target = Vector2(item["tx"], item["ty"])
		p.tree = _cell_of(item["tree"])
		p.site = _cell_of(item["site"])
		# Hry ze starší verze měly rozestavěnou stavbu u člověka.
		if str(item.get("site_kind", "")) != "":
			sites[p.site] = {"kind": item["site_kind"], "progress": 0.0}
		p.farm = _cell_of(item["farm"])
		p.timer = item["timer"]
		p.look = item["look"]
		p.outfit = item.get("outfit", "")
		p.home = _cell_of(item.get("home", [-1, -1]))
		p.title = "Lesník" if p.art == "forester" else ("Žena" if _is_woman(p) else "Muž")
		# Uložené hry ze starší verze: práci, kterou už dělat nesmí, pustí.
		var banned := ["to_tree", "chop", "to_saw", "sawing", "lift", "carry", "unload"] if _is_woman(p) else ["to_farm", "farming"]
		if p.state in banned:
			p.state = "idle"
		if _is_woman(p):
			p.tree = Vector2i(-1, -1)
		else:
			p.farm = Vector2i(-1, -1)
	position = Vector2(state["view"][0], state["view"][1])
	changed.emit(wood)
	branches_changed.emit(branches)
	hint.emit("")
	queue_redraw()
