extends Node2D
## Přesun jednotky: skoro vždy jen obláček prachu na obou místech. Jednou z dvaceti
## na starém místě zčerná a shoří a na novém se objeví s modrým bleskem.

const Vojak := preload("res://scripts/vojak.gd")
const Fx := preload("res://scripts/fx.gd")
const Zvuk := preload("res://scripts/zvuk.gd")
const FIRE := preload("res://art/ohen_presun.png")
const BURN := 0.85
const BODY := 0.55
const ARRIVE := 0.7
const END := 1.7
## Podíl přesunů s ohněm a bleskem.
const RARE := 0.05
## Prach: kdy se jednotka na novém místě ukáže a jak dlouho obláček trvá.
const POP := 0.15
const PUFF := 0.5

## Odkud a kam (souřadnice na mapě).
var from := Vector2.ZERO
var to := Vector2.ZERO
var unit: Node2D
var data: Resource
var angle := 0.0
var sound := ""
## Vzácný přesun s ohněm a bleskem.
var fire := false

var _age := 0.0
var _arrived := false
var _body: Node2D
var _top: Node2D
var _seed := 0


func _ready() -> void:
	z_index = 3
	var luck := RandomNumberGenerator.new()
	luck.randomize()
	_seed = luck.randi()
	fire = luck.randf() < RARE
	_body = Node2D.new()
	_body.position = from
	_body.draw.connect(_draw_body)
	add_child(_body)
	_top = Node2D.new()
	_top.draw.connect(_draw_top)
	add_child(_top)
	# Než se přesun dokončí, jednotka na novém místě není a nestřílí.
	unit.set_meta("move_fx", get_instance_id())
	unit.visible = false
	unit.process_mode = Node.PROCESS_MODE_DISABLED


func _exit_tree() -> void:
	_show_unit()


func _show_unit() -> void:
	if _arrived:
		return
	_arrived = true
	if is_instance_valid(unit) and unit.get_meta("move_fx", 0) == get_instance_id():
		unit.visible = true
		unit.scale = Vector2.ONE
		unit.modulate.a = 1.0
		unit.process_mode = Node.PROCESS_MODE_INHERIT


func _process(delta: float) -> void:
	_age += delta
	if not fire:
		_puff_step()
		return
	if _age >= ARRIVE and not _arrived:
		_show_unit()
		if sound != "":
			Zvuk.play(sound)
	# Po zjevení jednotka krátce bíle zazáří.
	if _arrived and is_instance_valid(unit) and unit.get_meta("move_fx", 0) == get_instance_id():
		var flash := clampf(1.0 - (_age - ARRIVE) / 0.3, 0.0, 1.0)
		unit.modulate = Color(1.0 + flash * 1.6, 1.0 + flash * 1.9, 1.0 + flash * 2.4)
	_body.visible = _age < BODY
	var dark := clampf(_age / 0.4, 0.0, 1.0)
	_body.modulate = Color.WHITE.lerp(Color(0.07, 0.05, 0.03), dark)
	queue_redraw()
	_body.queue_redraw()
	_top.queue_redraw()
	if _age >= END:
		queue_free()


## Obyčejný přesun. Jednotka je vidět hned, ale střílí až po stejné době jako dřív.
func _puff_step() -> void:
	var mine: bool = is_instance_valid(unit) and unit.get_meta("move_fx", 0) == get_instance_id()
	if mine and _age >= POP:
		if not unit.visible and sound != "":
			Zvuk.play(sound)
		unit.visible = true
		var k := clampf((_age - POP) / 0.15, 0.0, 1.0)
		if not _arrived:
			unit.scale = Vector2.ONE * lerpf(0.7, 1.0, k)
			unit.modulate.a = k
	if _age >= ARRIVE and not _arrived:
		if mine:
			unit.modulate.a = 1.0
		_show_unit()
	_body.visible = _age < 0.08
	_body.modulate.a = 1.0 - _age / 0.08
	_body.queue_redraw()
	_top.queue_redraw()
	if _age >= ARRIVE + 0.05:
		queue_free()


func _draw_puff(at: Vector2, u: float, seed_: int) -> void:
	if u < 0.0 or u >= 1.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in 11:
		var a := i / 11.0 * TAU + rng.randf()
		var far := 8.0 + 36.0 * u * (0.6 + rng.randf() * 0.6)
		var g := rng.randf_range(0.75, 0.94)
		Fx.dot(_top, at + Vector2(cos(a) * far, sin(a) * far * 0.7 - 12.0 * u),
				(15.0 + rng.randf() * 8.0) * (1.0 - u * 0.5), Color(g, g - 0.03, g - 0.09, 0.8 * (1.0 - u)))


func _draw_body() -> void:
	Vojak.draw(_body, data, Vector2.ZERO, angle, 10.0, 10.0, false)


## Ožehnutá zem pod místem, odkud jednotka zmizela.
func _draw() -> void:
	if not fire:
		return
	var alpha := minf(_age / 0.3, 1.0) * clampf(1.0 - (_age - 1.2) / 0.5, 0.0, 1.0)
	draw_set_transform(from + Vector2(0, 5), 0.0, Vector2(1.0, 0.57))
	Fx.soft(self, Vector2.ZERO, 34.0, Color(0.1, 0.07, 0.04, 0.6 * alpha))
	draw_set_transform(Vector2.ZERO)


func _draw_top() -> void:
	if not fire:
		_draw_puff(from, _age / PUFF, _seed)
		_draw_puff(to, (_age - POP) / PUFF, _seed + 1)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	_draw_ash(rng)
	_draw_fire(rng)
	_draw_bolt()


func _draw_fire(rng: RandomNumberGenerator) -> void:
	var u := _age / BURN
	if u >= 1.0:
		return
	Fx.soft(_top, from + Vector2(0, 4), 54.0, Color(1.0, 0.5, 0.1, 0.6 * sin(PI * minf(u * 1.05, 1.0))))
	var frame := mini(int(_age / 0.05), 17)
	_top.draw_texture_rect_region(FIRE, Rect2(from + Vector2(-55, -86), Vector2(110, 130)),
			Rect2((frame % 6) * 220, (frame / 6) * 260, 220, 260))
	for i in 16:
		var born := rng.randf() * 0.7
		var x := rng.randf_range(-22.0, 22.0)
		var rise := rng.randf_range(40.0, 75.0)
		var a := (u - born) / 0.35
		if a >= 0.0 and a < 1.0:
			Fx.dot(_top, from + Vector2(x + sin(a * 6.0 + i) * 6.0, -8.0 - rise * a), 2.4 * (1.0 - a) + 0.5,
					Color(1.0, 0.84 - 0.43 * a, 0.24, 1.0 - a * a))


## Popel odfoukne vítr.
func _draw_ash(rng: RandomNumberGenerator) -> void:
	var u := (_age - BODY) / 0.75
	if u < 0.0 or u >= 1.0:
		return
	for i in 46:
		var at := from + Vector2(rng.randf_range(-26.0, 26.0), rng.randf_range(-24.0, 22.0))
		at += Vector2(34.0 * u * rng.randf_range(0.3, 1.4), -26.0 * u * rng.randf())
		var grey := rng.randf_range(0.1, 0.37)
		Fx.dot(_top, at, rng.randf_range(1.5, 4.0) * (1.0 - u * 0.6), Color(grey, grey - 0.02, grey - 0.04, 0.9 * (1.0 - u)))


func _draw_bolt() -> void:
	var t := _age - ARRIVE
	if t < 0.0:
		return
	var wave := t / 0.4
	if wave < 1.0:
		var radius := 16.0 + 52.0 * wave
		_top.draw_set_transform(to + Vector2(0, 8), 0.0, Vector2(1.0, 0.62))
		_top.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.47, 0.76, 1.0, 1.0 - wave), 6.0 * (1.0 - wave) + 1.0, true)
		_top.draw_set_transform(Vector2.ZERO)
	var u := t / 0.32
	if u >= 1.0:
		return
	# Klikatina se během úderu několikrát změní.
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + int(u * 7.0)
	var top := to + Vector2(rng.randf_range(-30.0, 30.0), -170.0)
	var points := PackedVector2Array([top])
	for i in range(1, 7):
		var k := i / 7.0
		points.append(top.lerp(to, k) * Vector2(0, 1) + Vector2(to.x + rng.randf_range(-22.0, 22.0) * (1.0 - k * 0.5), 0))
	points.append(to)
	var alpha := 1.0 - u * u
	Fx.soft(_top, to, 24.0 + 44.0 * u, Color(0.75, 0.9, 1.0, 0.8 * (1.0 - u)))
	for line: Array in [[24.0, Color(0.35, 0.67, 1.0, 0.22)], [15.0, Color(0.35, 0.67, 1.0, 0.55)], [7.0, Color(0.75, 0.9, 1.0, 1.0)], [3.0, Color.WHITE]]:
		var color: Color = line[1]
		color.a *= alpha
		_top.draw_polyline(points, color, line[0], true)
