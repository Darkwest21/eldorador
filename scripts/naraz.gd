extends Node2D
## Náraz nosorožce do strany cesty: záblesk, rázové vlny, praskliny, kamení a prach.

const Fx := preload("res://scripts/fx.gd")
const TIME := 1.6

## Kterým směrem narazil.
var way := Vector2.RIGHT
var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := clampf((TIME - _age) / 0.5, 0.0, 1.0)
	var grow := clampf(_age / 0.18, 0.0, 1.0)
	# Praskliny do všech stran, nejdelší ve směru nárazu.
	for i in 11:
		var angle := way.angle() + (i - 5) * 0.34
		var length := (130.0 if i % 2 == 0 else 80.0) * grow * (1.0 - absf(i - 5) * 0.06)
		var points := PackedVector2Array([Vector2.ZERO])
		var at := Vector2.ZERO
		for j in 5:
			angle += sin(i * 5.3 + j * 2.7) * 0.45
			at += Vector2.from_angle(angle) * length / 5.0
			points.append(at)
		draw_polyline(points, Color(0.2, 0.09, 0.03, fade), 5.0 - absf(i - 5) * 0.4, true)
	for start: float in [0.0, 0.13]:
		var k := (_age - start) / 0.6
		if k > 0.0 and k < 1.0:
			draw_arc(Vector2.ZERO, 26.0 + k * 210.0, 0.0, TAU, 56, Color(1.0, 0.94, 0.8, 1.0 - k), 16.0 - 12.0 * k, true)
	# Prach se valí ven.
	if _age < 1.1:
		var k := _age / 1.1
		for i in 12:
			var angle := i * TAU / 12.0 + i * 0.7
			var far := 16.0 + k * (50.0 + (i * 37) % 80)
			Fx.soft(self, Vector2.from_angle(angle) * far, 14.0 + (i * 7) % 13 + k * 26.0, Color(0.85, 0.72, 0.52, 0.85 * (1.0 - k)))
	# Kameny vyletí obloukem a dopadnou.
	for i in 18:
		var angle := way.angle() + (i / 17.0 - 0.5) * 4.6
		var speed := 80.0 + (i * 53) % 150
		var flight := minf(_age, 0.7)
		var at := Vector2.from_angle(angle) * speed * flight - Vector2(0, sin(flight / 0.7 * PI) * (24.0 + speed * 0.2))
		var size := 4.0 + (i * 5) % 7
		var spin := i * 1.3 + flight * 11.0
		var rock := PackedVector2Array()
		for j in 5:
			rock.append(at + Vector2.from_angle(spin + j * TAU / 5.0) * size * (1.0 if j % 2 else 0.7))
		draw_colored_polygon(rock, Color(0.58, 0.53, 0.46, fade))
		rock.append(rock[0])
		draw_polyline(rock, Color(0.18, 0.12, 0.07, fade), 2.0)
	if _age < 0.2:
		Fx.soft(self, Vector2.ZERO, 70.0 + _age * 420.0, Color(1.0, 0.96, 0.84, 1.0 - _age / 0.2))
