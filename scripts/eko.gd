extends Node2D
## Osada: velká mapa. Běží pořád, i když je hráč na bojišti.

signal changed(wood: int)
signal branches_changed(count: int)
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
const WALK_SPEED := 2.5 * TILE
const CHOP_TIME := 2.0
const FALL_TIME := 0.9
const SAW_TIME := 4.0
## Ze stromu jsou čtyři kmeny, každý po dvou dřevech.
const LOGS := 4
const LOG_WOOD := 2
const PLANT_TIME := 2.5
const TEND_TIME := 2.5
## Za jak dlouho vyroste stromek; po ošetření roste dvakrát rychleji.
const GROW_TIME := 90.0
const LODGE_REACH := 5
const SAPLING_MAX := 6
const BUILD_TIME := 3.0
const FARM_TIME := 6.0
const TOWNHALL_TIME := 8.0
## Ženě trvá stavění o 5 % déle.
const WOMAN_BUILD := 1.05
## Verbování: cena v jídle a za jak dlouho člověk přijde. Radnice je o 70 % rychlejší.
const RECRUIT := {"house": {"cost": 10, "time": 30.0}, "townhall": {"cost": 5, "time": 9.0}}
const FARM_FOOD := 3
const NAMES := {"sawmill": "Pila", "farm": "Farma", "house": "Domeček", "townhall": "Radnice", "lodge": "Hájovna"}
const COSTS := {"sawmill": 2, "farm": 5, "house": 10, "townhall": 15, "lodge": 10}
## Kam se nosí dřevo.
const DROP_OFF := ["sawmill", "house"]
const WALKING := ["walk", "to_tree", "to_saw", "to_site", "carry", "to_farm", "to_plant", "to_tend"]


class Person:
	var art: String
	var title: String
	var pos := Vector2.ZERO
	var state: String = "idle"
	var target := Vector2.ZERO
	var tree := Vector2i(-1, -1)
	var site := Vector2i.ZERO
	var site_kind: String = ""
	var farm := Vector2i(-1, -1)
	var timer: float = 0.0
	var look: float = 1.0
	## Hájovna, ke které patří lesník.
	var home := Vector2i(-1, -1)


var wood: int = 2
## Vybraná stavba k umístění, "" = nic.
var placing: String = ""
var buildings: Dictionary = {}
## Co na mapě leží: pole -> "tree", "rock", "berry", "deer".
var things: Dictionary = {}
var people: Array[Person] = []
## Komu hráč právě dává příkazy.
var selected: Person

## Zaplatí jídlem, vrací false, když není dost.
var pay: Callable
## Kdo je na cestě: pole budovy -> {"art": ..., "left": sekundy}.
var training: Dictionary = {}
var picked := Vector2i(-1, -1)

var _clock: float = 0.0
## Kde stojí náhled stavby, x < 0 = nikde.
var ghost := Vector2i(-1, -1)
var _ground: Node2D
## Pokácené stromy: pole -> {"t": stáří, "dir": kam spadl, "cut": rozřezáno 0..1, "logs": zbylé kmeny, -1 = celý kmen}.
var _fallen: Dictionary = {}
## Stromky od lesníka: pole -> {"grow": 0..1, "tended": bool}.
var _saplings: Dictionary = {}
## Pařezy po odklizeném stromu: [pole, stáří].
var _stumps: Array = []
## Větve ze stromů, zatím se jen sbírají.
var branches: int = 0
## Nápisy "+jídlo" nad farmou: [pozice, stáří].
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
	selected = _add_person("worker", "Muž", center(SIZE / 2))
	_scroll_to(VIEW / 2.0 - selected.pos)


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
	if person.state in ["to_saw", "sawing"]:
		return "sawyer"
	if person.state in ["to_site", "building"]:
		return "builder_woman" if female else "builder"
	if female:
		return "gatherer" if person.state in ["to_farm", "farming"] else "woman"
	return "worker" if person.state in ["to_tree", "chop", "carry"] else "man"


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
			hint.emit("Přišla žena a jde na farmu")
		else:
			hint.emit("%s: ťukni a dej práci" % ("Nová žena" if _is_woman(person) else "Nový muž"))


func choose(kind: String) -> void:
	ghost = Vector2i(-1, -1)
	if placing == kind:
		placing = ""
		hint.emit("Stavba zrušena")
		return
	placing = ""
	if kind == "townhall":
		if not buildings.values().has("house"):
			hint.emit("Nejdřív postav domeček")
			return
		if buildings.values().has("townhall") or people.any(func(p: Person) -> bool: return p.site_kind == "townhall"):
			hint.emit("Radnice už je")
			return
	_pick_building(Vector2i(-1, -1))
	placing = kind
	if wood < COSTS[kind]:
		placing = ""
		hint.emit("Potřebuješ %d dřeva" % COSTS[kind])
	else:
		ghost = _free_spot()
		hint.emit("%s: ťukni na místo, druhým ťuknutím postavíš" % NAMES[kind])


## Volné místo poblíž vybraného člověka, kde se náhled ukáže hned.
func _free_spot() -> Vector2i:
	var start := Vector2i((selected.pos / TILE).floor())
	for ring in range(2, 9):
		for y in range(-ring, ring + 1):
			for x in [ring, -ring] if absi(y) < ring else range(-ring, ring + 1):
				var cell := start + Vector2i(x, y)
				var on_screen := Rect2(Vector2(120, 250), VIEW - Vector2(240, 360)).has_point(center(cell) + position)
				if on_screen and Rect2i(Vector2i.ZERO, SIZE).has_point(cell) and _room_for(cell):
					return cell
	return start + Vector2i(2, 0)


## Ťuknutí do mapy (souřadnice na mapě v pixelech).
func tap_at(point: Vector2) -> void:
	var cell := Vector2i((point / TILE).floor())
	if not Rect2i(Vector2i.ZERO, SIZE).has_point(cell):
		return
	if placing != "":
		# Druhé ťuknutí do náhledu stavbu potvrdí, jinde ho jen přesune.
		var tall := 190.0 if placing == "townhall" else 130.0
		if ghost.x >= 0 and (cell == ghost or Rect2(center(ghost) - Vector2(75, tall), Vector2(150, tall + 36)).has_point(point)):
			_start_building(ghost)
		else:
			ghost = cell
			hint.emit("Ťukni znovu a postavím" if _room_for(cell) else "Tady není dost místa")
		return
	for person in people:
		if Rect2(person.pos - Vector2(26, 80), Vector2(52, 94)).has_point(point):
			if person.art == "forester":
				hint.emit("Lesník se o stromy stará sám")
				return
			selected = person
			_pick_building(Vector2i(-1, -1))
			hint.emit("Vybráno: " + person.title)
			return
	var house := _building_at(point)
	_pick_building(house)
	if house.x >= 0:
		if training.has(house):
			hint.emit("Přijde za %d s" % ceili(training[house]["left"]))
		else:
			hint.emit(NAMES[buildings[house]] + ": koho naverbovat?")
		return
	if selected.state in ["to_site", "building"]:
		hint.emit(selected.title + " právě staví")
		return
	for place in buildings:
		if buildings[place] == "farm" and Rect2(center(place) - Vector2(90, 100), Vector2(180, 140)).has_point(point):
			if not _is_woman(selected):
				hint.emit("Na poli sbírá jen žena")
			elif _farm_taken(place) and selected.farm != place:
				hint.emit("Na téhle farmě už někdo pracuje")
			else:
				_go_farm(selected, place)
				hint.emit(selected.title + " jde na farmu")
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
			hint.emit("Nejdřív postav pilu")
		else:
			_go_chop(selected, cell)
			hint.emit(selected.title + (" jde dodělat strom" if _fallen.has(cell) else " jde kácet"))
	elif things.has(cell):
		hint.emit({"rock": "Kámen", "berry": "Bobule", "deer": "Zvěř"}[things[cell]] + " půjde těžit později")
	else:
		selected.state = "walk"
		selected.farm = Vector2i(-1, -1)
		selected.tree = Vector2i(-1, -1)
		selected.target = center(cell)


func _start_building(cell: Vector2i) -> void:
	if selected.state in ["to_site", "building"]:
		hint.emit(selected.title + " ještě staví")
		return
	if not _room_for(cell):
		hint.emit("Tady není dost místa")
		return
	if wood < COSTS[placing]:
		hint.emit("Potřebuješ %d dřeva" % COSTS[placing])
		placing = ""
		return
	ghost = Vector2i(-1, -1)
	wood -= COSTS[placing]
	changed.emit(wood)
	selected.site = cell
	selected.site_kind = placing
	selected.farm = Vector2i(-1, -1)
	selected.state = "to_site"
	selected.target = center(cell)
	placing = ""
	hint.emit(selected.title + " jde stavět")


## Stavba je velká: potřebuje volno i po stranách a nad sebou.
func _room_for(cell: Vector2i) -> bool:
	for x in [-1, 0, 1]:
		# Radnice je vyšší než ostatní stavby.
		for y in ([-2, -1, 0] if placing == "townhall" else [-1, 0]):
			if things.has(cell + Vector2i(x, y)):
				return false
	var taken: Array = buildings.keys()
	for person in people:
		if person.site_kind != "":
			taken.append(person.site)
	for other in taken:
		# Kolem radnice je potřeba víc místa, ať nezakrývá sousedy.
		var hall: bool = buildings.get(other, "") == "townhall"
		var dy: int = other.y - cell.y
		var wide := 3 if hall or placing == "townhall" else 2
		if absi(other.x - cell.x) <= wide and dy >= (-2 if placing == "townhall" else -1) and dy <= (2 if hall else 1):
			return false
	return true


func _drop_offs() -> Array:
	return buildings.keys().filter(func(c: Vector2i) -> bool: return buildings[c] in DROP_OFF)


func _farm_taken(cell: Vector2i) -> bool:
	return people.any(func(p: Person) -> bool: return p.farm == cell)


func _go_farm(person: Person, cell: Vector2i) -> void:
	person.farm = cell
	person.tree = Vector2i(-1, -1)
	person.state = "to_farm"
	person.target = center(cell) + Vector2(-24, 12)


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
	person.state = "carry"
	person.target = center(_nearest(person, _drop_offs()))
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
		_take_log(person)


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
	var taken: Array = buildings.keys()
	for person in people:
		if person.site_kind != "":
			taken.append(person.site)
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
	_stumps = _stumps.filter(func(st: Array) -> bool: return st[1] < 25.0 and not things.has(st[0]) and not buildings.has(st[0]))


func _process(delta: float) -> void:
	_clock += delta
	for person in people:
		_update(person, delta)
	_train(delta)
	_forest(delta)
	for popup in _popups:
		popup[1] += delta
	_popups = _popups.filter(func(p: Array) -> bool: return p[1] < 1.2)
	if visible:
		queue_redraw()


func _update(person: Person, delta: float) -> void:
	if person.state in WALKING:
		if absf(person.target.x - person.pos.x) > 1.0:
			person.look = signf(person.target.x - person.pos.x)
		person.pos = person.pos.move_toward(person.target, WALK_SPEED * delta)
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
	person.timer -= delta
	if person.timer > 0.0:
		return
	match person.state:
		"chop":
			_chopped(person)
		"building":
			_built(person)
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
			_popups.append([person.pos + Vector2(0, -90), 0.0])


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
			person.state = "building"
			var time := TOWNHALL_TIME if person.site_kind == "townhall" else BUILD_TIME
			person.timer = time * (WOMAN_BUILD if _is_woman(person) else 1.0)
		"to_farm":
			person.state = "farming"
			person.timer = FARM_TIME
		"carry":
			wood += LOG_WOOD
			changed.emit(wood)
			_next_tree(person)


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


func _built(person: Person) -> void:
	var kind := person.site_kind
	var cell := person.site
	buildings[cell] = kind
	person.site_kind = ""
	person.state = "idle"
	person.pos += Vector2(0, TILE * 0.7)
	if person.tree.x >= 0 and not _drop_offs().is_empty():
		_next_tree(person)
	match kind:
		"sawmill":
			hint.emit("Hotovo. Ťukni na strom")
		"house":
			# Žena přijde jen z prvního domečku.
			if people.any(_is_woman):
				hint.emit("Domeček stojí")
			else:
				var woman := _add_person("gatherer", "Žena", center(cell) + Vector2(0, 50))
				var free := _free_farm()
				if free.x >= 0:
					_go_farm(woman, free)
					hint.emit("Přišla žena a jde na farmu")
				else:
					hint.emit("Přišla žena. Postav farmu, ať má kde sbírat")
		"farm":
			for other in people:
				if _is_woman(other) and other.state == "idle":
					_go_farm(other, cell)
					hint.emit("Žena jde na farmu")
					return
			hint.emit("Farma stojí. Sbírat na ní může jen žena")
		"townhall":
			hint.emit("Radnice stojí")
		"lodge":
			var forester := _add_person("forester", "Lesník", center(cell) + Vector2(0, 50))
			forester.home = cell
			hint.emit("Hájovna stojí, lesník jde sázet stromy")
	# Žena se po stavbě vrátí na volnou farmu.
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
		if event.pressed:
			_press = event.position
			_dragged = false
		elif was and not _dragged:
			var local := (make_input_local(event) as InputEventMouseButton).position
			tap_at(local)
	elif event is InputEventMouseMotion and not _pressed and placing != "" and event.device != InputEvent.DEVICE_ID_EMULATION:
		# Na počítači náhled jede s myší.
		var hover := (make_input_local(event) as InputEventMouseMotion).position
		var cell := Vector2i((hover / TILE).floor())
		if Rect2i(Vector2i.ZERO, SIZE).has_point(cell):
			ghost = cell
	elif event is InputEventMouseMotion and _pressed:
		if _dragged or event.position.distance_to(_press) > 16.0:
			_dragged = true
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
		# Farma je placatá, lidé stojí vždy na ní.
		var depth := -100.0 if buildings[cell] == "farm" else 20.0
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
	for stump in _stumps:
		var at := _spot(stump[0])
		items.append([at.y, "stump", at + Vector2(0, 6), 56.0, 1.0])
	for i in people.size():
		var person := people[i]
		var frame := _frame(person, i)
		var bob := absf(sin(_clock * 12.0 + i)) * 3.0 if person.state in WALKING else 0.0
		items.append([person.pos.y + 1.0, _clothes(person) + frame, person.pos - Vector2(0, bob), 104.0, person.look, person])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for person in people:
		if person.site_kind != "":
			draw_rect(Rect2(center(person.site) - Vector2(80, 40), Vector2(160, 70)), Color(1, 1, 1, 0.3))
	for item in items:
		if people.size() > 1 and item.size() > 5 and item[5] == selected:
			# Kroužek pod vybraným člověkem.
			draw_set_transform(selected.pos + Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
			draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, Color(1, 0.9, 0.2), 6.0, true)
		if item[1] == "@fallen":
			_draw_fallen(item[2])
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
		if person.state == "carry":
			_sprite("log", person.pos + Vector2(0, -16), 56.0)
		var doing: String = {"chop": "kácí…", "sawing": "řeže…", "building": "staví…", "farming": "sbírá…", "planting": "sází…", "tending": "zalévá…"}.get(person.state, "")
		if doing != "":
			_text(person.pos + Vector2(-60, -86), doing, Color.WHITE)
	for cell in training:
		var info: Dictionary = training[cell]
		var total: float = RECRUIT[buildings[cell]]["time"]
		var at := center(cell) + Vector2(-50, 42)
		draw_rect(Rect2(at, Vector2(100, 14)), Color(0.1, 0.07, 0.05, 0.8))
		draw_rect(Rect2(at + Vector2(2, 2), Vector2(96.0 * (1.0 - info["left"] / total), 10)), Color(1, 0.8, 0.2))
		_text(at + Vector2(-10, 40), "%d s" % ceili(info["left"]), Color.WHITE)
	for popup in _popups:
		_text(popup[0] + Vector2(-60, -20.0 - popup[1] * 30.0), "+%d jídla" % FARM_FOOD, Color(1, 0.9, 0.3))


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
	_sprite("branches", foot + Vector2(dir * 122.0, 4), 70.0)
	var places := [Vector2(32, -6), Vector2(80, -6), Vector2(32, 16), Vector2(80, 16)]
	for i in int(data["logs"]):
		_sprite("log", foot + Vector2(places[i].x * dir, places[i].y), 58.0)


## Který obrázek pohybu teď ukázat (přípona souboru).
func _frame(person: Person, index: int) -> String:
	if person.state in WALKING:
		return ["_w1", "", "_w2", ""][int(_clock * 9.0 + index) % 4]
	if person.state in ["chop", "building"]:
		return "_a1" if _swing_phase(index) < 0.55 else "_a2"
	if person.state == "sawing":
		return "_a1" if fmod(_clock * 3.0 + index, 1.0) < 0.5 else "_a2"
	if person.state in ["farming", "planting", "tending"]:
		return "_a1" if fmod(_clock * 1.1 + index, 1.0) < 0.6 else "_a2"
	return ""


## 0..1 během jednoho máchnutí; od 0.55 je nástroj dole.
func _swing_phase(index: int) -> float:
	return fmod(_clock * 1.8 + index * 0.37, 1.0)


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
			var age := fmod(_clock * 1.6 + k / 6.0, 1.0)
			var at := person.pos + Vector2((38.0 + (k % 3) * 5.0) * person.look, -20.0 + 26.0 * age)
			draw_circle(at, 3.0 * (1.0 - age) + 1.0, Color(0.91, 0.76, 0.47, 1.0 - age))
		return
	if not person.state in ["chop", "building"]:
		return
	var t := (_swing_phase(index) - 0.55) / 0.45
	if t < 0.0:
		return
	var from := person.pos + Vector2(26.0 * person.look, -14)
	var color := Color(0.85, 0.66, 0.36) if person.state == "chop" else Color(0.82, 0.76, 0.62)
	for k in 5:
		var dir := Vector2.from_angle(-PI * (0.15 + k * 0.17))
		var at := from + dir * (8.0 + 30.0 * t) + Vector2(0, 26.0 * t * t)
		draw_circle(at, 4.5 * (1.0 - t) + 1.0, Color(color, 1.0 - t))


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
	draw_texture_rect(Art.named(placing), Rect2(at - Vector2(size / 2.0, size * 0.8), Vector2(size, size)), false,
		Color(1, 1, 1, 0.65) if ok else Color(1.0, 0.55, 0.5, 0.6))


func _text(at: Vector2, text: String, color: Color) -> void:
	draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 24, 6, Color.BLACK)
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 24, color)


## "at" je střed spodku obrázku (kde stojí na zemi).
func _sprite(file: String, at: Vector2, size: float, mirror: float = 1.0) -> void:
	draw_set_transform(at, 0.0, Vector2(mirror, 1.0))
	draw_texture_rect(Art.named(file), Rect2(-size / 2.0, -size * 0.8, size, size), false)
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
			"site_kind": p.site_kind, "farm": _xy(p.farm), "timer": p.timer, "look": p.look, "home": _xy(p.home)})
	return {
		"wood": wood, "people": crew,
		"training": training.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, training[c]["art"], training[c]["left"]]), "selected": people.find(selected), "view": [position.x, position.y],
		"buildings": buildings.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, buildings[c]]),
		"things": things.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, things[c]]),
		"branches": branches,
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
	_stumps.clear()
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
		p.site_kind = item["site_kind"]
		p.farm = _cell_of(item["farm"])
		p.timer = item["timer"]
		p.look = item["look"]
		p.home = _cell_of(item.get("home", [-1, -1]))
		p.title = "Lesník" if p.art == "forester" else ("Žena" if _is_woman(p) else "Muž")
		# Uložené hry ze starší verze: práci, kterou už dělat nesmí, pustí.
		var banned := ["to_tree", "chop", "to_saw", "sawing", "carry"] if _is_woman(p) else ["to_farm", "farming"]
		if p.state in banned:
			p.state = "idle"
		if _is_woman(p):
			p.tree = Vector2i(-1, -1)
		else:
			p.farm = Vector2i(-1, -1)
	selected = people[clampi(int(state["selected"]), 0, people.size() - 1)]
	position = Vector2(state["view"][0], state["view"][1])
	changed.emit(wood)
	branches_changed.emit(branches)
	hint.emit("")
	queue_redraw()
