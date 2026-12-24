extends Node2D
## Dopad balvanu: rozlétne se prach a úlomky.

const TIME := 0.5

var radius: float = 64.0
## Výbuch (kanón, rakety): plameny a tmavý kouř místo jen prachu.
var fire: bool = false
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
	if fire:
		draw_circle(Vector2.ZERO, radius * (0.4 + 0.5 * out), Color(1.0, 0.45, 0.1, 0.75 * fade * fade))
		draw_circle(Vector2.ZERO, radius * 0.45 * (1.0 - out * 0.5), Color(1.0, 0.85, 0.35, fade))
		draw_arc(Vector2.ZERO, radius * out, 0.0, TAU, 32, Color(1.0, 0.7, 0.3, 0.8 * fade), 4.0 * fade + 1.0, true)
		for i in 7:
			var away := Vector2.from_angle(i * TAU / 7.0 + radius)
			draw_circle(away * radius * out * 0.8 + Vector2(0, -16.0 * t), radius * 0.2 * (0.6 + out), Color(0.2, 0.18, 0.16, 0.5 * fade))
			draw_circle(away.rotated(0.4) * radius * out * 1.1, 3.0 * fade + 1.0, Color(1.0, 0.7, 0.2, fade))
		return
	draw_circle(Vector2.ZERO, radius * (0.35 + 0.65 * out), Color(0.55, 0.42, 0.25, 0.35 * fade))
	draw_arc(Vector2.ZERO, radius * out, 0.0, TAU, 40, Color(0.95, 0.88, 0.7, 0.8 * fade), 5.0 * fade + 1.0, true)
	for i in 9:
		var dir := Vector2.from_angle(i * TAU / 9.0 + 0.3)
		draw_circle(dir * radius * out * 0.75, radius * 0.16 * (0.5 + out), Color(0.66, 0.54, 0.36, 0.55 * fade))
		draw_circle(dir.rotated(0.35) * radius * out * (0.8 + 0.05 * i), 4.0 * fade + 1.0, Color(0.35, 0.35, 0.33, fade))
