class_name BuildPreview
extends Node2D
## Ukazuje, kam jednotka dosáhne: při stavění i u postavených jednotek.

const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")
const OK_COLOR := Color(1, 1, 1)
const BAD_COLOR := Color(1, 0.25, 0.2)

## Náhled stavby. Prázdná dlaždice = nic se neukazuje.
var cell := Vector2i(-1, -1)
var data: Resource
var valid: bool = false
## Postavená jednotka, na kterou hráč ťuknul.
var inspected: Node2D
## Přesouvaná jednotka: duch se ukáže na novém místě s jejím skutečným dosahem.
var carried: Node2D
## Kam se dá právě stavět.
var spots: Array[Vector2i] = []


func show_spots(free: Array[Vector2i]) -> void:
	spots = free
	queue_redraw()


func show_build(at: Vector2i, what: Resource, is_valid: bool) -> void:
	cell = at
	data = what
	valid = is_valid
	inspected = null
	carried = null
	queue_redraw()


func show_move(at: Vector2i, unit: Node2D, is_valid: bool) -> void:
	cell = at
	data = unit.data
	valid = is_valid
	inspected = unit
	carried = unit
	queue_redraw()


func inspect(unit: Node2D) -> void:
	clear()
	inspected = unit


func clear() -> void:
	cell = Vector2i(-1, -1)
	data = null
	inspected = null
	carried = null
	queue_redraw()


func _draw() -> void:
	if Settings.show_ranges:
		for node in get_tree().get_nodes_in_group("units"):
			_range((node as Unit).position, (node as Unit).attack_range(), OK_COLOR, 0.07)
	for spot in spots:
		var square := Rect2(Vector2(spot) * GameMap.TILE, Vector2.ONE * GameMap.TILE).grow(-5.0)
		draw_rect(square, Color(1, 1, 0.85, 0.09))
		draw_rect(square, Color(1, 1, 0.85, 0.28), false, 2.0)
	if inspected != null:
		if inspected is Unit and carried == null:
			_range(inspected.position, (inspected as Unit).attack_range(), OK_COLOR, 0.2)
		# Vybraná jednotka i past mají zlatý rámeček, past o kousek větší, ať ji nezakryje.
		var frame := Rect2(inspected.position - Vector2.ONE * GameMap.TILE / 2.0, Vector2.ONE * GameMap.TILE)
		Fx.frame(self, frame.grow(3.0) if inspected is Trap else frame, Color(1.0, 0.82, 0.25), 5.0)
	if data == null:
		return
	var color := OK_COLOR if valid else BAD_COLOR
	var center := (Vector2(cell) + Vector2(0.5, 0.5)) * GameMap.TILE
	if data is UnitData:
		_range(center, (carried as Unit).attack_range() if carried is Unit else data.attack_range * Unit.boost_of(data), color, 0.2)
	var size: float = data.draw_size if data is UnitData else 64.0
	if carried != null:
		_ghost(center, size, color)
		return
	# Průhledný obrázek toho, co tu bude stát.
	draw_texture_rect(Art.of(data), Rect2(center - Vector2.ONE * size / 2.0, Vector2.ONE * size), false, Color(color, 0.7))
	Fx.frame(self, Rect2(Vector2(cell) * GameMap.TILE, Vector2.ONE * GameMap.TILE), color, 3.0)


## Duch přesouvané jednotky: namodralý, vznáší se a bliká, od jednotky k němu vede čárkovaná cesta.
func _ghost(center: Vector2, size: float, color: Color) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	var pulse := 0.5 + 0.5 * sin(time * 5.0)
	var tint := Color(0.55, 0.85, 1.0) if valid else BAD_COLOR
	draw_dashed_line(carried.position, center, Color(tint, 0.85), 3.0, 9.0, true, true)
	var at := center + Vector2(0, -3.0 - 3.0 * pulse)
	Fx.soft(self, center, 40.0, Color(tint, 0.35 + 0.2 * pulse))
	draw_texture_rect(Art.of(data), Rect2(at - Vector2.ONE * size / 2.0, Vector2.ONE * size), false, Color(tint, 0.3 + 0.22 * pulse))
	var half := GameMap.TILE / 2.0 - 3.0
	var corners := [center + Vector2(-half, -half), center + Vector2(half, -half), center + Vector2(half, half), center + Vector2(-half, half)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], Color(color, 0.95), 3.0, 10.0, true, true)


func _process(_delta: float) -> void:
	if carried != null:
		queue_redraw()


func _range(center: Vector2, tiles: float, color: Color, alpha: float) -> void:
	var radius := tiles * GameMap.TILE
	Fx.dot(self, center, radius, Color(color, alpha))
	Fx.circle(self, center, radius, Color(color, minf(alpha * 4.0, 0.9)))
