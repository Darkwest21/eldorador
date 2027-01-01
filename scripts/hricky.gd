extends Node2D
## Hříčky na ťukání, když hráč čeká. Každá věc na mapě se po ťuknutí ozve (zachvěje, zašplouchá),
## a některé po víc ťuknutích něco předvedou: jablko, červík, ryba, krokodýl, balvan, suchý keř
## hnaný větrem. Na hru nemají žádný vliv.

const Fx := preload("res://scripts/fx.gd")
const Mapy := preload("res://scripts/mapy.gd")
const Zvuk := preload("res://scripts/zvuk.gd")
const Art := preload("res://scripts/art.gd")

const TREE_TAPS := 3
## Kolikrát rychle za sebou ťuknout na dutý strom, než v díře zasvítí oči.
const HOLLOW_TAPS := 10
const ROCK_TAPS := 5
const FISH_TAPS := 20
const CROC_TAPS := 12
const MOUNTAIN_TAPS := 5
const CACTUS_TAPS := 7
const BIRCH_TAPS := 12
## Za jak dlouho může keř proletět znovu (platí pro celou mapu).
const WIND_REST := 10.0
## Jabloň (kulatá koruna) shodí jablko, jehličnan šišku.
const APPLE_TREES := ["tree"]
const CONE_TREES := ["tree2"]
const LEAFY := ["tree", "tree2", "birch", "acacia", "baobab", "cycad"]
const TWIGGY := ["drytree", "strasidlo_1", "strasidlo_2", "strasidlo_3"]
const ROCKS := ["rock", "redrock"]
const WOODEN := ["log", "deco_log", "stump"]
const BUSHES := ["berry", "fern", "deco_fern", "deco_tall", "deco_reed"]
const LONG := {"wob": 0.55, "apple": 4.0, "bits": 0.9, "worm": 4.2, "splash": 0.9, "bubbles": 1.1, "fish": 3.0,
	"croc": 4.3, "dust": 0.6, "boulder": 3.2, "tumble": 4.3, "cone": 4.0, "monkey": 3.4, "crumble": 1.8, "eyes": 5.0, "frog": 9.0}
const LINE := Color(0.14, 0.1, 0.07)
const GREEN := [Color(0.45, 0.68, 0.24), Color(0.53, 0.68, 0.24), Color(0.62, 0.72, 0.28)]
const TWIGS := [Color(0.34, 0.22, 0.12), Color(0.5, 0.34, 0.18), Color(0.62, 0.46, 0.27)]

var map: GameMap
var _taps: Dictionary = {}
var _acts: Array[Dictionary] = []
var _board := ""
var _rest := 0.0
## Pod kterým kamenem zrovna bydlí červík a jestli už opička vylezla.
var _home := Vector2i(-1, -1)
var _monkey_out := false
var _hollow := 0
var _hollow_at := 0
var _hollow_cell := Vector2i(-1, -1)
## Okénko u napajedla: co je pod hladinou, není vidět.
var _pool: Control
var _beast: Node2D
## Pěna před krkem, ať není vidět rovný řez u hladiny.
var _foam: Node2D


func _ready() -> void:
	# Nad střechou jeskyně, ať keř neproletí pod ní.
	z_index = 1


func tap(cell: Vector2i, at: Vector2) -> void:
	_check_board()
	if map.obstacles.has(cell):
		if not map.digging.has(cell) and not _busy(str(cell)):
			_object(cell)
		return
	if not map.camp_torn and map.camp.has_point(at):
		_wobble("camp", "camp")
		_dust(Vector2(map.camp.get_center().x, map.camp.end.y - 8.0))
		Zvuk.play("tap")
		return
	if _decor(at):
		return
	if map.info.has("frog") and not map.frog_gone:
		var spot := Vector2(map.info["frog"][0], map.info["frog"][1]) * GameMap.TILE
		if at.distance_to(spot) < 34.0:
			map.frog_gone = true
			_add("frog", {"from": spot, "to": spot + Vector2(40, -18), "down": false})
			Zvuk.play("leap", -4.0)
			map.queue_redraw()
			return
	var scenery: Array = map.info.get("scenery", [])
	for i in scenery.size():
		var item: Array = scenery[i]
		if not Mapy.KIND.has(item[0]) and Vector2i(item[1], item[2]) == cell:
			_wobble("s%d" % i, "bush")
			Zvuk.play("rustle", -6.0)
	match map.surface(cell):
		"water":
			_water(cell, at)
		"tar":
			_add("bubbles", {"at": at, "tint": Color(0.3, 0.24, 0.22)})
			Zvuk.play("mud", -6.0)
		"swamp":
			_add("splash", {"at": at, "tint": Color(0.45, 0.55, 0.28)})
			Zvuk.play("mud", -6.0)
		"bridge":
			_dust(at)
			Zvuk.play("log", -8.0)
		"tunnel":
			_dust(at)
			_add("bits", {"at": at, "wide": 26.0, "shape": "chip", "tints": [Color(0.6, 0.56, 0.5), Color(0.45, 0.42, 0.37)]})
			Zvuk.play("tap")


## Krumpáč dokončil práci: věc se zhroutí a rozletí na kusy.
func crumble(kind: String, picture: Texture2D, box: Rect2) -> void:
	_check_board()
	_add("crumble", {"what": kind, "picture": picture, "box": box})


## Nová nebo jiná mapa: všechno od začátku.
func _check_board() -> void:
	var now := "%s:%d" % [map.id, map.variant]
	if now == _board:
		return
	_board = now
	_taps.clear()
	_acts.clear()
	_rest = 0.0
	_home = Vector2i(-1, -1)
	_monkey_out = false
	map.tucked.clear()
	map.wobbles.clear()
	if _pool != null:
		_pool.visible = false
		_foam.visible = false
	map.queue_redraw()
	queue_redraw()


func _count(key: Variant, needed: int) -> bool:
	_taps[key] = int(_taps.get(key, 0)) + 1
	if _taps[key] < needed:
		return false
	_taps[key] = 0
	return true


func _busy(where: String) -> bool:
	return _acts.any(func(a: Dictionary) -> bool: return a["kind"] in ["worm", "fish", "croc", "boulder", "eyes"] and a["where"] == where)


func _add(kind: String, data: Dictionary) -> void:
	data["kind"] = kind
	data["t"] = 0.0
	if not data.has("where"):
		data["where"] = ""
	_acts.append(data)
	queue_redraw()


## Zachvění: key je klíč do map.wobbles, style jak se věc hýbe.
func _wobble(key: Variant, style: String, lean: float = 0.09) -> void:
	var tag := str(key)
	_acts = _acts.filter(func(a: Dictionary) -> bool: return a["kind"] != "wob" or a["tag"] != tag)
	_add("wob", {"key": key, "tag": tag, "style": style, "lean": lean})


func _dust(at: Vector2) -> void:
	_add("dust", {"at": at})


func _object(cell: Vector2i) -> void:
	var kind: String = map.obstacles[cell]
	var box: Rect2 = map.obstacle_picture(cell)[1]
	var middle := box.get_center()
	var foot := Vector2(middle.x, box.end.y - box.size.y * 0.12)
	var crown := middle - Vector2(0, box.size.y * 0.12)
	if kind == "drytree" and (map.id == "brod" or Art.varied(kind, cell) == "drytree_c"):
		var now := Time.get_ticks_msec()
		_hollow = _hollow + 1 if _hollow_cell == cell and now - _hollow_at < 1500 else 1
		_hollow_cell = cell
		_hollow_at = now
		if _hollow >= HOLLOW_TAPS and not _busy("hollow"):
			_hollow = 0
			_acts = _acts.filter(func(a: Dictionary) -> bool: return a["kind"] != "wob" or a["tag"] != str(cell))
			map.wobbles.erase(cell)
			_add("eyes", {"at": box.position + box.size * Vector2(0.5, 0.72), "wide": box.size.x, "where": "hollow", "cell": cell})
			Zvuk.play("rustle")
			return
		if _busy("hollow"):
			return
	if kind in LEAFY or kind in TWIGGY:
		_wobble(cell, "tree")
		_add("bits", {"at": crown, "wide": box.size.x * 0.35, "shape": "leaf" if kind in LEAFY else "twig", "tints": GREEN if kind in LEAFY else TWIGS})
		Zvuk.play("rustle")
		if kind in APPLE_TREES and _count(cell, TREE_TAPS):
			var side := randf_range(-0.22, 0.22) * box.size.x
			_add("apple", {"from": crown + Vector2(side, 0), "ground": box.end.y - box.size.y * 0.1})
			Zvuk.play("apple")
		elif kind in CONE_TREES and _count(cell, TREE_TAPS):
			var aside := randf_range(-0.18, 0.18) * box.size.x
			_add("cone", {"from": crown + Vector2(aside, 0), "ground": box.end.y - box.size.y * 0.1})
			Zvuk.play("apple")
		elif kind == "birch" and not _monkey_out and _count("birches", BIRCH_TAPS):
			# Jen jednou za mapu, ať je ťukáno na kteroukoli břízu.
			_monkey_out = true
			_add("monkey", {"box": box, "climbing": false})
			Zvuk.play("monkey")
	elif kind == "cactus":
		_wobble(cell, "cactus")
		_add("bits", {"at": middle, "wide": box.size.x * 0.3, "shape": "spine", "tints": [Color(0.95, 0.92, 0.75), Color(0.72, 0.85, 0.5)]})
		Zvuk.play("rustle", -4.0)
		# Po proletu si vítr musí odpočinout.
		if _rest <= 0.0 and _count(cell, CACTUS_TAPS):
			_rest = WIND_REST
			_add("tumble", {"row": clampf(middle.y, 150.0, 450.0), "passed": {}})
			Zvuk.play("wind")
	elif kind in ROCKS:
		if not map.obstacles.has(_home):
			_move_worm()
		Zvuk.play("knock_stone")
		if cell == _home and _count(cell, ROCK_TAPS):
			_acts = _acts.filter(func(a: Dictionary) -> bool: return a["kind"] != "wob" or a["tag"] != str(cell))
			map.wobbles.erase(cell)
			_add("worm", {"cell": cell, "where": str(cell), "closed": false})
			Zvuk.play("rustle")
			# Příště bude bydlet jinde.
			_move_worm()
			return
		# Kámen s červíkem se s každým ťuknutím viklá víc, ostatní jen cuknou.
		_wobble(cell, "tree", 0.04 * _taps.get(cell, 1) if cell == _home else 0.05)
		_dust(foot)
		_add("bits", {"at": middle, "wide": box.size.x * 0.25, "shape": "chip", "tints": [Color(0.7, 0.68, 0.64), Color(0.48, 0.46, 0.43)]})
	elif kind in BUSHES:
		_wobble(cell, "bush")
		_add("bits", {"at": middle, "wide": box.size.x * 0.3, "shape": "leaf", "tints": GREEN})
		Zvuk.play("rustle")
	else:
		# Kmen, pařez, ruda, kosti, hroby.
		_wobble(cell, "cactus" if kind == "ore" else "stone")
		_dust(foot)
		if kind == "ore":
			_add("bits", {"at": middle, "wide": box.size.x * 0.3, "shape": "spark", "tints": [Color(1.0, 0.85, 0.4), Color(1.0, 0.97, 0.8)]})
		elif kind in WOODEN:
			_add("bits", {"at": middle, "wide": box.size.x * 0.3, "shape": "chip", "tints": TWIGS})
		if kind in WOODEN:
			Zvuk.play("log", -6.0)
		else:
			Zvuk.play("knock_ore" if kind == "ore" else "knock_stone")


## Nový kámen pro červíka, pokud je jich víc, tak jiný než dosud.
func _move_worm() -> void:
	var rocks: Array = map.obstacles.keys().filter(func(c: Vector2i) -> bool: return map.obstacles[c] in ROCKS)
	if rocks.size() > 1:
		rocks.erase(_home)
	_home = rocks.pick_random() if not rocks.is_empty() else Vector2i(-1, -1)


## Ozdoby: hory, sopka, jeskyně, gejzír, pavučiny a houby. Vrací true, když se na nějakou ťuklo.
func _decor(at: Vector2) -> bool:
	var decor: Array = map.info.get("decor", [])
	for i in decor.size():
		var item: Array = decor[i]
		var size := float(item[3])
		var box := Rect2(Vector2(item[1], item[2]) * GameMap.TILE - Vector2(size, size) / 2.0, Vector2(size, size))
		# Obrázky mají kolem sebe prázdné okraje.
		if not box.grow(-size * 0.12).has_point(at):
			continue
		var art: String = item[0]
		var key := "d%d" % i
		if art == "mountain":
			if not _busy(key):
				_mountain(key, box)
		elif art == "geyser":
			_add("splash", {"at": box.get_center(), "tint": Color(0.92, 0.98, 1.0)})
			Zvuk.play("splash")
		elif art.begins_with("pavucina"):
			_wobble(key, "web")
			Zvuk.play("tap")
		elif art == "houby":
			_wobble(key, "glow")
			_add("bits", {"at": box.get_center(), "wide": 18.0, "shape": "spark", "tints": [Color(0.55, 1.0, 0.85), Color(0.8, 1.0, 0.95)]})
			Zvuk.play("tap")
		else:
			# Sopka a jeskyně: otřes a sype se to.
			_wobble(key, "big")
			var top := box.get_center() - Vector2(0, size * 0.22)
			_dust(top)
			_add("bits", {"at": top, "wide": size * 0.2, "shape": "chip", "tints": [Color(0.5, 0.45, 0.4), Color(1.0, 0.45, 0.15) if art == "volcano" else Color(0.4, 0.36, 0.32)]})
			Zvuk.play("thud")
		return true
	return false


## Ryba potřebuje jezero aspoň 2×2 (to mají Údolí a Soutěska).
func _lake() -> Dictionary:
	var cells := Mapy.cells(map.info, "water" if map.info.has("river") else "pond_cells")
	for cell: Vector2i in cells:
		if cells.has(cell + Vector2i.RIGHT) and cells.has(cell + Vector2i.DOWN) and cells.has(cell + Vector2i.ONE):
			return cells
	return {}


func _water(cell: Vector2i, at: Vector2) -> void:
	if _busy("lake"):
		return
	_add("splash", {"at": at, "tint": Color(0.6, 0.72, 0.36) if map.info.get("murky", false) else Color(0.92, 0.98, 1.0)})
	Zvuk.play("splash")
	var beast: String = map.info.get("beast", "")
	var cells := _lake()
	if beast == "" or not cells.has(cell) or not _count("lake", CROC_TAPS if beast == "croc" else FISH_TAPS):
		return
	var middle := Vector2.ZERO
	for spot: Vector2i in cells:
		middle += map.cell_center(spot) / cells.size()
	# Kolik místa má voda do stran (polovina šířky v pixelech).
	var room := 55.0
	if map.info.has("river"):
		var lair: Array = map.info.get("lair", [])
		middle = map.cell_center(cell)
		if not lair.is_empty() and middle.distance_to(Vector2(lair[0], lair[1]) * GameMap.TILE) < GameMap.TILE * 2.0:
			middle = Vector2(lair[0], lair[1]) * GameMap.TILE
			room = 50.0
		else:
			for point: Vector2 in map.river:
				if absf(point.y - map.cell_center(cell).y) < absf(point.y - middle.y) or middle == map.cell_center(cell):
					middle = point
	elif map.info.has("pond"):
		var low := Vector2(1e9, 1e9)
		var high := Vector2(-1e9, -1e9)
		for blob: Array in map.info["pond"]:
			var spot := Vector2(blob[0], blob[1]) * GameMap.TILE
			var half := Vector2(blob[2], blob[3]) / 2.0
			low = low.min(spot - half)
			high = high.max(spot + half)
		middle = (low + high) / 2.0
		room = (high.x - low.x) / 2.0
	if beast == "croc":
		_add("croc", {"where": "lake", "middle": middle, "step": 0})
		Zvuk.play("mud")
	else:
		_add("fish", {"where": "lake", "middle": middle, "room": room, "down": false})
		Zvuk.play("leap", 3.0)


func _mountain(key: String, box: Rect2) -> void:
	var top := box.get_center() - Vector2(0, box.size.y * 0.36)
	_wobble(key, "big")
	_dust(top)
	_add("bits", {"at": top, "wide": box.size.x * 0.16, "shape": "chip", "tints": [Color(0.96, 0.97, 1.0), Color(0.6, 0.57, 0.52)]})
	Zvuk.play("tap")
	if _count(key, MOUNTAIN_TAPS):
		_add("boulder", {"where": key, "box": box, "broken": false})
		Zvuk.play("fall")


## Jak je věc zrovna vychýlená: [úhel, posun, měřítko].
func _pose(style: String, t: float, lean: float) -> Array:
	var fall := maxf(1.0 - t / LONG["wob"], 0.0)
	match style:
		"tree":
			return [sin(t * 34.0) * lean * fall, Vector2.ZERO, Vector2.ONE]
		"cactus":
			var jelly := sin(t * 46.0) * 0.09 * fall
			return [sin(t * 62.0) * 0.07 * fall, Vector2(sin(t * 75.0) * 3.5 * fall, 0), Vector2(1.0 + jelly, 1.0 - jelly)]
		"bush":
			var puff := sin(t * 26.0) * 0.14 * fall
			return [sin(t * 40.0) * 0.14 * fall, Vector2.ZERO, Vector2(1.0 + puff, 1.0 - puff * 0.7)]
		"stone":
			var hop := absf(sin(t * 17.0)) * 8.0 * fall
			return [sin(t * 30.0) * 0.05 * fall, Vector2(0, -hop), Vector2(1.0, 1.0)]
		"camp":
			return [sin(t * 28.0) * 0.06 * fall, Vector2.ZERO, Vector2(1.0 + sin(t * 20.0) * 0.04 * fall, 1.0)]
		"web":
			var stretch := sin(t * 36.0) * 0.1 * fall
			return [0.0, Vector2.ZERO, Vector2(1.0 + stretch, 1.0 + stretch)]
		"glow":
			var swell := absf(sin(t * 11.0)) * 0.28 * fall
			return [0.0, Vector2.ZERO, Vector2(1.0 + swell, 1.0 + swell)]
		_:
			return [0.0, Vector2(sin(t * 62.0) * 4.0 * fall, 0), Vector2.ONE]


func _process(delta: float) -> void:
	_rest = maxf(_rest - delta / Engine.time_scale, 0.0)
	if _acts.is_empty():
		return
	_check_board()
	var left: Array[Dictionary] = []
	var moved := false
	for act in _acts.duplicate():
		act["t"] += delta
		var kind: String = act["kind"]
		if kind == "wob":
			moved = true
			if act["t"] < LONG[kind]:
				map.wobbles[act["key"]] = _pose(act["style"], act["t"], act["lean"])
			else:
				map.wobbles.erase(act["key"])
		if kind == "worm":
			var cell: Vector2i = act["cell"]
			# Kámen mezitím někdo začal odklízet.
			if not map.obstacles.has(cell) or map.digging.has(cell) or act["t"] >= LONG[kind]:
				_show(cell)
				continue
			if not map.tucked.has(cell):
				map.tucked[cell] = true
				moved = true
			if not act["closed"] and act["t"] > 3.5:
				act["closed"] = true
				Zvuk.play("thud")
		if kind == "fish" and not act["down"] and act["t"] > 1.5:
			act["down"] = true
			Zvuk.play("plunge", 3.0)
		if kind == "frog" and not act["down"] and act["t"] > 0.6:
			act["down"] = true
			Zvuk.play("plunge", -4.0)
		if kind == "frog" and act["t"] >= LONG[kind]:
			map.frog_gone = false
		if kind == "eyes" and (not map.obstacles.has(act["cell"]) or map.digging.has(act["cell"])):
			continue
		if kind == "croc":
			_croc_step(act)
		if kind == "monkey" and not act["climbing"] and act["t"] > 1.1:
			act["climbing"] = true
			Zvuk.play("monkey", -3.0)
		if kind == "tumble":
			_sweep(act)
		if kind == "boulder" and not act["broken"] and act["t"] > 1.7:
			act["broken"] = true
			Zvuk.play("smash", -6.0)
		if act["t"] < LONG[kind]:
			left.append(act)
	# Vítr mohl cestou rozhýbat další věci.
	for act in _acts:
		if act["t"] == 0.0 and not left.has(act):
			left.append(act)
	_acts = left
	if moved:
		map.queue_redraw()
	_aim_beast()
	queue_redraw()


func _show(cell: Vector2i) -> void:
	map.tucked.erase(cell)
	map.queue_redraw()


func _draw() -> void:
	for act in _acts:
		var t: float = act["t"]
		match act["kind"]:
			"bits":
				_draw_bits(act, t)
			"apple":
				_draw_apple(act, t)
			"cone":
				_draw_cone(act, t)
			"monkey":
				_draw_monkey(act, t)
			"worm":
				_draw_worm(act, t)
			"splash":
				_draw_drops(act["at"], t, act["tint"], act.get("plain", false))
			"bubbles":
				_draw_bubbles(act["at"], t, act["tint"])
			"fish":
				_draw_fish(act, t)
			"eyes":
				_draw_eyes(act, t)
			"frog":
				_draw_frog_jump(act, t)
			"croc":
				_draw_croc_water(act, t)
			"tumble":
				_draw_tumble(act, t)
			"dust":
				var k := t / 0.6
				for i in 4:
					var side := Vector2((i - 1.5) * (6.0 + k * 16.0), -k * 10.0 - (i % 2) * 4.0)
					Fx.soft(self, act["at"] + side, 6.0 + k * 9.0, Color(0.72, 0.62, 0.46, 0.8 * (1.0 - k)))
			"boulder":
				_draw_boulder(act, t)
			"crumble":
				_draw_crumble(act, t)


## Překážka nakloněná kolem svého spodku.
func _leaning(cell: Vector2i, angle: float, pivot: Vector2) -> void:
	var picture := map.obstacle_picture(cell)
	var box: Rect2 = picture[1]
	draw_set_transform(pivot, angle)
	draw_texture_rect(picture[0], Rect2(box.position - pivot, box.size), false)
	draw_set_transform(Vector2.ZERO)


## Nejdřív se věc otřese a sesedne, pak z ní odletí kusy, dopadnou a zmizí v prachu.
func _draw_crumble(act: Dictionary, t: float) -> void:
	var box: Rect2 = act["box"]
	var foot := Vector2(box.get_center().x, box.end.y - box.size.y * 0.14)
	var tints: Array = {"wood": TWIGS, "bush": GREEN, "ore": [Color(1.0, 0.8, 0.3), Color(0.56, 0.54, 0.5)]}.get(act["what"],
		[Color(0.66, 0.63, 0.57), Color(0.5, 0.47, 0.43), Color(0.74, 0.55, 0.42)])
	if t < 0.3:
		var k := t / 0.3
		var shake := Vector2(sin(t * 90.0) * 5.0, 0)
		draw_set_transform(foot + shake, 0.0, Vector2(1.0 + k * 0.25, 1.0 - k * 0.65))
		draw_texture_rect(act["picture"], Rect2(box.position - foot, box.size), false, Color(1, 1, 1, 1.0 - k * 0.3))
		draw_set_transform(Vector2.ZERO)
		return
	var age := t - 0.3
	var fade := clampf((1.5 - age) / 0.5, 0.0, 1.0)
	for i in 8:
		var k := clampf(age * 1.4 - i * 0.02, 0.0, 1.0)
		Fx.soft(self, foot + Vector2.from_angle(i * TAU / 8.0) * Vector2(1.0, 0.5) * (8.0 + k * 34.0), 7.0 + k * 13.0, Color(0.75, 0.65, 0.48, 0.85 * (1.0 - k)))
	for i in 12:
		var side := sin(i * 2.4)
		var air := 0.42 + (i % 4) * 0.08
		var k := minf(age / air, 1.0)
		var at := foot + Vector2(side * (14.0 + (i % 3) * 16.0) * (0.3 + k), (i % 5) * 4.0 - 8.0 - sin(k * PI) * (30.0 + (i % 4) * 12.0))
		var r := 4.0 + (i % 3) * 2.2
		draw_set_transform(at, k * 9.0 * side + i)
		var piece := PackedVector2Array([Vector2(-r, -r * 0.5), Vector2(r * 0.2, -r), Vector2(r, 0), Vector2(r * 0.3, r * 0.8), Vector2(-r * 0.8, r * 0.5)])
		draw_colored_polygon(piece, Color(tints[i % tints.size()], fade))
		piece.append(piece[0])
		draw_polyline(piece, Color(LINE, fade), 1.6)
		draw_set_transform(Vector2.ZERO)


## Lístky, větvičky, třísky, ostny nebo jiskry, co po ťuknutí odlétnou.
func _draw_bits(act: Dictionary, t: float) -> void:
	var shape: String = act["shape"]
	var tints: Array = act["tints"]
	var fade := clampf((0.9 - t) / 0.35, 0.0, 1.0)
	for i in 7:
		var tint := Color(tints[i % tints.size()], fade)
		var x: float = sin(i * 2.4) * act["wide"] * (1.0 + t)
		var at: Vector2 = act["at"] + Vector2(x, sin(i * 1.3) * 8.0)
		if shape == "leaf" or shape == "twig":
			at += Vector2(sin(t * 7.0 + i) * 6.0, t * (34.0 + i * 7.0) - 6.0)
		elif shape == "spark":
			at += Vector2(0, -t * (20.0 + i * 5.0))
		else:
			at += Vector2(x * t, -(60.0 + i * 9.0) * t + 190.0 * t * t)
		draw_set_transform(at, sin(t * 9.0 + i * 1.7) + i)
		match shape:
			"leaf":
				draw_colored_polygon(PackedVector2Array([Vector2(-5, 0), Vector2(0, -3), Vector2(5, 0), Vector2(0, 3)]), tint)
			"twig":
				draw_line(Vector2(-6, 0), Vector2(6, 0), tint, 2.2)
				draw_line(Vector2(0, 0), Vector2(4, -4), tint, 1.6)
			"spine":
				draw_line(Vector2(-5, 0), Vector2(5, 0), tint, 1.8)
			"spark":
				var r := 2.5 + 3.5 * absf(sin(t * 14.0 + i))
				draw_line(Vector2(-r, 0), Vector2(r, 0), tint, 2.0)
				draw_line(Vector2(0, -r), Vector2(0, r), tint, 2.0)
			_:
				draw_colored_polygon(PackedVector2Array([Vector2(-4, -2), Vector2(3, -3), Vector2(4, 3), Vector2(-2, 3)]), tint)
		draw_set_transform(Vector2.ZERO)


## Šplouchnutí po ťuknutí: kruhy na hladině a kapky do vzduchu.
func _draw_drops(at: Vector2, t: float, tint: Color, plain: bool = false) -> void:
	for i in 0 if plain else 2:
		var k := t / 0.9 - i * 0.22
		if k > 0.0 and k < 1.0:
			draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
			Fx.ring(self, Vector2.ZERO, 6.0 + k * 34.0, Color(tint, 1.0 - k))
			draw_set_transform(Vector2.ZERO)
	if t < 0.55:
		for i in 7:
			var side := (i - 3) / 3.0
			var drop := at + Vector2(side * 46.0 * t, -(150.0 - absf(side) * 60.0) * t + 300.0 * t * t)
			Fx.dot(self, drop, 3.6 * (1.0 - t / 0.55) + 1.2, Color(tint.lerp(Color(0.6, 0.82, 1.0), 0.4), 1.0 - t))


func _draw_bubbles(at: Vector2, t: float, tint: Color) -> void:
	for i in 5:
		var k := t / 0.8 - i * 0.09
		if k > 0.0 and k < 1.0:
			var spot := at + Vector2(sin(i * 2.3) * 20.0, cos(i * 1.7) * 12.0 - k * 9.0)
			Fx.dot(self, spot, 2.0 + 6.0 * k, Color(tint, 1.0 - k * k))
			Fx.dot(self, spot + Vector2(-2, -2) * k, 1.0 + 1.6 * k, Color(0.9, 0.95, 0.95, 0.8 * (1.0 - k)))


func _draw_apple(act: Dictionary, t: float) -> void:
	var from: Vector2 = act["from"]
	var ground: float = act["ground"]
	var y := ground
	var turn := 0.0
	if t < 0.5:
		y = lerpf(from.y, ground, pow(t / 0.5, 2.0))
	elif t < 0.9:
		y = ground - sin((t - 0.5) / 0.4 * PI) * 14.0
	elif t < 1.15:
		y = ground - sin((t - 0.9) / 0.25 * PI) * 4.0
	var x := from.x + clampf(t - 0.5, 0.0, 0.8) * 18.0
	turn = clampf(t - 0.5, 0.0, 0.8) * 2.0
	var fade := clampf((4.0 - t) / 0.6, 0.0, 1.0)
	Fx.soft(self, Vector2(x, ground + 7.0), 12.0, Color(0, 0, 0, 0.35 * fade))
	draw_set_transform(Vector2(x, y), turn)
	Fx.dot(self, Vector2.ZERO, 11.0, Color(LINE, fade))
	Fx.dot(self, Vector2.ZERO, 9.0, Color(0.86, 0.16, 0.13, fade))
	Fx.dot(self, Vector2(-3, -3), 3.0, Color(1.0, 0.7, 0.62, fade))
	draw_line(Vector2(0, -9), Vector2(2, -15), Color(0.3, 0.18, 0.08, fade), 2.5)
	draw_colored_polygon(PackedVector2Array([Vector2(2, -12), Vector2(7, -16), Vector2(12, -13), Vector2(7, -10)]), Color(0.35, 0.66, 0.2, fade))
	draw_set_transform(Vector2.ZERO)


func _draw_cone(act: Dictionary, t: float) -> void:
	var from: Vector2 = act["from"]
	var ground: float = act["ground"]
	var y := ground
	if t < 0.5:
		y = lerpf(from.y, ground, pow(t / 0.5, 2.0))
	elif t < 0.8:
		y = ground - sin((t - 0.5) / 0.3 * PI) * 8.0
	var turn := clampf(t - 0.5, 0.0, 0.7) * 2.6
	var x := from.x + clampf(t - 0.5, 0.0, 0.7) * 12.0
	var fade := clampf((4.0 - t) / 0.6, 0.0, 1.0)
	Fx.soft(self, Vector2(x, ground + 6.0), 11.0, Color(0, 0, 0, 0.35 * fade))
	draw_set_transform(Vector2(x, y), turn, Vector2(1.0, 1.55))
	Fx.dot(self, Vector2.ZERO, 8.5, Color(LINE, fade))
	Fx.dot(self, Vector2.ZERO, 7.0, Color(0.55, 0.36, 0.2, fade))
	for i in 4:
		var row := -4.0 + i * 2.8
		draw_line(Vector2(-5, row - 1.5), Vector2(0, row + 1.0), Color(0.3, 0.18, 0.08, fade), 1.3)
		draw_line(Vector2(0, row + 1.0), Vector2(5, row - 1.5), Color(0.3, 0.18, 0.08, fade), 1.3)
	draw_set_transform(Vector2.ZERO)


## Opička: spadne z břízy, rozhlédne se, hbitě vyšplhá po kmeni a zmizí v koruně.
func _draw_monkey(act: Dictionary, t: float) -> void:
	var box: Rect2 = act["box"]
	var trunk := box.get_center().x
	var ground := box.end.y - box.size.y * 0.14
	var top := box.position.y + box.size.y * 0.3
	var at := Vector2(trunk + 22.0, ground)
	var fade := 1.0
	var climb := 0.0
	if t < 0.45:
		at.y = lerpf(top, ground, pow(t / 0.45, 2.0))
	elif t < 0.7:
		at.y = ground - sin((t - 0.45) / 0.25 * PI) * 10.0
	elif t < 1.7:
		pass
	elif t < 2.1:
		at = at.lerp(Vector2(trunk, ground - 12.0), (t - 1.7) / 0.4) - Vector2(0, sin((t - 1.7) / 0.4 * PI) * 16.0)
	else:
		climb = clampf((t - 2.1) / 1.0, 0.0, 1.0)
		at = Vector2(trunk + sin(t * 26.0) * 3.0, lerpf(ground - 12.0, top - 6.0, climb))
		fade = clampf((1.0 - climb) / 0.25, 0.0, 1.0)
	var fur := Color(0.5, 0.32, 0.18, fade)
	var skin := Color(0.94, 0.76, 0.56, fade)
	var dark := Color(LINE, fade)
	var step := sin(t * 24.0) * 5.0 if climb > 0.0 else 0.0
	# Ocas do oblouku.
	var tail := PackedVector2Array()
	for i in 12:
		var k := i / 11.0
		tail.append(at + Vector2(6.0 + sin(k * PI * 1.5) * 15.0, -6.0 + k * 4.0 - sin(k * PI) * 14.0 + sin(t * 7.0) * 2.0 * k))
	draw_polyline(tail, dark, 5.5)
	draw_polyline(tail, fur, 3.0)
	for side: float in [-1.0, 1.0]:
		draw_line(at + Vector2(side * 5, -8), at + Vector2(side * 11, -16 - step * side), dark, 5.5)
		draw_line(at + Vector2(side * 5, -8), at + Vector2(side * 11, -16 - step * side), fur, 3.0)
		draw_line(at + Vector2(side * 4, 0), at + Vector2(side * 9, 8 + step * side), dark, 5.5)
		draw_line(at + Vector2(side * 4, 0), at + Vector2(side * 9, 8 + step * side), fur, 3.0)
	Fx.dot(self, at + Vector2(0, -4), 9.0, dark)
	Fx.dot(self, at + Vector2(0, -4), 7.4, fur)
	var head := at + Vector2(0, -18)
	for side: float in [-9.0, 9.0]:
		Fx.dot(self, head + Vector2(side, -1), 5.0, dark)
		Fx.dot(self, head + Vector2(side, -1), 3.4, skin)
	Fx.dot(self, head, 10.0, dark)
	Fx.dot(self, head, 8.4, fur)
	# Zezadu na kmeni obličej není vidět.
	if climb <= 0.0:
		var look := sin(t * 5.0) * 2.0
		Fx.dot(self, head + Vector2(look, 2), 6.2, skin)
		for side: float in [-2.6, 2.6]:
			Fx.dot(self, head + Vector2(side + look, 0), 1.6, dark)
		draw_arc(head + Vector2(look, 3), 3.0, 0.4, PI - 0.4, 6, dark, 1.2)


## Kámen se nakloní, zpod něj vykoukne červík a zase si ho stáhne na sebe.
func _draw_worm(act: Dictionary, t: float) -> void:
	var cell: Vector2i = act["cell"]
	var box: Rect2 = map.obstacle_picture(cell)[1]
	var floor_y := box.end.y - box.size.y * 0.1
	var pivot := Vector2(box.position.x + box.size.x * 0.12, floor_y)
	var tilt := -0.95
	if t < 0.5:
		tilt *= ease(t / 0.5, 0.4)
	elif t > 3.05:
		tilt *= 1.0 - ease(clampf((t - 3.05) / 0.45, 0.0, 1.0), 2.2)
	var hole := Vector2(box.get_center().x + box.size.x * 0.1, floor_y - 2.0)
	draw_set_transform(hole, 0.0, Vector2(1.0, 0.42))
	Fx.dot(self, Vector2.ZERO, box.size.x * 0.34, Color(0.16, 0.11, 0.07))
	draw_set_transform(Vector2.ZERO)
	_leaning(cell, tilt, pivot)
	# Červík: vyleze, rozhlédne se, chytí okraj kamene a zmizí s ním.
	var out := clampf((t - 0.35) / 0.5, 0.0, 1.0) * clampf((3.5 - t) / 0.3, 0.0, 1.0)
	if out > 0.02:
		var head := hole + Vector2(sin(t * 3.4) * 9.0, -30.0 * out + sin(t * 9.0) * 2.0)
		if t > 2.5:
			var edge := pivot + Vector2(box.size.x * 0.72, -box.size.y * 0.12).rotated(tilt)
			head = head.lerp(edge, clampf((t - 2.5) / 0.45, 0.0, 1.0))
		var points: Array[Vector2] = []
		for i in 7:
			var k := i / 6.0
			points.append(hole.lerp(head, k) + Vector2(sin(k * PI * 2.0 + t * 7.0) * 5.0 * (1.0 - k), 0))
		for i in points.size():
			Fx.dot(self, points[i], 7.6, Color(LINE, 1.0))
		for i in points.size():
			Fx.dot(self, points[i], 5.8, Color(0.93, 0.55, 0.55) if i % 2 == 0 else Color(0.87, 0.46, 0.48))
		Fx.dot(self, head, 9.0, LINE)
		Fx.dot(self, head, 7.4, Color(0.95, 0.6, 0.58))
		var blink := 0.6 if fmod(t, 1.3) < 0.12 else 2.8
		for side: float in [-3.6, 3.6]:
			Fx.dot(self, head + Vector2(side, -2), blink + 0.6, Color.WHITE)
			Fx.dot(self, head + Vector2(side + sin(t * 2.5) * 1.2, -2), blink * 0.55, LINE)
	if t > 3.5:
		var k := clampf((t - 3.5) / 0.5, 0.0, 1.0)
		for i in 5:
			Fx.soft(self, Vector2(box.get_center().x + (i - 2) * (10.0 + k * 10.0), floor_y - k * 6.0), 7.0 + k * 8.0, Color(0.72, 0.62, 0.46, 0.8 * (1.0 - k)))


func _splash(at: Vector2, t: float, tint: Color = Color(0.92, 0.98, 1.0), spread: float = 130.0) -> void:
	if t < 0.0 or t > 1.3:
		return
	for i in 4 if spread > 0.0 else 0:
		var k := t / 1.1 - i * 0.14
		if k > 0.0 and k < 1.0:
			Fx.ring(self, at, 16.0 + k * spread, Color(tint, 1.0 - k))
	if t < 0.8:
		var k := t / 0.8
		Fx.soft(self, at, 40.0 + k * 30.0, Color(tint, 0.85 * (1.0 - k)))
		for i in 18:
			var angle := -PI + (i + 0.5) / 18.0 * PI
			var speed := 110.0 + (i * 37) % 80
			var drop := at + Vector2(cos(angle) * speed * t, sin(angle) * speed * t * 1.5 + 260.0 * t * t)
			Fx.dot(self, drop, 5.5 * (1.0 - k) + 1.5, Color(tint.darkened(0.08), 1.0 - k * 0.6))


## Dvě žlutá očka v dutině: rozsvítí se, rozhlédnou se, dvakrát mrknou a zhasnou.
func _draw_eyes(act: Dictionary, t: float) -> void:
	var at: Vector2 = act["at"]
	var k: float = float(act["wide"]) / 100.0
	var seen := clampf(t / 0.5, 0.0, 1.0) * clampf((5.0 - t) / 0.5, 0.0, 1.0)
	var open := 0.12 if absf(t - 1.9) < 0.09 or absf(t - 3.4) < 0.09 else 1.0
	var look := Vector2(sin(t * 1.9) * 1.2, 0) * k
	draw_set_transform(at, 0.0, Vector2(0.75, 1.0))
	draw_circle(Vector2.ZERO, 7.5 * k, Color(0.07, 0.04, 0.02, seen))
	draw_set_transform(Vector2.ZERO)
	for side in [-1.0, 1.0]:
		var eye: Vector2 = at + Vector2(side * 2.7 * k, -0.5 * k) + look
		Fx.soft(self, eye, 8.0 * k, Color(1.0, 0.85, 0.2, 0.75 * seen * open))
		draw_set_transform(eye, 0.0, Vector2(1.0, open))
		draw_circle(Vector2.ZERO, 2.1 * k, Color(1.0, 0.93, 0.4, seen))
		draw_circle(look * 0.4, 0.8 * k, Color(0.1, 0.05, 0.0, seen))
		draw_set_transform(Vector2.ZERO)


func _draw_frog_jump(act: Dictionary, t: float) -> void:
	var from: Vector2 = act["from"]
	var to: Vector2 = act["to"]
	draw_texture_rect(Art.named("deco_lily"), Rect2(from - Vector2(19, 13), Vector2(38, 38)), false)
	var k := t / 0.6
	if k < 1.0:
		GameMap.draw_frog(self, from.lerp(to, k) - Vector2(0, sin(k * PI) * 46.0), 1.0 + 0.25 * sin(k * PI), 1.0)
	else:
		_splash(to, t - 0.6, Color(0.92, 0.98, 1.0), 40.0)


func _draw_fish(act: Dictionary, t: float) -> void:
	var middle: Vector2 = act["middle"]
	# Ryba i šplouchnutí se vejdou do vody: podle její šířky je ryba velká a skok dlouhý.
	var room: float = act["room"]
	var fit := clampf(room / 150.0, 0.34, 0.62)
	var span := maxf(room - 86.0 * fit, 8.0)
	var high := clampf(room * 1.3, 54.0, maxf(middle.y - 36.0, 54.0))
	var from := middle + Vector2(-span, 4)
	var to := middle + Vector2(span, 4)
	_splash(from, t, Color(0.92, 0.98, 1.0), room * 0.7)
	_splash(to, t - 1.5, Color(0.92, 0.98, 1.0), room * 0.7)
	var k := (t - 0.1) / 1.45
	if k <= 0.0 or k >= 1.0:
		return
	var at := from.lerp(to, k) - Vector2(0, sin(k * PI) * high)
	var speed := Vector2(to.x - from.x, -cos(k * PI) * PI * high)
	var grow := fit * clampf(k / 0.12, 0.3, 1.0) * clampf((1.0 - k) / 0.12, 0.3, 1.0)
	draw_set_transform(at, clampf(speed.angle(), -1.2, 1.2), Vector2(grow, grow))
	var wag := sin(t * 22.0) * 8.0
	var tail := PackedVector2Array([Vector2(-48, -8), Vector2(-86, -34 + wag), Vector2(-72, wag), Vector2(-86, 34 + wag), Vector2(-48, 8)])
	_shape(tail, Color(0.2, 0.45, 0.42))
	_shape(PackedVector2Array([Vector2(-18, -28), Vector2(-2, -50), Vector2(26, -44), Vector2(30, -26)]), Color(0.2, 0.45, 0.42))
	var body := PackedVector2Array()
	for i in 24:
		var a := i * TAU / 24.0
		body.append(Vector2(cos(a) * 66.0, sin(a) * (34.0 if cos(a) > -0.3 else 34.0 * (1.0 + (cos(a) + 0.3)) + 6.0)))
	_shape(body, Color(0.3, 0.62, 0.55))
	var belly := PackedVector2Array()
	for i in 11:
		var a := 0.25 + i * (PI - 0.7) / 10.0
		belly.append(Vector2(cos(a) * 62.0, sin(a) * 30.0))
	draw_colored_polygon(belly, Color(0.93, 0.86, 0.62))
	for spot: Vector2 in [Vector2(-28, -10), Vector2(-10, -18), Vector2(-6, -4), Vector2(-30, 4), Vector2(10, -14)]:
		Fx.dot(self, spot, 5.0, Color(0.17, 0.36, 0.33))
	draw_arc(Vector2(24, -2), 24.0, -0.9, 0.9, 10, LINE, 2.5)
	_shape(PackedVector2Array([Vector2(8, 6), Vector2(-14, 36), Vector2(16, 24)]), Color(0.2, 0.45, 0.42))
	Fx.dot(self, Vector2(42, -10), 11.0, LINE)
	Fx.dot(self, Vector2(42, -10), 9.0, Color.WHITE)
	Fx.dot(self, Vector2(45, -10), 4.5, LINE)
	draw_polyline(PackedVector2Array([Vector2(66, 4), Vector2(54, 10), Vector2(44, 9)]), LINE, 3.0)
	draw_set_transform(Vector2.ZERO)


func _shape(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, LINE, 3.0)


## Balvan se skutálí po úbočí a u paty hory se rozsype. Z hory ven nevypadne.
func _draw_boulder(act: Dictionary, t: float) -> void:
	var box: Rect2 = act["box"]
	var middle := box.get_center()
	var size := box.size.x
	var radius := size * 0.085
	var start := middle + Vector2(0, -size * 0.34)
	var end := middle + Vector2(size * 0.3, size * 0.34)
	if t < 1.7:
		var k := pow(t / 1.7, 1.6)
		var hop := absf(sin(k * PI * 3.0)) * size * 0.09 * (1.0 - k * 0.5)
		var at := start.lerp(end, k) - Vector2(0, hop)
		for i in 4:
			var back := maxf(k - 0.07 * (i + 1), 0.0)
			Fx.soft(self, start.lerp(end, back), radius * (0.9 - i * 0.12), Color(0.75, 0.66, 0.52, 0.55 - i * 0.12))
		draw_set_transform(at, k * 14.0)
		var rock := PackedVector2Array()
		for i in 8:
			rock.append(Vector2.from_angle(i * TAU / 8.0) * radius * (1.0 if i % 2 == 0 else 0.82))
		_shape(rock, Color(0.56, 0.54, 0.5))
		draw_line(Vector2(-radius * 0.4, -radius * 0.2), Vector2(radius * 0.2, radius * 0.3), Color(0.36, 0.34, 0.31), 2.0)
		draw_set_transform(Vector2.ZERO)
		return
	var k := clampf((t - 1.7) / 0.5, 0.0, 1.0)
	var fade := clampf((3.2 - t) / 0.7, 0.0, 1.0)
	for i in 5:
		var side := (i - 2) / 2.0
		var at := end + Vector2(side * size * 0.14 * k - size * 0.02, -sin(k * PI) * size * 0.1 * (1.0 - absf(side) * 0.4) + absf(side) * 4.0)
		Fx.dot(self, at, radius * 0.48, Color(LINE, fade))
		Fx.dot(self, at, radius * 0.34, Color(0.58, 0.56, 0.52, fade))
	if k < 1.0:
		for i in 6:
			Fx.soft(self, end + Vector2((i - 2.5) * size * 0.05 * (0.4 + k), -k * size * 0.07), size * 0.05 + k * size * 0.07, Color(0.76, 0.66, 0.5, 0.9 * (1.0 - k)))


# --- Krokodýl z brčálu ---

const CROC_SIZE := 67.0

func _croc_step(act: Dictionary) -> void:
	var t: float = act["t"]
	var middle: Vector2 = act["middle"]
	if act["step"] == 0 and t > 1.55:
		act["step"] = 1
		Zvuk.play("splash", 4.0)
		Zvuk.play("growl")
		_add("splash", {"at": middle + Vector2(-28, 12), "tint": Color(0.6, 0.66, 0.42), "plain": true})
		_add("splash", {"at": middle + Vector2(30, 14), "tint": Color(0.6, 0.66, 0.42), "plain": true})
	elif act["step"] == 1 and t > 2.3:
		act["step"] = 2
		Zvuk.play("snap", 3.0)
	elif act["step"] == 2 and t > 3.2:
		act["step"] = 3
		Zvuk.play("mud")


## Okénko se zvířetem: spodní okraj je hladina, co je pod ní, není vidět.
func _aim_beast() -> void:
	var croc: Array = _acts.filter(func(a: Dictionary) -> bool: return a["kind"] == "croc")
	if croc.is_empty():
		if _pool != null:
			_pool.visible = false
			_foam.visible = false
		return
	if _pool == null:
		_pool = Control.new()
		_pool.clip_contents = true
		_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_pool)
		_beast = Node2D.new()
		_beast.draw.connect(_draw_beast)
		_pool.add_child(_beast)
		_foam = Node2D.new()
		_foam.draw.connect(_draw_foam)
		add_child(_foam)
	var line := _waterline(croc[0]["middle"])
	_pool.position = Vector2(line.x - 140.0, line.y - 260.0)
	_pool.size = Vector2(300, 260)
	_beast.position = line - _pool.position
	_pool.visible = true
	_beast.queue_redraw()
	_foam.position = line
	_foam.visible = true
	_foam.queue_redraw()


func _draw_foam() -> void:
	var croc: Array = _acts.filter(func(a: Dictionary) -> bool: return a["kind"] == "croc")
	if croc.is_empty():
		return
	var t: float = croc[0]["t"]
	var wet: float = clampf(_croc_pose(t)[0] / 0.2, 0.0, 1.0)
	if wet <= 0.0:
		return
	var size := CROC_SIZE
	# Vystrčená hlava kouká po hladině celá, při výpadu z ní trčí jen krk (ten je vlevo).
	var up: float = clampf((_croc_pose(t)[0] - 0.7) / 0.3, 0.0, 1.0)
	var at := lerpf(size * 0.06, -size * 0.2, up)
	var wide := lerpf(size * 0.4, size * 0.29, up)
	_foam.draw_set_transform(Vector2(at, 1.0), 0.0, Vector2(1.0, 0.2))
	Fx.soft(_foam, Vector2.ZERO, wide * 1.25, Color(0.32, 0.38, 0.22, wet))
	Fx.dot(_foam, Vector2.ZERO, wide * 0.82, Color(0.29, 0.35, 0.2, 0.9 * wet))
	_foam.draw_set_transform(Vector2.ZERO)
	for i in 11:
		var x := at + (i - 5) * wide * 0.17
		Fx.dot(_foam, Vector2(x, sin(t * 11.0 + i * 1.9) * 1.5 + (i % 2) * 2.0), 2.0 + (i * 3) % 3, Color(0.62, 0.63, 0.42, 0.85 * wet))


func _waterline(middle: Vector2) -> Vector2:
	# U horního kraje mapy je hladina níž, ať tlama nezaleze pod lištu.
	return middle + Vector2(0, 40.0 if middle.y < 200.0 else 20.0)


## [jak moc je venku, náklon hlavy, otevření tlamy]
func _croc_pose(t: float) -> Array:
	var out := 0.0
	var lift := 0.0
	var open := 0.0
	if t < 0.5:
		out = 0.0
	elif t < 1.5:
		# Pomalu vystrčí oči.
		out = 0.68 * ease((t - 0.5) / 0.6, 0.5) if t < 1.1 else 0.68
	elif t < 1.95:
		# Výpad.
		var k := ease((t - 1.5) / 0.45, 0.35)
		out = lerpf(0.68, 1.0, k)
		lift = -0.42 * k
		open = 0.75 * k
	elif t < 2.3:
		out = 1.0
		lift = -0.42
		open = 0.75 + 0.08 * sin(t * 26.0)
	elif t < 2.4:
		# Sklapnutí.
		out = 1.0
		var k := (t - 2.3) / 0.1
		lift = lerpf(-0.42, -0.16, k)
		open = 0.75 * (1.0 - k)
	elif t < 3.1:
		out = 1.0 - 0.18 * clampf((t - 2.4) / 0.3, 0.0, 1.0)
		lift = -0.16 + sin((t - 2.4) * 22.0) * 0.1 * clampf((3.0 - t) / 0.6, 0.0, 1.0)
	else:
		out = 0.82 * (1.0 - ease(clampf((t - 3.1) / 0.8, 0.0, 1.0), 1.8))
		lift = -0.16
	return [out, lift, open]


func _draw_beast() -> void:
	var croc: Array = _acts.filter(func(a: Dictionary) -> bool: return a["kind"] == "croc")
	if croc.is_empty():
		return
	var t: float = croc[0]["t"]
	var pose := _croc_pose(t)
	var out: float = pose[0]
	if out <= 0.01:
		return
	var size := CROC_SIZE
	var unit := size / 64.0
	# Kloub čelisti v obrázku je na (14, 37).
	var hinge := Vector2(-size * 0.27, lerpf(36.0 * unit, -13.0 * unit, out))
	var shake := sin(t * 40.0) * 3.0 if t > 2.3 and t < 2.6 else 0.0
	hinge.x += shake
	var lift: float = pose[1]
	var open: float = pose[2]
	var corner := -Vector2(14.0, 37.0) * unit
	var box := Rect2(corner, Vector2(size, size))
	if open > 0.02:
		# Tmavá tlama mezi čelistmi.
		var top := Vector2(44.0 * unit, -2.0 * unit).rotated(lift - open * 0.75)
		var low := Vector2(42.0 * unit, 4.0 * unit).rotated(lift + open * 0.25)
		_beast.draw_colored_polygon(PackedVector2Array([hinge, hinge + top, hinge + top.lerp(low, 0.5) * 0.86, hinge + low]), Color(0.42, 0.08, 0.09))
		_beast.draw_line(hinge + low * 0.2, hinge + low * 0.66, Color(0.85, 0.38, 0.42), 6.0 * open)
	_beast.draw_set_transform(hinge, lift + open * 0.25)
	_beast.draw_texture_rect(Art.named("krok_celist"), box, false)
	_beast.draw_set_transform(hinge, lift - open * 0.75)
	_beast.draw_texture_rect(Art.named("krok_hlava"), box, false)
	_beast.draw_set_transform(Vector2.ZERO)


## Voda kolem: bublinky, kruhy a pěna u hladiny (hlava sama je v okénku).
func _draw_croc_water(act: Dictionary, t: float) -> void:
	var middle: Vector2 = act["middle"]
	var line := _waterline(middle)
	if t < 1.5:
		for i in 9:
			var k := fposmod(t * 1.7 + i * 0.29, 1.0)
			var spot := middle + Vector2(sin(i * 2.6) * 28.0, cos(i * 3.1) * 11.0 + 6.0)
			Fx.dot(self, spot, 1.5 + 5.0 * k, Color(0.74, 0.84, 0.5, (1.0 - k) * clampf(t / 0.3, 0.0, 1.0)))
		draw_set_transform(middle + Vector2(0, 10), 0.0, Vector2(1.0, 0.45))
		Fx.soft(self, Vector2.ZERO, 21.0 + 18.0 * clampf(t / 1.2, 0.0, 1.0), Color(0.05, 0.16, 0.08, 0.7))
		draw_set_transform(Vector2.ZERO)
	var wet := clampf((t - 0.5) / 0.2, 0.0, 1.0) * clampf((4.2 - t) / 0.4, 0.0, 1.0)
	if wet > 0.0:
		draw_set_transform(line, 0.0, Vector2(1.0, 0.26))
		Fx.soft(self, Vector2.ZERO, 26.0, Color(0.5, 0.6, 0.35, 0.5 * wet))
		draw_set_transform(Vector2.ZERO)
		# Dvě tenké vlnky po stranách krku, rozbíhají se a mizí.
		for i in 2:
			var k := fposmod(t * 0.8 + i * 0.5, 1.0)
			var rx := 30.0 + k * 14.0
			var tint := Color(0.8, 0.79, 0.54, (1.0 - k) * wet)
			for side: float in [-1.0, 1.0]:
				draw_polyline(PackedVector2Array([line + Vector2(side * rx * 0.45, rx * 0.31), line + Vector2(side * rx * 0.82, rx * 0.26),
					line + Vector2(side * rx * 0.97, rx * 0.13), line + Vector2(side * rx, -rx * 0.04)]), tint, 1.8, true)
	_splash(middle + Vector2(0, 8), t - 1.55, Color(0.66, 0.72, 0.46), 0.0)


# --- Suchý keř hnaný větrem ---

## Tři keře: [zpoždění, posun řady, velikost, délka skoku, výška skoku, rychlost].
const BALLS := [[0.25, 0.0, 104.0, 250.0, 84.0, 470.0], [0.55, -96.0, 58.0, 170.0, 54.0, 520.0], [0.85, 78.0, 44.0, 135.0, 40.0, 560.0]]


## Kde keř je (bez výskoku) a jak vysoko.
func _ball(spec: Array, row: float, t: float) -> Array:
	var age: float = t - spec[0]
	var x: float = -90.0 + age * spec[5]
	var phase := fposmod((x + 90.0) / spec[3], 1.0)
	var y: float = clampf(row + spec[1], 160.0, 500.0) + sin(age * 2.2 + spec[1]) * 16.0
	return [Vector2(x, y), sin(phase * PI) * spec[4], phase, age]


## Vítr po cestě rozhýbe kaktusy, stromy a křoví, kolem kterých zrovna letí.
func _sweep(act: Dictionary) -> void:
	var front: float = -90.0 + (act["t"] - 0.1) * 500.0
	var passed: Dictionary = act["passed"]
	for cell: Vector2i in map.obstacles:
		var kind: String = map.obstacles[cell]
		if passed.has(cell) or map.digging.has(cell) or _busy(str(cell)):
			continue
		if (kind == "cactus" or kind in LEAFY or kind in TWIGGY or kind in BUSHES) and map.cell_center(cell).x < front:
			passed[cell] = true
			_wobble(cell, "cactus" if kind == "cactus" else "bush" if kind in BUSHES else "tree", 0.14)


func _draw_tumble(act: Dictionary, t: float) -> void:
	var row: float = act["row"]
	var wide := float(GameMap.COLS * GameMap.TILE)
	var gust := sin(clampf(t / LONG["tumble"], 0.0, 1.0) * PI)
	# Písečný opar a šmouhy větru přes celou mapu.
	for i in 6:
		var x := fposmod(t * (330.0 + i * 40.0) + i * 271.0, wide + 400.0) - 200.0
		draw_set_transform(Vector2(x, 50.0 + i * 96.0), 0.0, Vector2(2.6, 0.7))
		Fx.soft(self, Vector2.ZERO, 70.0, Color(0.93, 0.8, 0.55, 0.3 * gust))
		draw_set_transform(Vector2.ZERO)
	for i in 14:
		var x := t * (620.0 + (i % 4) * 110.0) - 260.0 - (i * 173) % 620
		var y := 34.0 + (i * 131) % 510
		var points := PackedVector2Array()
		for k in 9:
			var px := x + k * 15.0
			points.append(Vector2(px, y + sin(px * 0.024 + i) * 9.0))
		if x < wide and x + 120.0 > 0.0:
			draw_polyline(points, Color(1.0, 0.95, 0.82, 0.55 * gust), 2.0, true)
	# Zrnka písku.
	for i in 60:
		var x := fposmod(t * (520.0 + (i * 37) % 260) + i * 97.0, wide + 200.0) - 100.0
		var y := 20.0 + (i * 59) % 540 + sin(t * 8.0 + i) * 6.0
		Fx.dot(self, Vector2(x, y), 1.4 + (i % 3) * 0.7, Color(0.95, 0.83, 0.56, 0.85 * gust))
	for n in BALLS.size():
		var spec: Array = BALLS[n]
		var state := _ball(spec, row, t)
		var ground: Vector2 = state[0]
		var height: float = state[1]
		var phase: float = state[2]
		if state[3] < 0.0:
			continue
		var size: float = spec[2]
		# Prach po každém dopadu.
		var hops := int((ground.x + 90.0) / spec[3])
		for h in range(maxi(hops - 1, 1), hops + 1):
			var when: float = spec[0] + h * spec[3] / spec[5]
			var since: float = (t - when) / 0.55
			if since > 0.0 and since < 1.0:
				var spot: Vector2 = _ball(spec, row, when)[0] + Vector2(0, size * 0.38)
				for i in 5:
					Fx.soft(self, spot + Vector2((i - 2) * size * (0.14 + since * 0.26), -since * size * 0.24), size * (0.12 + since * 0.2), Color(0.9, 0.76, 0.52, 0.85 * (1.0 - since)))
		if ground.x < -size or ground.x > wide + size:
			continue
		var high: float = height / spec[4]
		draw_set_transform(ground + Vector2(0, size * 0.42), 0.0, Vector2(1.0, 0.36))
		Fx.soft(self, Vector2.ZERO, size * (0.52 - 0.18 * high), Color(0.12, 0.07, 0.02, 0.55 - 0.25 * high))
		draw_set_transform(Vector2.ZERO)
		var at := ground - Vector2(0, height)
		# Při dopadu se splácne.
		var squash: float = maxf(1.0 - minf(phase, 1.0 - phase) * 9.0, 0.0) * 0.24
		var spin: float = (ground.x + 90.0) / (size * 0.42)
		draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0 + squash, 1.0 - squash), 0.0, at + Vector2(0, size * squash * 0.5)) * Transform2D(spin, Vector2.ZERO))
		draw_texture_rect(Art.named("chmyri" if n != 1 else "chmyri_b"), Rect2(-size / 2.0, -size / 2.0, size, size), false)
		draw_set_transform(Vector2.ZERO)
		# Ulámané větvičky za ním.
		for i in 5:
			var k := fposmod(t * 2.3 + i * 0.21 + n * 0.4, 1.0)
			var from := at + Vector2(-size * 0.4 - k * size * 1.3, sin(i * 2.9) * size * 0.4 + k * k * size * 0.5)
			var turn := Vector2.from_angle(t * 12.0 + i * 2.0) * 6.0
			draw_line(from - turn, from + turn, Color(0.55, 0.39, 0.2, 1.0 - k), 2.0)
