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
	for group in [["tree", 14, 24, 3], ["rock", 6, 8, 2], ["berry", 6, 6, 2], ["deer", 5, 3, 2]]:
		for i in group[1]:
			var mid := Vector2i(rng.randi_range(2, SIZE.x - 3), rng.randi_range(2, SIZE.y - 3))
			for j in group[2]:
				var spread: int = group[3]
				var cell := mid + Vector2i(rng.randi_range(-spread, spread), rng.randi_range(-spread, spread))
				_add(cell, group[0])
	# Lesík hned u startu, ať má člověk kam jít.
	for offset in [Vector2i(-5, -1), Vector2i(-5, 0), Vector2i(-6, 0), Vector2i(-5, 1), Vector2i(-6, 1)]:
		things[SIZE / 2 + offset] = "tree"
	# Volné místo kolem začátku.
	for x in range(-3, 4):
		for y in range(-2, 3):
			things.erase(SIZE / 2 + Vector2i(x, y))


func _add(cell: Vector2i, kind: String) -> void:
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
	if things.has(cell) or buildings.has(cell):
		hint.emit("Tady není volno")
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


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE * TILE)), Color(0.3, 0.5, 0.25))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 700:
		var at := Vector2(rng.randf() * SIZE.x, rng.randf() * SIZE.y) * TILE
		draw_line(at, at + Vector2(-3, -7), Color(0.22, 0.4, 0.18), 2.0)
		draw_line(at, at + Vector2(3, -7), Color(0.22, 0.4, 0.18), 2.0)
	for cell in buildings:
		_sprite(buildings[cell], center(cell), 96.0)
	if _site_kind != "":
		draw_rect(Rect2(center(_site) - Vector2(30, 30), Vector2(60, 60)), Color(1, 1, 1, 0.35))
	for cell in things:
		_sprite(things[cell], center(cell), 80.0 if things[cell] == "tree" else 64.0)
	_sprite("worker", man, 64.0)
	if _state == "carry":
		draw_line(man + Vector2(-18, -28), man + Vector2(18, -34), Color(0.45, 0.29, 0.14), 9.0)
	if _state == "chop" or _state == "building":
		draw_string(ThemeDB.fallback_font, man + Vector2(-40, -40),
			"kácí…" if _state == "chop" else "staví…", HORIZONTAL_ALIGNMENT_CENTER, 80, 22)


func _sprite(file: String, at: Vector2, size: float) -> void:
	draw_texture_rect(Art.named(file), Rect2(at - Vector2(size / 2.0, size * 0.56), Vector2(size, size)), false)
