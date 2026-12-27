extends Node2D
## Želví krunýř: popraská, rozletí se na kusy (opravdové kusy obrázku) a zbytky chvíli leží.

const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")
const Castice := preload("res://scripts/castice.gd")
const Zvuk := preload("res://scripts/zvuk.gd")
const CRACK := 0.55
const LIFE := 3.2
const PIECES := 9

var file := "turtle_a"
var radius := 30.0
var angle := 0.0
var _age := 0.0
var _pieces: Array[Dictionary] = []
var _burst := false


func _ready() -> void:
	z_index = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 31.0 + position.y)
	for i in PIECES:
		var a := TAU * i / PIECES + rng.randf_range(-0.15, 0.15)
		_pieces.append({"from": a, "to": TAU * (i + 1) / PIECES + 0.05, "fly": Vector2.from_angle(a + PI / PIECES) * rng.randf_range(1.5, 2.7),
			"spin": rng.randf_range(-5.0, 5.0), "lift": rng.randf_range(20.0, 46.0), "mid": rng.randf_range(0.5, 0.68)})


func _process(delta: float) -> void:
	_age += delta
	if _age >= CRACK and not _burst:
		_burst = true
		Castice.in_battle("dust", position, 3.0)
		Castice.in_battle("hit", position, 2.2)
		Zvuk.play("thud")
		Zvuk.play("bones")
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


## Kus obrázku krunýře jako výseč, posunutý a otočený.
func _piece(part: Dictionary, at: Vector2, turn: float, tint: Color) -> void:
	# [x, y, šířka, výška v listu, posun x, y v rámečku, šířka, výška rámečku, číslo listu]
	var spot: Array = Art.Listy.MAP[file + "_0"]
	var sheet: Texture2D = Art._sheet(spot)
	var whole := Vector2(sheet.get_size())
	var corner := Vector2(spot[0], spot[1])
	var size := Vector2(spot[2], spot[3])
	var offset := Vector2(spot[4], spot[5])
	var frame := Vector2(spot[6], spot[7])
	var half := radius * 3.7 / 2.0
	# Obrys výseče jde jen do krunýře, ne do nohou a hlavy.
	var rim := radius * 1.25
	var middle: float = (part["from"] + part["to"]) / 2.0
	var heart := Vector2.from_angle(middle) * rim * float(part["mid"])
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 3:
		points.append(Vector2.from_angle(lerpf(part["from"], part["to"], i / 2.0)) * rim * (1.0 if i != 1 else 1.12))
	var uvs := PackedVector2Array()
	var placed := PackedVector2Array()
	for point in points:
		# Oříznutá kresba: bod mimo ni se přitáhne na okraj, ať nebere sousední obrázek.
		var inside := ((point / (half * 2.0) + Vector2(0.5, 0.5)) * frame - offset).clamp(Vector2.ZERO, size)
		uvs.append((corner + inside) / whole)
		placed.append(at + (heart + (point - heart).rotated(turn)).rotated(angle))
	draw_polygon(placed, PackedColorArray([tint, tint, tint, tint]), uvs, sheet)


func _draw() -> void:
	if _age < CRACK:
		var k := _age / CRACK
		var shake := Vector2(sin(_age * 90.0), cos(_age * 70.0)) * 4.0 * k
		var half := radius * 3.7 / 2.0
		draw_set_transform(shake, angle, Vector2.ONE * (1.0 + 0.08 * k))
		draw_texture_rect(Art.named(file + "_0"), Rect2(-half, -half, half * 2.0, half * 2.0), false, Color.WHITE.lerp(Color(1.7, 1.45, 1.15), k * k))
		draw_set_transform(Vector2.ZERO)
		# Praskliny se rozbíhají od středu a svítí.
		for i in 6:
			var from := shake
			var a := TAU * i / 6.0 + 0.4 + angle
			for step in 3:
				if k * 3.3 < step:
					break
				var to := from + Vector2.from_angle(a + (0.5 if step % 2 == 0 else -0.6)) * radius * 0.42 * minf(k * 3.3 - step, 1.0)
				draw_line(from, to, Color(0.08, 0.05, 0.02), 5.0, true)
				draw_line(from, to, Color(1.0, 0.85, 0.45, k), 1.6, true)
				from = to
		return
	var t := _age - CRACK
	var flash := clampf(1.0 - t / 0.25, 0.0, 1.0)
	if flash > 0.0:
		Fx.soft(self, Vector2.ZERO, radius * (1.5 + t * 6.0), Color(1.0, 0.92, 0.65, 0.85 * flash))
		Fx.ring(self, Vector2.ZERO, radius * (1.2 + t * 9.0), Color(1.0, 0.95, 0.8, flash))
	var fly := clampf(t / 0.6, 0.0, 1.0)
	var fade := clampf((LIFE - _age) / 0.8, 0.0, 1.0)
	for part in _pieces:
		var ground: Vector2 = part["fly"] * radius * (1.0 - (1.0 - fly) * (1.0 - fly))
		var up := Vector2(0, -sin(PI * fly) * float(part["lift"]))
		Fx.soft(self, ground.rotated(angle) + Vector2(3, 5), radius * 0.45, Color(0, 0, 0, 0.3 * fade))
		_piece(part, ground + up.rotated(-angle), float(part["spin"]) * fly, Color(0.92, 0.9, 0.85, fade))
