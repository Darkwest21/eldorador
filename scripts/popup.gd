extends Node2D
## "+N jídla" nad poraženým nepřítelem.

const Art := preload("res://scripts/art.gd")

var amount: int = 0

var _age: float = 0.0


func _ready() -> void:
	z_index = 50


func _process(delta: float) -> void:
	_age += delta
	if _age >= 1.2:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var at := Vector2(-34, -30.0 - _age * 26.0)
	var fade := clampf((1.2 - _age) * 2.5, 0.0, 1.0)
	var text := "+%d" % amount
	draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_RIGHT, 40, 22, 6, Color(0, 0, 0, fade))
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_RIGHT, 40, 22, Color(0.55, 1.0, 0.4, fade))
	draw_texture_rect(Art.named("ico_food"), Rect2(at + Vector2(44, -20), Vector2(26, 26)), false, Color(1, 1, 1, fade))
