extends Node2D
## Poražené zvíře: svalí se na bok, chvíli leží a zmizí.

const Art := preload("res://scripts/art.gd")
const TIME := 1.8

var data: Resource
var angle: float = 0.0

var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var fall := ease(clampf(_age / 0.3, 0.0, 1.0), 0.5)
	var fade := clampf((TIME - _age) / 0.6, 0.0, 1.0)
	var radius: float = data.radius
	var size := radius * 3.5
	draw_circle(Vector2(3, 5), radius * 0.8, Color(0, 0, 0, 0.22 * fade))
	# Překulení: natočí se a zúží, jak padá na bok.
	draw_set_transform(Vector2.ZERO, angle + fall * 0.9, Vector2(1.0, 1.0 - 0.4 * fall))
	draw_texture_rect(Art.of(data), Rect2(-size / 2.0, -size / 2.0, size, size), false,
		Color(1.0 - 0.35 * fall, 1.0 - 0.4 * fall, 1.0 - 0.4 * fall, fade))
	draw_set_transform(Vector2.ZERO)
	if _age < 0.45:
		var t := _age / 0.45
		for i in 6:
			draw_circle(Vector2.from_angle(i * TAU / 6.0) * (radius * (0.6 + t)), 3.0 + t * 4.0,
				Color(0.62, 0.52, 0.36, 0.6 * (1.0 - t)))
