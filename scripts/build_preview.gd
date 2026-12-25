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
			_range((node as Unit).position, (node as Unit).attack_range(), OK_COLOR, 0.07)
	if inspected != null:
		_range(inspected.position, inspected.attack_range(), OK_COLOR, 0.2)
	if data == null:
		return
	var color := OK_COLOR if valid else BAD_COLOR
	var center := (Vector2(cell) + Vector2(0.5, 0.5)) * GameMap.TILE
	if data is UnitData:
		_range(center, data.attack_range * Unit.boost_of(data), color, 0.2)
	# Průhledný obrázek toho, co tu bude stát.
	var size: float = data.draw_size if data is UnitData else 64.0
	draw_texture_rect(Art.of(data), Rect2(center - Vector2.ONE * size / 2.0, Vector2.ONE * size), false, Color(color, 0.7))
	Fx.frame(self, Rect2(Vector2(cell) * GameMap.TILE, Vector2.ONE * GameMap.TILE), color, 3.0)


func _range(center: Vector2, tiles: float, color: Color, alpha: float) -> void:
	var radius := tiles * GameMap.TILE
	Fx.dot(self, center, radius, Color(color, alpha))
	Fx.circle(self, center, radius, Color(color, minf(alpha * 4.0, 0.9)))
