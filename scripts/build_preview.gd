class_name BuildPreview
extends Node2D
## Ukazuje, kam jednotka dosáhne: při stavění i u postavených jednotek.

const OK_COLOR := Color(1, 1, 1)
const BAD_COLOR := Color(1, 0.25, 0.2)

## Náhled stavby. Prázdná dlaždice = nic se neukazuje.
var cell := Vector2i(-1, -1)
var data: Resource
var valid: bool = false
## Postavená jednotka, na kterou hráč ťuknul.
var inspected: Unit


func show_build(at: Vector2i, what: Resource, is_valid: bool) -> void:
	cell = at
	data = what
	valid = is_valid
	inspected = null
	queue_redraw()


func inspect(unit: Unit) -> void:
	clear()
	inspected = unit


func clear() -> void:
	cell = Vector2i(-1, -1)
	data = null
	inspected = null
	queue_redraw()


func _draw() -> void:
	if Settings.show_ranges:
		for node in get_tree().get_nodes_in_group("units"):
			_range((node as Unit).position, (node as Unit).data.attack_range, OK_COLOR, 0.07)
	if inspected != null:
		_range(inspected.position, inspected.data.attack_range, OK_COLOR, 0.2)
	if data == null:
		return
	var color := OK_COLOR if valid else BAD_COLOR
	var center := (Vector2(cell) + Vector2(0.5, 0.5)) * GameMap.TILE
	if data is UnitData:
		_range(center, data.attack_range, color, 0.2)
	draw_rect(Rect2(center - Vector2(20, 20), Vector2(40, 40)), Color(data.color, 0.75))
	draw_rect(Rect2(Vector2(cell) * GameMap.TILE, Vector2.ONE * GameMap.TILE), color, false, 3.0)


func _range(center: Vector2, tiles: float, color: Color, alpha: float) -> void:
	draw_circle(center, tiles * GameMap.TILE, Color(color, alpha))
	draw_arc(center, tiles * GameMap.TILE, 0.0, TAU, 64, Color(color, minf(alpha * 4.0, 0.9)), 3.0, true)
