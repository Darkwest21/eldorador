extends Node2D
## Příchod aligátora na Brodu: po cestě napochoduje hroch, ze kterého nejde ubírat, z tůňky
## u vstupu vyrazí aligátor, smrtící otočkou ho roztrhá, zařve a jde dál sám.
## Kreslí to sám aligátor (paint), po scéně zůstane na cestě krev a lebka (tenhle uzel).

const Art := preload("res://scripts/art.gd")
const Animal := preload("res://scripts/animal.gd")
const Fx := preload("res://scripts/fx.gd")
const HIPPO: EnemyData = preload("res://data/enemies/hippo.tres")
## Časy scény v herních vteřinách.
const LURK := 1.1
const LUNGE := 2.4
const ROLL := 2.8
const ROAR := 4.6
const END := 5.8
## Zvuky: ve kterou chvíli co zazní.
const SOUNDS := [[0.2, "hippo"], [1.5, "hiss"], [2.4, "roar"], [2.9, "hippo"], [3.5, "hiss"], [4.0, "splat"], [4.7, "roar"]]
## Kolik zůstane stopa na cestě.
const STAY := 9.0
## O kolik před místem, kde začíná boss, se odehraje otočka.
const BITE := Vector2(26, 2)

var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= STAY:
		queue_free()
	elif _age > STAY - 2.0:
		modulate.a = (STAY - _age) / 2.0


func _draw() -> void:
	_blood(self, Vector2.ZERO, 46, 92.0)
	_skull(self, Vector2(-12, 20))


static func _smooth(from: float, to: float, value: float) -> float:
	return smoothstep(0.0, 1.0, clampf((value - from) / (to - from), 0.0, 1.0))


## Kresba aligátora nebo hrocha: střed, natočení, velikost, barva; squash = převalování na bok.
static func _sprite(on: CanvasItem, kind: EnemyData, file: String, at: Vector2, angle: float, size: float,
		tint: Color = Color.WHITE, squash: float = 1.0) -> void:
	var half := kind.radius * Animal.SIZE / 2.0
	on.draw_set_transform(at, angle, Vector2(size, size * squash))
	on.draw_texture_rect(Art.named(file), Rect2(-half, -half, half * 2.0, half * 2.0), false, tint)
	on.draw_set_transform(Vector2.ZERO)


static func _blood(on: CanvasItem, middle: Vector2, count: int, spread: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in count:
		var turn := rng.randf() * TAU
		var far := pow(rng.randf(), 0.7) * spread
		var at := middle + Vector2(cos(turn), sin(turn) * 0.55) * far
		var size := rng.randf_range(2.5, 8.0)
		var shape := PackedVector2Array()
		for k in 9:
			shape.append(at + Vector2(cos(k * TAU / 9.0) * size * rng.randf_range(0.6, 1.4), sin(k * TAU / 9.0) * size * rng.randf_range(0.5, 1.0)))
		on.draw_colored_polygon(shape, Color(0.52, 0.06, 0.05, 0.88))


static func _skull(on: CanvasItem, at: Vector2) -> void:
	var half := HIPPO.radius * Animal.SIZE / 2.0 * 0.75
	on.draw_set_transform(at, -0.32)
	on.draw_texture_rect(Art.named("hippo_skull"), Rect2(-half, -half, half * 2.0, half * 2.0), false)
	on.draw_set_transform(Vector2.ZERO)


## Kapky: vodní při výpadu, krvavé při trhání.
static func _drops(on: CanvasItem, middle: Vector2, k: float, count: int, reach: float, color: Color, mix: int) -> void:
	if k <= 0.0 or k >= 1.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + mix
	for i in count:
		var turn := rng.randf() * TAU
		var far := rng.randf_range(0.3, 1.0)
		var size := rng.randf_range(2.0, 5.0)
		var at := middle + Vector2(cos(turn), sin(turn) * 0.7) * far * reach * k + Vector2(0, -sin(PI * k) * 30.0 * far)
		Fx.dot(on, at, size, Color(color, color.a * (1.0 - k)))


## t = kolik vteřin scény uběhlo, pool = střed tůňky vůči místu, odkud boss vyrazí.
static func paint(on: CanvasItem, boss: EnemyData, t: float, pool: Vector2, enter: float) -> void:
	var file := Art.file_of(boss)
	var walk := Vector2(lerpf(enter, 0.0, _smooth(0.0, LUNGE, t)), 0)
	var to_path := (-pool).normalized()
	var turn := to_path.angle()
	# Kruhy na hladině.
	if t < ROLL + 0.6:
		for i in 2:
			var k := fposmod(t * 0.6 + i * 0.5, 1.0)
			on.draw_set_transform(pool, 0.0, Vector2(0.72, 1.0))
			Fx.ring(on, Vector2.ZERO, 22.0 + k * 58.0, Color(0.9, 0.97, 1.0, 0.55 * (1.0 - k)))
			on.draw_set_transform(Vector2.ZERO)
	if t >= LURK and t < LUNGE:
		# Stín pod hladinou a pak rudé oči.
		var k := _smooth(LURK, LURK + 1.0, t)
		_sprite(on, boss, file + "_kous0", pool + Vector2(-4, 8), turn, 0.56 + 0.08 * k, Color(0.04, 0.12, 0.18, 0.6 * k))
		if t > LURK + 0.55:
			var head := pool + to_path * 52.0
			for side in [-1.0, 1.0]:
				var eye: Vector2 = head + to_path.orthogonal() * side * 10.0
				Fx.soft(on, eye, 13.0, Color(1.0, 0.1, 0.05, 0.7))
				Fx.dot(on, eye, 5.0, Color(1.0, 0.2, 0.08))
				Fx.dot(on, eye, 1.8, Color(0.1, 0.0, 0.0))
	if t < ROLL:
		# Hroch: chráněný, nikdo na něj nedosáhne (šedý pruh se štítem).
		Animal.draw(on, HIPPO, walk, 0.0, walk.x - enter, 0.0)
		if t < LUNGE:
			var bar := walk + Vector2(-26, -58)
			Fx.box(on, Rect2(bar, Vector2(56, 5)), Color(0.1, 0.11, 0.1))
			Fx.box(on, Rect2(bar + Vector2(1, 1), Vector2(54, 3)), Color(0.75, 0.79, 0.83))
			var shield := bar + Vector2(-13, 3)
			on.draw_colored_polygon(PackedVector2Array([shield + Vector2(-8, -9), shield + Vector2(8, -9),
				shield + Vector2(7, 2), shield + Vector2(0, 10), shield + Vector2(-7, 2)]), Color(0.1, 0.11, 0.1))
			on.draw_colored_polygon(PackedVector2Array([shield + Vector2(-6, -7), shield + Vector2(6, -7),
				shield + Vector2(5, 1), shield + Vector2(0, 7), shield + Vector2(-5, 1)]), Color(0.87, 0.9, 0.93))
	if t >= LUNGE and t < ROLL:
		# Výpad z vody.
		var k := _smooth(LUNGE, ROLL, t)
		_sprite(on, boss, file + "_kous2", pool.lerp(BITE - to_path * 58.0, k), turn, lerpf(0.66, 1.0, k))
		_drops(on, pool + to_path * 30.0, (t - LUNGE) / 0.9, 46, 120.0, Color(0.88, 0.96, 1.0, 0.95), 1)
	elif t >= ROLL and t < ROAR:
		# Smrtící otočka: točí se dokola i s kořistí v tlamě.
		var q := t - ROLL
		var angle := turn + q * 7.4 * (1.0 - q / 4.4)
		var way := Vector2.from_angle(angle)
		_blood(on, BITE, 4 + int(q * 24.0), 42.0 + q * 28.0)
		_drops(on, pool + to_path * 30.0, (t - LUNGE) / 0.9, 46, 120.0, Color(0.88, 0.96, 1.0, 0.95), 1)
		var jitter := Vector2(sin(t * 61.0), cos(t * 47.0)) * 4.0 * (1.0 - q / 1.8)
		_sprite(on, boss, file + ("_kous2" if int(q * 9.0) % 2 else "_kous1"), BITE - way * 46.0 + jitter, angle, 1.0)
		var roll := cos(q * 13.0)
		_sprite(on, HIPPO, "hippo_%d" % (int(q * 14.0) % 10), BITE + way * 52.0 + jitter, angle + 2.3, 1.0 - 0.3 * _smooth(0.3, 1.8, q),
			Color.WHITE.lerp(Color(1.0, 0.45, 0.4), _smooth(0.0, 1.0, q)), signf(roll) * maxf(absf(roll), 0.4))
		var beat := fposmod(q * 2.2, 1.0)
		_drops(on, BITE, beat, 26, 130.0, Color(0.68, 0.07, 0.06, 1.0), int(q * 2.2) + 3)
	elif t >= ROAR:
		# Z kořisti zbyla lebka, aligátor zařve a postaví se na cestu.
		_blood(on, BITE, 46, 92.0)
		_skull(on, BITE + Vector2(-12, 20))
		var q := t - ROAR
		var k := _smooth(0.0, 0.6, q)
		var roar := sin(PI * minf(q / (END - ROAR), 1.0))
		var from := turn + (ROAR - ROLL) * 7.4 * (1.0 - (ROAR - ROLL) / 4.4)
		var angle := lerp_angle(from, 0.0, k)
		var at := (BITE - Vector2.from_angle(from) * 46.0).lerp(Vector2.ZERO, k)
		for i in 3:
			var ring := clampf(q * 1.5 - i * 0.22, 0.0, 1.0)
			if ring > 0.0 and ring < 1.0:
				Fx.ring(on, at + Vector2(80, 0), 34.0 + ring * 150.0, Color(1.0, 0.95, 0.85, 1.0 - ring))
		var shake := Vector2(sin(t * 57.0), cos(t * 43.0)) * 3.0 * roar
		var jaws := "_kous2" if roar > 0.6 else "_kous1" if roar > 0.25 else "_kous0"
		_sprite(on, boss, file + jaws, at + shake, angle, 1.0 + 0.08 * roar)
