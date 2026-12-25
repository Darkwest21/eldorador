extends Node2D
## Všechny drobné efekty najednou: prach, třísky, listí, kouř, výbuchy.
## Jeden uzel pro celou scénu místo stovky malých, proto to neubírá výkon.

const Art := preload("res://scripts/art.gd")
const MAX := 260
const DUST := Color(0.66, 0.56, 0.4, 0.5)

## Efekty na bojišti (mimo boj null).
static var battle: Node2D

enum {X, Y, VX, VY, FALL, AGE, LIFE, FROM, TO, TURN, SPIN, PART, TINT}

var _bits: Array[Array] = []


## Bezpečné volání odkudkoli z bojiště.
static func in_battle(kind: String, at: Vector2, size: float = 1.0, dir: Vector2 = Vector2.ZERO) -> void:
	if is_instance_valid(battle):
		battle.burst(kind, at, size, dir)


func _process(delta: float) -> void:
	if _bits.is_empty():
		return
	var alive: Array[Array] = []
	for bit in _bits:
		bit[AGE] += delta
		if bit[AGE] >= bit[LIFE]:
			continue
		if bit[AGE] > 0.0:
			bit[VY] += bit[FALL] * delta
			bit[X] += bit[VX] * delta
			bit[Y] += bit[VY] * delta
			bit[TURN] += bit[SPIN] * delta
		alive.append(bit)
	_bits = alive
	queue_redraw()


func _draw() -> void:
	for bit in _bits:
		if bit[AGE] <= 0.0:
			continue
		var t: float = bit[AGE] / bit[LIFE]
		var part: Rect2 = bit[PART]
		var width: float = lerpf(bit[FROM], bit[TO], 1.0 - (1.0 - t) * (1.0 - t))
		var size := Vector2(width, width * part.size.y / part.size.x)
		var color: Color = bit[TINT]
		color.a *= 1.0 - t * t
		if bit[TURN] == 0.0:
			draw_texture_rect_region(Art.SHEET, Rect2(Vector2(bit[X], bit[Y]) - size / 2.0, size), part, color)
		else:
			draw_set_transform(Vector2(bit[X], bit[Y]), bit[TURN])
			draw_texture_rect_region(Art.SHEET, Rect2(-size / 2.0, size), part, color)
			draw_set_transform(Vector2.ZERO)


## from a to = šířka na začátku a na konci; late = za jak dlouho se objeví.
func _bit(file: String, at: Vector2, speed: Vector2, life: float, from: float, to: float, tint: Color,
		fall: float = 0.0, spin: float = 0.0, late: float = 0.0) -> void:
	if _bits.size() < MAX:
		_bits.append([at.x, at.y, speed.x, speed.y, fall, -late, life, from, to, 0.0001 if spin != 0.0 else 0.0, spin, Art.region("fx_" + file), tint])


func burst(kind: String, at: Vector2, size: float = 1.0, dir: Vector2 = Vector2.ZERO) -> void:
	match kind:
		"dust":
			for i in 7:
				var way := Vector2.from_angle(i * TAU / 7.0 + randf()) * Vector2(1.0, 0.7)
				_bit("soft", at + way * 6.0 * size, way * randf_range(16, 34) * size, randf_range(0.4, 0.7), 9.0 * size, 24.0 * size, DUST)
		"land":
			# Dostavěná budova dosedne.
			for i in 16:
				var way := Vector2.from_angle(i * TAU / 16.0) * Vector2(1.0, 0.35)
				_bit("soft", at + way * 70.0 * size, way * randf_range(24, 60) * size, randf_range(0.6, 1.0), 20.0 * size, 54.0 * size, DUST)
		"blood":
			for i in int(9 * size):
				_bit("dot", at + Vector2(randf_range(-6, 6), randf_range(-6, 6)), Vector2(randf_range(-95, 95), randf_range(-150, -20)), randf_range(0.45, 0.85),
					randf_range(5, 8) * size, 3.0, Color(0.72, 0.04, 0.03), 440.0)
		"hit":
			for i in 3:
				_bit("stone", at, Vector2(randf_range(-60, 60), randf_range(-90, -30)), 0.45, 5.0 * size, 4.0 * size, Color.WHITE, 320.0, randf_range(-12, 12))
			_bit("soft", at, Vector2.ZERO, 0.35, 8.0 * size, 26.0 * size, DUST)
		"spark":
			# Jiskry od krumpáče.
			for k in 9:
				_bit("dot", at, Vector2(randf_range(-110, 110), randf_range(-150, -30)), randf_range(0.2, 0.45), 3.6 * size, 1.0, Color(1.0, randf_range(0.7, 0.95), 0.3), 420.0)
		"chips":
			for i in 5:
				_bit("chip", at, Vector2(-dir.x * randf_range(20, 90) + randf_range(-20, 20), randf_range(-130, -50)), randf_range(0.45, 0.7),
					randf_range(6, 9) * size, 5.0 * size, Color.WHITE, 380.0, randf_range(-14, 14))
		"leaves":
			for i in int(6 * size):
				_bit("leaf%d" % (i % 2), at + Vector2(randf_range(-34, 34), randf_range(-16, 16)) * size, Vector2(randf_range(-26, 26), randf_range(4, 26)),
					randf_range(1.0, 1.9), randf_range(8, 12), 8.0, Color.WHITE, 26.0, randf_range(-5, 5), randf() * 0.25)
		"sawdust":
			for i in 3:
				_bit("dot", at + Vector2(randf_range(-4, 4), 0), Vector2(randf_range(-14, 14) - dir.x * 16.0, randf_range(-10, 10)), randf_range(0.4, 0.7),
					4.5, 2.5, Color(0.91, 0.76, 0.47), 150.0)
		"grain":
			for i in 7:
				_bit("dot", at, Vector2(dir.x * randf_range(50, 120), randf_range(-60, -10)), 0.55, 4.2, 3.6, Color(0.95, 0.8, 0.34), 330.0)
		"straw":
			for i in 5:
				_bit("chip", at + Vector2(randf_range(-6, 6), 0), Vector2(dir.x * randf_range(-10, 50), randf_range(-80, -30)), 0.6, 8.0, 6.0, Color(1.0, 0.9, 0.5), 230.0, randf_range(-9, 9))
		"smoke":
			_bit("puff", at, Vector2(randf_range(4, 10), randf_range(-24, -17)) * size, 2.6, 7.0 * size, 26.0 * size, Color(0.96, 0.96, 0.94, 0.55))
		"splash":
			for i in 5:
				_bit("drop", at + Vector2(randf_range(-10, 10), randf_range(-6, 6)) * size, Vector2(randf_range(-50, 50), randf_range(-90, -40)) * size, 0.45, 6.0 * size, 4.0 * size, Color.WHITE, 330.0)
		"boulder":
			_bit("ring", at, Vector2.ZERO, 0.4, size * 0.6, size * 2.0, Color(0.95, 0.88, 0.7, 0.7))
			for i in 9:
				var way := Vector2.from_angle(i * TAU / 9.0 + randf() * 0.4)
				_bit("soft", at + way * size * 0.3, way * size * randf_range(0.9, 1.5), randf_range(0.45, 0.8), size * 0.5, size * 1.0, DUST)
				if i % 2 == 0:
					_bit("stone", at, way * size * randf_range(1.6, 3.0) + Vector2(0, -60), 0.5, 9.0, 6.0, Color.WHITE, 260.0, randf_range(-14, 14))
		"blast":
			_bit("soft", at, Vector2.ZERO, 0.45, size * 1.2, size * 2.6, Color(1.0, 0.5, 0.12, 0.95))
			_bit("soft", at, Vector2.ZERO, 0.28, size * 0.9, size * 1.5, Color(1.0, 0.93, 0.6))
			_bit("ring", at, Vector2.ZERO, 0.4, size * 0.5, size * 2.1, Color(1.0, 0.75, 0.35, 0.8))
			for i in 7:
				var way := Vector2.from_angle(i * TAU / 7.0 + randf() * 0.5)
				_bit("puff", at + way * size * 0.3, way * size * 0.8 + Vector2(0, -18), randf_range(0.7, 1.1), size * 0.4, size * 0.8, Color(0.3, 0.27, 0.24, 0.6), 0.0, 0.0, 0.06)
				_bit("dot", at, way.rotated(0.4) * size * randf_range(2.0, 3.4), 0.4, 5.0, 2.0, Color(1.0, 0.76, 0.25))
		"gun":
			# Záblesk a kouř od hlavně, dir = kam míří.
			_bit("soft", at, Vector2.ZERO, 0.12, 46.0 * size, 30.0 * size, Color(1.0, 0.8, 0.3))
			for i in 9:
				var way := dir.rotated((i - 4) * 0.17)
				_bit("puff", at + way * 8.0 * size, way * randf_range(24, 70) * size + Vector2(0, -8), randf_range(0.8, 1.3), 11.0 * size, 32.0 * size, Color(0.93, 0.92, 0.89, 0.7))
		"gold":
			_bit("ring", at, Vector2.ZERO, 0.6, 30.0, 150.0, Color(1.0, 0.86, 0.4, 0.9))
			_bit("soft", at, Vector2.ZERO, 0.6, 70.0, 130.0, Color(1.0, 0.82, 0.3, 0.6))
			for i in 9:
				var way := Vector2.from_angle(i * TAU / 9.0)
				_bit("dot", at + way * 18.0, way * 46.0 + Vector2(0, -26), randf_range(0.6, 0.9), 6.0, 2.0, Color(1.0, 0.9, 0.5))


## Věc, která chvíli leží na zemi (šíp vedle cíle).
func leave(file: String, at: Vector2, width: float, turn: float) -> void:
	_bit(file, at, Vector2.ZERO, 2.6, width, width, Color(0.9, 0.88, 0.84), 0.0, 0.0001)
	if not _bits.is_empty():
		_bits[-1][TURN] = turn
