class_name Projectile
extends Node2D
## Střela. Obyčejná letí za cílem, plošná dopadne na místo, průrazná letí rovně skrz.

const Zvuk := preload("res://scripts/zvuk.gd")
const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")
const Castice := preload("res://scripts/castice.gd")
## Druh střely -> obrázek a jak je na bojišti dlouhá.
const PICTURES := {"stone": ["pebble", 13.0], "boulder": ["boulder", 26.0], "spear": ["spear", 44.0], "arrow": ["arrow", 32.0],
	"bolt": ["bolt", 27.0], "bullet": ["bullet", 9.0], "ball": ["ball", 21.0], "rocket": ["rocket", 42.0]}
## Jak dlouhá je kouřová stopa.
const TRAILS := {"rocket": 9, "ball": 6, "bullet": 5}

var kind: String = "stone"
## Ohnivý šíp (výzkum z knihovny): cíl po zásahu ještě hoří.
var fire := false
var splash: float = 0.0
## Průrazná střela: kolik nepřátel ještě zasáhne a jak daleko doletí (px).
var pierce: int = 0
var reach: float = 0.0
## Zpoždění před vypuštěním (salva raket) a rozptyl dopadu.
var delay: float = 0.0
var scatter := Vector2.ZERO

var _dir := Vector2.ZERO
var _flown: float = 0.0
var _hit: Dictionary = {}
var _target: Enemy
var _damage: float
var _speed: float
var _slow: float = 0.0
var _slow_time: float = 0.0
## Kam střela letí. Doletí tam, i když cíl mezitím padne.
var _aim := Vector2.ZERO
var _total: float = 0.0
## Poslední polohy pro kouřovou stopu.
var _trail: PackedVector2Array = []


func setup(target: Enemy, damage: float, speed: float) -> void:
	_target = target
	_damage = damage
	_speed = speed
	_aim = target.position


## Hovno: cíl po zásahu na chvíli zpomalí a smrdí.
func set_slow(amount: float, time: float) -> void:
	_slow = amount
	_slow_time = time


func _process(delta: float) -> void:
	visible = delay <= 0.0
	if delay > 0.0:
		delay -= delta
		return
	if fire:
		queue_redraw()
	if TRAILS.has(kind):
		remember()
	if pierce > 0:
		_fly_through(delta)
	else:
		_fly_to(delta)


func remember() -> void:
	_trail.append(position)
	if _trail.size() > TRAILS[kind]:
		_trail.remove_at(0)
	queue_redraw()


func _alive() -> bool:
	return is_instance_valid(_target) and _target.alive


func _fly_to(delta: float) -> void:
	if _alive():
		_aim = _target.position + scatter
	fly(_aim, delta)
	if position.is_equal_approx(_aim):
		_land()
		queue_free()


## Kousek letu k cíli; stejně letí i střely v menu.
func fly(to: Vector2, delta: float) -> void:
	_aim = to
	if _total <= 0.0:
		_total = maxf(position.distance_to(to), 1.0)
	rotation = position.angle_to_point(to)
	position = position.move_toward(to, _speed * delta)
	if kind == "boulder" or kind == "stone":
		queue_redraw()


func _land() -> void:
	if _slow > 0.0 and _alive():
		_target.slow(_slow, _slow_time)
	if splash > 0.0:
		for enemy: Enemy in Enemy.all.duplicate():
			if enemy.alive and position.distance_to(enemy.position) <= splash * GameMap.TILE:
				enemy.take_damage(_damage)
		burst(Castice.battle)
		Zvuk.play("boom" if kind == "ball" or (kind == "boulder" and splash >= 0.7) else "pop" if kind == "rocket" else "hit")
	elif _alive():
		if fire:
			_target.afflict("fire", _damage * 0.5, 3.0)
		_target.take_damage(_damage)
		Castice.in_battle("hit", position, 0.7)
		Zvuk.play("hit")
	else:
		_miss()


## Dopad plošné střely.
func burst(on: Node2D) -> void:
	if not is_instance_valid(on):
		return
	if kind == "ball" or kind == "rocket":
		on.burst("blast", position, splash * GameMap.TILE)
	elif splash >= 0.7:
		on.burst("boulder", position, splash * GameMap.TILE)
	else:
		on.burst("hit", position, 1.2)


## Cíl mezitím padl: šíp zůstane chvíli ležet, kámen jen zapráší.
func _miss() -> void:
	if not is_instance_valid(Castice.battle):
		return
	if kind in ["arrow", "bolt", "spear"]:
		Castice.battle.leave(PICTURES[kind][0], position, PICTURES[kind][1], rotation)
	Castice.battle.burst("hit", position, 0.6)


## Letí za cílem, po zásahu pokračuje rovně a zraní i ty za ním.
func _fly_through(delta: float) -> void:
	if _alive() and not _hit.has(_target.get_instance_id()):
		_dir = position.direction_to(_target.position)
	elif _dir == Vector2.ZERO:
		# Cíl padl dřív, než střela vyletěla: letí tam, kde byl.
		_dir = position.direction_to(_aim)
	if _dir == Vector2.ZERO:
		queue_free()
		return
	rotation = _dir.angle()
	var from := position
	position += _dir * _speed * delta
	_flown += _speed * delta
	for enemy: Enemy in Enemy.all.duplicate():
		if not enemy.alive or enemy.covered or _hit.has(enemy.get_instance_id()):
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(enemy.position, from, position)
		if nearest.distance_to(enemy.position) > enemy.data.radius + 8.0:
			continue
		_hit[enemy.get_instance_id()] = true
		if fire:
			enemy.afflict("fire", _damage * 0.5, 3.0)
		enemy.take_damage(_damage)
		Castice.in_battle("hit", nearest, 0.7)
		Zvuk.play("hit")
		pierce -= 1
		if pierce <= 0:
			queue_free()
			return
	if _flown >= reach:
		if kind != "bullet":
			_miss()
		queue_free()


func _draw() -> void:
	var count := _trail.size()
	for i in count:
		var k := float(i + 1) / count
		if kind == "bullet":
			Fx.dot(self, to_local(_trail[i]), 1.0 + 1.5 * k, Color(1.0, 0.92, 0.6, 0.7 * k))
		else:
			Fx.soft(self, to_local(_trail[i]) + Vector2(-16 if kind == "rocket" else 0, 0), 11.0 - 5.0 * k, Color(0.88, 0.87, 0.83, 0.55 * k))
	if kind == "rocket":
		Fx.soft(self, Vector2(-20 - randf() * 5.0, 1), 9.0, Color(1.0, 0.62, 0.15))
	var picture: Array = PICTURES[kind]
	var file: String = picture[0]
	var width: float = picture[1]
	if _slow > 0.0:
		file = "dung"
		width = 19.0
	elif kind == "boulder":
		width = 14.0 + splash * 12.0
	if kind == "boulder" or kind == "stone":
		# Letí obloukem: uprostřed letu je výš, tedy větší, a stín mu uteče. Cestou se točí.
		var height := sin(PI * clampf(1.0 - position.distance_to(_aim) / maxf(_total, 1.0), 0.0, 1.0))
		var rise := 26.0 if kind == "boulder" else 12.0
		Fx.soft(self, Vector2(0, rise * height + 3.0).rotated(-rotation), width * 0.6, Color(0, 0, 0, 0.35))
		width *= 1.0 + (0.6 if kind == "boulder" else 0.3) * height
		draw_set_transform(Vector2(0, -rise * 0.4 * height).rotated(-rotation), position.x * 0.05)
	# Velké stroje střílejí větší šípy.
	if pierce >= 2 and kind != "boulder":
		width *= 1.9
	var part := Art.region("fx_" + file)
	var size := Vector2(width, width * part.size.y / part.size.x)
	# Dlouhé střely mají v místě střely hrot, kulaté střed.
	var from := Vector2(-size.x * 0.8, -size.y / 2.0) if part.size.x > part.size.y * 1.6 else -size / 2.0
	draw_texture_rect_region(Art.SHEET, Rect2(from, size), part)
	if fire:
		# Kometa: plameny od hrotu dozadu.
		for i in 6:
			var k := 1.0 - i / 6.0
			var at := Vector2(-i * 6.0, randf_range(-2.0, 2.0) * (1.0 - k))
			Fx.soft(self, at, 4.0 + 7.0 * k, Color(1.0, 0.3 + 0.4 * k, 0.05, 0.8 * k))
		Fx.dot(self, Vector2(1, 0), 3.0, Color(1.0, 0.95, 0.6))
