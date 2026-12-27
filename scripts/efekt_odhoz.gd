extends Node2D
## Odhození oštěpem: je vidět, kdo to udělal (kruh a zlatá stopa od vrhače) a kam zvíře letí.

const Fx := preload("res://scripts/fx.gd")
const LIFE := 0.9
const GOLD := Color(1.0, 0.68, 0.12)

## Odkud letěl oštěp, kam dopadl a kterým směrem zvíře letí (zpátky).
var from := Vector2.ZERO
var hit := Vector2.ZERO
var back := Vector2.LEFT
var _age := 0.0


func _ready() -> void:
	z_index = 3


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := clampf(1.0 - _age / LIFE, 0.0, 1.0)
	# Stopa od vrhače k cíli, u cíle silnější.
	var side := (hit - from).orthogonal().normalized()
	draw_polygon(PackedVector2Array([from, hit + side * 7.0, hit - side * 7.0]),
		PackedColorArray([Color(GOLD, 0.0), Color(GOLD, fade), Color(GOLD, fade)]))
	draw_line(from, hit, Color(1.0, 0.97, 0.8, 0.8 * fade), 2.0, true)
	# Kruhy kolem toho, kdo házel.
	for i in 2:
		var k := fposmod(_age * 2.0 + i * 0.5, 1.0)
		Fx.ring(self, from, 20.0 + k * 30.0, Color(GOLD, (1.0 - k) * fade))
	Fx.soft(self, from, 34.0, Color(GOLD, 0.45 * fade))
	# Náraz a šipky ve směru odhození.
	var burst := clampf(_age / 0.3, 0.0, 1.0)
	Fx.ring(self, hit, 14.0 + burst * 52.0, Color(1.0, 0.95, 0.75, 1.0 - burst))
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8.0 + 0.3)
		draw_line(hit + way * (10.0 + burst * 24.0), hit + way * (22.0 + burst * 36.0), Color(1.0, 0.85, 0.35, 1.0 - burst), 4.0, true)
	var wing := back.orthogonal() * 13.0
	for i in 3:
		var k := clampf(_age * 3.5 - i * 0.35, 0.0, 1.0)
		if k <= 0.0:
			continue
		var tip := hit + back * (34.0 + i * 24.0 + k * 10.0)
		var shape := PackedVector2Array([tip - back * 14.0 + wing, tip, tip - back * 14.0 - wing])
		draw_polyline(shape, Color(0.2, 0.1, 0.0, fade), 9.0, true)
		draw_polyline(shape, Color(GOLD, fade), 5.0, true)
