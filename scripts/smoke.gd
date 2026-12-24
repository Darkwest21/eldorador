extends Node2D
## Výstřel ze střelného prachu: záblesk a oblak kouře, který se rozplyne.

const TIME := 1.1

var direction := Vector2.RIGHT
var strength: float = 1.0
var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := clampf(_age / TIME, 0.0, 1.0)
	var fade := 1.0 - t
	var out := sqrt(t)
	if _age < 0.09:
		draw_circle(Vector2.ZERO, 16.0 * strength, Color(1.0, 0.75, 0.25, 0.85))
		draw_circle(Vector2.ZERO, 8.0 * strength, Color(1.0, 0.97, 0.85))
	for i in 9:
		var spread := direction.rotated((i - 4) * 0.19)
		var at := spread * (10.0 + (20.0 + (i % 3) * 16.0) * out) * strength + Vector2(0, -14.0 * t)
		var size := (5.0 + 11.0 * out) * strength * (0.8 + 0.1 * (i % 3))
		var tone := 0.86 - 0.08 * (i % 3)
		draw_circle(at, size, Color(tone, tone, tone * 0.96, 0.55 * fade))
