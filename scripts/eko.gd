extends Node2D
## EM (eko mapa): velká mapa osady. Běží pořád, i když je hráč na bojišti.

signal changed(wood: int)
signal hint(text: String)

const Art := preload("res://scripts/art.gd")

const TILE := 64
const SIZE := Vector2i(40, 24)
const VIEW := Vector2(1280, 720)
const BAR := 72.0
const WALK_SPEED := 2.5 * TILE
const CHOP_TIME := 2.0
const BUILD_TIME := 3.0
const FIRST_COST := 2
const NEXT_COST := 10
const BUILDINGS := {"sawmill": "Pila", "house": "Domeček"}

var wood: int = 2
## Vybraná stavba k umístění, "" = nic.
var placing: String = ""
var buildings: Dictionary = {}
## Co na mapě leží: pole -> "tree", "rock", "berry", "deer".
var things: Dictionary = {}

var man := Vector2.ZERO
var _look: float = 1.0
var _clock: float = 0.0
var _ground: Node2D
var _state: String = "idle"
var _target := Vector2.ZERO
var _tree := Vector2i(-1, -1)
var _site := Vector2i.ZERO
var _site_kind: String = ""
var _timer: float = 0.0
var _left: Dictionary = {}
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
	man = center(SIZE / 2)
	_scroll_to(VIEW / 2.0 - man)


func cost() -> int:
	return FIRST_COST if buildings.is_empty() and _site_kind == "" else NEXT_COST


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


func choose(kind: String) -> void:
	placing = kind
	if kind == "":
		hint.emit("")
	elif wood < cost():
		placing = ""
		hint.emit("Potřebuješ %d dřeva" % cost())
	else:
		hint.emit("%s: ťukni na volné místo" % BUILDINGS[kind])


## Ťuknutí na pole mapy.
func tap(cell: Vector2i) -> void:
	if not Rect2i(Vector2i.ZERO, SIZE).has_point(cell):
		return
	# Strom je vyšší než dlaždice: ťuknutí do koruny patří stromu pod ním.
	if placing == "" and not things.has(cell):
		for y in [1, 2]:
			if things.get(cell + Vector2i(0, y), "") == "tree":
				cell += Vector2i(0, y)
				break
	if placing != "":
		_start_building(cell)
	elif _state == "to_site" or _state == "building":
		hint.emit("Člověk právě staví")
	elif things.get(cell, "") == "tree":
		if buildings.is_empty():
			hint.emit("Nejdřív postav pilu nebo domeček, ať je kam nosit")
		else:
			_go_chop(cell)
			hint.emit("Jde kácet")
	elif things.has(cell):
		hint.emit({"rock": "Kámen", "berry": "Bobule", "deer": "Zvěř"}[things[cell]] + " půjde těžit později")
	else:
		_state = "walk"
		_target = center(cell)


func _start_building(cell: Vector2i) -> void:
	if not _room_for(cell):
		hint.emit("Tady není dost místa")
		return
	if _state == "to_site" or _state == "building":
		hint.emit("Člověk ještě staví")
		return
	wood -= cost()
	changed.emit(wood)
	_site = cell
	_site_kind = placing
	placing = ""
	_state = "to_site"
	_target = center(cell)
	hint.emit("Jde stavět")


## Stavba je velká: potřebuje volno i po stranách a nad sebou.
func _room_for(cell: Vector2i) -> bool:
	for x in [-1, 0, 1]:
		for y in [-1, 0]:
			if things.has(cell + Vector2i(x, y)):
				return false
	for other in buildings:
		if absi(other.x - cell.x) <= 2 and absi(other.y - cell.y) <= 1:
			return false
	return true


func _go_chop(cell: Vector2i) -> void:
	_tree = cell
	_state = "to_tree"
	_target = center(cell)


func _nearest(cells: Array) -> Vector2i:
	var best := Vector2i(-1, -1)
	for cell in cells:
		if best.x < 0 or man.distance_squared_to(center(cell)) < man.distance_squared_to(center(best)):
			best = cell
	return best


func _process(delta: float) -> void:
	_clock += delta
	if absf(_target.x - man.x) > 1.0 and _state in ["walk", "to_tree", "to_site", "carry"]:
		_look = signf(_target.x - man.x)
	match _state:
		"walk", "to_tree", "to_site", "carry":
			man = man.move_toward(_target, WALK_SPEED * delta)
			if man.is_equal_approx(_target):
				_arrived()
		"chop":
			_timer -= delta
			if _timer <= 0.0:
				_chopped()
		"building":
			_timer -= delta
			if _timer <= 0.0:
				buildings[_site] = _site_kind
				_site_kind = ""
				_state = "idle"
				man += Vector2(0, TILE * 0.7)
				changed.emit(wood)
				hint.emit("Hotovo. Ťukni na strom a bude nosit dřevo")
	if visible:
		queue_redraw()


func _arrived() -> void:
	match _state:
		"walk":
			_state = "idle"
		"to_tree":
			_state = "chop"
			# S pilou jde kácení dvakrát rychleji.
			_timer = CHOP_TIME / (2.0 if buildings.values().has("sawmill") else 1.0)
		"to_site":
			_state = "building"
			_timer = BUILD_TIME
		"carry":
			wood += 1
			changed.emit(wood)
			if things.get(_tree, "") != "tree":
				_tree = _nearest(things.keys().filter(func(c: Vector2i) -> bool: return things[c] == "tree"))
			if _tree.x < 0:
				_state = "idle"
			else:
				_go_chop(_tree)


func _chopped() -> void:
	_left[_tree] = _left.get(_tree, 10) - 1
	if _left[_tree] <= 0:
		things.erase(_tree)
	_state = "carry"
	_target = center(_nearest(buildings.keys()))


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
			tap(Vector2i((local / TILE).floor()))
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
		items.append([center(cell).y + 20.0, buildings[cell], center(cell), 190.0])
	for cell in things:
		if not view.has_point(center(cell)):
			continue
		var kind: String = things[cell]
		var seed_value := absi(hash(cell))
		var at := center(cell) + Vector2(seed_value % 17 - 8, (seed_value / 17) % 9 - 4)
		var size: float = {"tree": 150.0, "rock": 70.0, "berry": 58.0, "deer": 64.0}[kind]
		if kind == "tree":
			size += seed_value % 30 - 12
			if seed_value % 3 == 0:
				kind = "tree2"
		items.append([at.y, kind, at, size])
	var walking := _state in ["walk", "to_tree", "to_site", "carry"]
	var bob := absf(sin(_clock * 11.0)) * 4.0 if walking else 0.0
	items.append([man.y + 1.0, "worker", man - Vector2(0, bob), 104.0])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if _site_kind != "":
		draw_rect(Rect2(center(_site) - Vector2(80, 40), Vector2(160, 70)), Color(1, 1, 1, 0.3))
	for item in items:
		_sprite(item[1], item[2], item[3], _look if item[1] == "worker" else 1.0)
	if _state == "carry":
		draw_line(man + Vector2(-24, -34 - bob), man + Vector2(24, -42 - bob), Color(0.17, 0.11, 0.07), 13.0)
		draw_line(man + Vector2(-22, -34.3 - bob), man + Vector2(22, -41.7 - bob), Color(0.66, 0.46, 0.25), 9.0)
	if _state == "chop" or _state == "building":
		var text := "kácí…" if _state == "chop" else "staví…"
		var at := man + Vector2(-50, -64)
		draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 100, 24, 6, Color.BLACK)
		draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 100, 24)


## "at" je střed spodku obrázku (kde stojí na zemi).
func _sprite(file: String, at: Vector2, size: float, mirror: float = 1.0) -> void:
	draw_set_transform(at, 0.0, Vector2(mirror, 1.0))
	draw_texture_rect(Art.named(file), Rect2(-size / 2.0, -size * 0.8, size, size), false)
	draw_set_transform(Vector2.ZERO)
