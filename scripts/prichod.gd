extends Node2D
## Příchod aligátora na Brodu: napochoduje starý hroch a tváří se jako boss i s pruhem životů,
## který jen na oko pomalu ubývá, jakmile do něj jednotky začnou bít. Volavka na jeho hřbetě něco
## vycítí a uletí, z tůňky vyrazí aligátor (kudy proskočí, ty jednotky omráčí), popadne hrocha,
## mlátí s ním, roztrhne ho vejpůl, zařve a jde dál sám.
## Kreslí to sám aligátor (paint), po scéně zůstanou na cestě obě půlky a krev (tenhle uzel),
## dokud neskončí vlna.

const Art := preload("res://scripts/art.gd")
const Animal := preload("res://scripts/animal.gd")
const Fx := preload("res://scripts/fx.gd")
const HIPPO: EnemyData = preload("res://data/enemies/hippo.tres")
## Časy scény v herních vteřinách.
const LURK := 3.6
const FLEE := 4.3
const LUNGE := 5.4
const ROLL := 5.8
const TEAR := 7.0
const ROAR := 7.6
const END := 8.8
const TITLE := "Starý hroch"
## O kolik je starý hroch větší než obyčejný a jak dlouhý má krok (body).
const GIANT := 1.35
const STRIDE := 78.0
## Zvuky: ve kterou chvíli co zazní.
const SOUNDS := [[0.3, "hippo"], [2.4, "hippo"], [3.9, "hiss"], [4.3, "bird1"], [5.4, "roar"], [5.8, "smash"], [6.0, "hippo"], [6.4, "splat"], [6.6, "hippo"], [7.0, "boom"], [7.02, "splat"], [7.15, "smash"], [7.7, "roar"]]
## Jak dlouho se mizí po konci vlny.
const FADE := 1.5
## Na jak dlouho omráčí jednotky, přes které proskočí, a jak blízko dráhy skoku musí stát (body).
const STUN := 4.0
const STUN_REACH := 90.0
## Kam dopadne přední a zadní půlka (vůči místu roztržení) a jak se natočí.
const FRONT := [Vector2(118, -4), 0.4]
const REAR := [Vector2(-118, 4), -0.5]
## Jak daleko od středu aligátora jsou čelisti.
const JAWS := 112.0
## O kolik před místem, kde začíná boss, se odehraje otočka.
const BITE := Vector2(26, 2)

## Skončila vlna: zbytky pomalu zmizí.
var over := false
var _left := FADE


func _process(delta: float) -> void:
	if not over:
		return
	_left -= delta
	modulate.a = clampf(_left / FADE, 0.0, 1.0)
	if _left <= 0.0:
		queue_free()


func _draw() -> void:
	_blood(self, Vector2.ZERO, 46, 92.0)
	_halves(self, Vector2.ZERO, 1.0)


## Obě půlky: k = jak daleko už od sebe odletěly (0..1).
static func _halves(on: CanvasItem, middle: Vector2, k: float) -> void:
	var out := 1.0 - pow(1.0 - k, 3.0)
	# Kde jsou půlky, dokud drží pohromadě: přední vpředu, zadní vzadu (posun stejný jako v art_brod.py).
	var joint := 13.0 * 0.93 / 64.0 * HIPPO.radius * Animal.SIZE * GIANT
	for half: Array in [["stary_hroch_predek", joint, FRONT], ["stary_hroch_zadek", -joint, REAR]]:
		var at := middle + Vector2(half[1], 0).lerp(half[2][0], out)
		var turn: float = half[2][1] * out
		var lake := _smooth(0.3, 1.0, k)
		on.draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
		on.draw_circle(Vector2(-signf(half[1]) * 16.0, 14.0), 26.0 * lake, Color(0.4, 0.03, 0.03, 0.75))
		on.draw_set_transform(Vector2.ZERO)
		_sprite(on, HIPPO, half[0], at, turn, GIANT, Color(0.93, 0.86, 0.85))


## Kde je hroch za t vteřin proti místu, kam dojde (enter = odkud vychází, před krajem mapy).
static func walk(t: float, enter: float) -> float:
	var k := clampf(t / LUNGE, 0.0, 1.0)
	return enter * (1.0 - k) * (1.0 + k * 0.25)


## Pruh životů hrocha: jen na oko. Od prvního zásahu (hit, -1 = ještě žádný) pomalu po kouskách ubývá,
## aligátor ho pak dorazí: kousky mizí při každém škubnutí a zbytek při roztržení.
static func life(t: float, hit: float) -> float:
	var calm := 1.0
	if hit >= 0.0:
		calm -= 0.12 * floorf(clampf((minf(t, LUNGE) - hit) / maxf(LUNGE - hit, 0.5), 0.0, 1.0) * 7.0) / 7.0
	if t >= ROLL:
		calm *= 1.0 - 0.14 * floorf(minf(t - ROLL, TEAR - ROLL - 0.01) * 4.0 + 1.0)
	return calm if t < TEAR else 0.0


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


static func _shade(on: CanvasItem, at: Vector2) -> void:
	on.draw_set_transform(at + Vector2(4, 9), 0.0, Vector2(1.45, 0.95))
	Fx.soft(on, Vector2.ZERO, HIPPO.radius * 1.2 * GIANT, Color(0, 0, 0, 0.45))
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


## Volavka: veze se na hřbetě, před výpadem vzlétne pryč od tůňky.
static func _bird(on: CanvasItem, t: float, enter: float) -> void:
	var at := Vector2(-34, -4)
	if t < FLEE:
		# Občas se ohlédne.
		_wing(on, "volavka_sed", at, 0.35 * signf(sin(t * 1.9)) * _smooth(0.55, 0.9, absf(sin(t * 1.9))), 1.0, 1.0)
		return
	var q := t - FLEE
	if q > 2.2:
		return
	at.x += walk(FLEE, enter) - walk(t, enter)
	var way := Vector2(0.86, -0.5)
	at += way * (30.0 * q + 130.0 * q * q)
	var high := _smooth(0.0, 1.2, q)
	_wing(on, "volavka_%d" % [0, 1, 2, 1][int(q * 13.0) % 4], at + Vector2(10, 30) * high, way.angle(), 1.0, 0.3 * (1.0 - _smooth(1.5, 2.2, q)), Color.BLACK)
	_wing(on, "volavka_%d" % [0, 1, 2, 1][int(q * 13.0) % 4], at, way.angle(), 1.15 + 0.35 * high, 1.0 - _smooth(1.6, 2.2, q))


static func _wing(on: CanvasItem, file: String, at: Vector2, angle: float, size: float, alpha: float, tint: Color = Color.WHITE) -> void:
	var half := 36.0
	on.draw_set_transform(at, angle, Vector2(size, size))
	on.draw_texture_rect(Art.named(file), Rect2(-half, -half, half * 2.0, half * 2.0), false, Color(tint, alpha))
	on.draw_set_transform(Vector2.ZERO)


## t = kolik vteřin scény uběhlo, pool = střed tůňky vůči zvířeti, to_path = směr z tůňky na cestu,
## enter = odkud hroch vychází, hurt = čerstvý zásah (zčervená).
static func paint(on: CanvasItem, boss: EnemyData, t: float, pool: Vector2, to_path: Vector2, enter: float, hurt: float) -> void:
	var file := Art.file_of(boss)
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
	# Kde drží aligátor hrocha a kde má při tom tělo.
	var hold := BITE - to_path * JAWS
	if t < ROLL:
		# Starý hroch: těžký krok, prach od nohou a volavka na hřbetě.
		var gone := walk(t, enter) - enter
		var cycle := fposmod(gone / STRIDE, 1.0)
		for i in 2:
			var age := fposmod(cycle + i * 0.5, 1.0)
			Fx.soft(on, Vector2(-62.0 - age * 26.0, 30.0 - 60.0 * i), 10.0 + age * 16.0, Color(0.62, 0.52, 0.36, 0.7 * (1.0 - age)))
		_shade(on, Vector2.ZERO)
		_sprite(on, HIPPO, "stary_hroch_%d" % (int(cycle * 10.0) % 10), Vector2.ZERO, 0.0, GIANT,
			Color.WHITE.lerp(Color(1.7, 1.15, 1.1), clampf(hurt / 0.15, 0.0, 1.0)))
	if t >= LUNGE and t < ROLL:
		# Výpad z vody.
		var k := _smooth(LUNGE, ROLL, t)
		_sprite(on, boss, file + "_kous2", pool.lerp(hold, k), turn, lerpf(0.66, 1.0, k))
		_drops(on, pool + to_path * 30.0, (t - LUNGE) / 0.9, 46, 120.0, Color(0.88, 0.96, 1.0, 0.95), 1)
	elif t >= ROLL and t < TEAR:
		# Sevřel ho v půli a mlátí s ním ze strany na stranu. Hroch je těžký: drží tvar, jen se jím škube.
		var q := t - ROLL
		var swing := sin(q * 15.7) * 0.5 * _smooth(0.08, 0.35, q)
		var way := Vector2.from_angle(turn + swing)
		var mouth := hold + way * JAWS
		var jitter := Vector2(sin(t * 61.0), cos(t * 47.0)) * 3.0
		_drops(on, pool + to_path * 30.0, (t - LUNGE) / 0.9, 46, 120.0, Color(0.88, 0.96, 1.0, 0.95), 1)
		_blood(on, BITE, 6 + int(q * 26.0), 40.0 + q * 34.0)
		_shade(on, mouth)
		# Hroch napříč, čelisti se mu zakously do půlky.
		_sprite(on, HIPPO, "stary_hroch_%d" % (int(q * 16.0) % 10), mouth + jitter, swing * 0.8, GIANT,
			Color.WHITE.lerp(Color(1.0, 0.6, 0.55), _smooth(0.0, 0.9, q)))
		_sprite(on, boss, file + ("_kous2" if q < 0.12 else "_kous1"), hold + jitter, turn + swing, 1.04)
		# Krev stříká při každém škubnutí.
		var beat := fposmod(q * 5.0, 1.0)
		_drops(on, mouth, beat, 30, 120.0 + q * 40.0, Color(0.66, 0.05, 0.04, 1.0), int(q * 5.0) + 3)
	elif t >= TEAR:
		# Roztržení: půlky odletí od sebe, mezi nimi se natáhnou a přetrhnou vnitřnosti.
		var q := t - TEAR
		var k := clampf(q / 0.45, 0.0, 1.0)
		_blood(on, BITE, 60 + int(k * 30.0), 92.0 + k * 20.0)
		if q < 0.32:
			var reach := 1.0 - pow(1.0 - k, 3.0)
			var from: Vector2 = BITE + REAR[0] * reach * 0.62
			var to: Vector2 = BITE + FRONT[0] * reach * 0.62
			for i in 4:
				var sag := Vector2(0, (i - 1.5) * 9.0 + sin(i * 2.1) * 5.0)
				var bend := PackedVector2Array([from + sag * 0.4, from.lerp(to, 0.35) + sag, from.lerp(to, 0.65) - sag * 0.3, to + sag * 0.4])
				on.draw_polyline(bend, Color(0.3, 0.02, 0.03), 6.0 * (1.0 - q / 0.32) + 2.0, true)
				on.draw_polyline(bend, Color(0.72, 0.28, 0.3), 3.5 * (1.0 - q / 0.32) + 1.0, true)
		_drops(on, BITE, q / 0.8, 70, 200.0, Color(0.68, 0.05, 0.04, 1.0), 9)
		_drops(on, BITE, (q - 0.1) / 0.7, 40, 150.0, Color(0.45, 0.02, 0.02, 1.0), 17)
		# Aligátor se narovná k cestě a zařve.
		var settle := _smooth(TEAR, ROAR, t)
		var r := maxf(t - ROAR, 0.0)
		var roar := sin(PI * minf(r / (END - ROAR), 1.0)) if t >= ROAR else 0.0
		var angle := lerp_angle(turn, 0.0, settle)
		var at := hold.lerp(Vector2.ZERO, settle)
		if t >= ROAR:
			for i in 3:
				var ring := clampf(r * 1.5 - i * 0.22, 0.0, 1.0)
				if ring > 0.0 and ring < 1.0:
					Fx.ring(on, at + Vector2(80, 0), 34.0 + ring * 150.0, Color(1.0, 0.95, 0.85, 1.0 - ring))
		var shake := Vector2(sin(t * 57.0), cos(t * 43.0)) * 3.0 * roar
		var jaws := "_kous2" if roar > 0.6 or q < 0.25 else "_kous1" if roar > 0.25 else "_kous0"
		_sprite(on, boss, file + jaws, at + shake, angle, 1.0 + 0.08 * roar)
		# Půlky letí vzduchem přes něj.
		_halves(on, BITE, k)
	_bird(on, t, enter)
