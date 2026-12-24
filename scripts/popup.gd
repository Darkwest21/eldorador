extends Node2D
## "+N jídla" nad poraženým nepřítelem, "-N" nad táborem.

const Art := preload("res://scripts/art.gd")
const TIME := 1.2

var amount: int = 0
var _age: float = 0.0


func _ready() -> void:
	z_index = 50


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	paint(self, Vector2(0, -30), amount, "food" if amount > 0 else "", _age, TIME)


## Číslo vyskočí, zvolna stoupá a zmizí. Stejné na bojišti i v osadě.
static func paint(on: CanvasItem, at: Vector2, number: int, kind: String, age: float, time: float) -> void:
	var size := 1.0 + 0.35 * maxf(0.0, 1.0 - age / 0.18)
	var fade := clampf((time - age) * 2.5, 0.0, 1.0)
	var color := Color(0.55, 1.0, 0.4, fade) if number > 0 else Color(1.0, 0.42, 0.34, fade)
	on.draw_set_transform(at + Vector2(0, -age * 26.0), 0.0, Vector2(size, size))
	var text := "%+d" % number
	on.draw_string_outline(ThemeDB.fallback_font, Vector2(-34, 0), text, HORIZONTAL_ALIGNMENT_RIGHT, 40, 22, 6, Color(0, 0, 0, fade))
	on.draw_string(ThemeDB.fallback_font, Vector2(-34, 0), text, HORIZONTAL_ALIGNMENT_RIGHT, 40, 22, color)
	if kind != "":
		on.draw_texture_rect(Art.named("ico_" + kind), Rect2(10, -20, 26, 26), false, Color(1, 1, 1, fade))
	on.draw_set_transform(Vector2.ZERO)
