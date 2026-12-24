class_name Projectile
extends Node2D

var kind: String = "stone"
var splash: float = 0.0
## Průrazná střela: kolik nepřátel ještě zasáhne a jak daleko doletí (px).
var pierce: int = 0
var reach: float = 0.0
var _dir := Vector2.ZERO
var _flown: float = 0.0
var _hit: Dictionary = {}

var _target: Enemy
var _damage: float
var _speed: float
var _slow: float = 0.0
var _slow_time: float = 0.0
## Plošná střela doletí na místo, i když cíl mezitím padne.
var _aim := Vector2.ZERO
var _total: float = 0.0
## Zpoždění před vypuštěním (salva raket) a rozptyl dopadu.
var delay: float = 0.0
var scatter := Vector2.ZERO
## Poslední polohy pro kouřovou stopu.
var _trail: PackedVector2Array = []

const Impact := preload("res://scripts/impact.gd")


func setup(target: Enemy, damage: float, speed: float) -> void:
	_target = target
	_damage = damage
	_speed = speed
	_aim = target.position


## Hovno: cíl po zásahu na chvíli zpomalí.
func set_slow(amount: float, time: float) -> void:
	_slow = amount
	_slow_time = time


## Letí za cílem, po zásahu pokračuje rovně a zraní i ty za ním.
func _fly_through(delta: float) -> void:
	if is_instance_valid(_target) and _target.alive and not _hit.has(_target.get_instance_id()):
		_dir = position.direction_to(_target.position)
	if _dir == Vector2.ZERO:
		queue_free()
		return
	rotation = _dir.angle()
	var from := position
	position += _dir * _speed * delta
	_flown += _speed * delta
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if not enemy.alive or _hit.has(enemy.get_instance_id()):
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(enemy.position, from, position)
		if nearest.distance_to(enemy.position) > enemy.data.radius + 8.0:
			continue
		_hit[enemy.get_instance_id()] = true
		enemy.take_damage(_damage)
		pierce -= 1
		if pierce <= 0:
			queue_free()
			return
	if _flown >= reach:
		queue_free()


func _process(delta: float) -> void:
	visible = delay <= 0.0
	if delay > 0.0:
		delay -= delta
		return
	if kind in ["rocket", "ball", "bullet"]:
		_trail.append(position)
		if _trail.size() > (9 if kind == "rocket" else 5):
			_trail.remove_at(0)
		queue_redraw()
	if pierce > 0:
		_fly_through(delta)
		return
	var alive := is_instance_valid(_target) and _target.alive
	if alive:
		_aim = _target.position + scatter
	elif splash <= 0.0 or _aim == Vector2.ZERO:
		queue_free()
		return
	if _total <= 0.0:
		_total = maxf(position.distance_to(_aim), 1.0)
	rotation = position.angle_to_point(_aim)
	position = position.move_toward(_aim, _speed * delta)
	if kind == "boulder":
		queue_redraw()
	if not position.is_equal_approx(_aim):
		return
	if _slow > 0.0 and alive:
		_target.slow(_slow, _slow_time)
	if splash > 0.0:
		for node in get_tree().get_nodes_in_group("enemies"):
			if node.alive and position.distance_to(node.position) <= splash * GameMap.TILE:
				node.take_damage(_damage)
		if splash >= 0.7 or kind == "rocket":
			var impact := Impact.new()
			impact.position = position
			impact.radius = splash * GameMap.TILE
			impact.fire = kind == "ball" or kind == "rocket"
			get_parent().add_child(impact)
	else:
		_target.take_damage(_damage)
	queue_free()


func _draw() -> void:
	if _slow > 0.0:
		draw_circle(Vector2.ZERO, 8, Color(0.42, 0.27, 0.1))
		draw_circle(Vector2(0, -7), 5, Color(0.42, 0.27, 0.1))
	elif kind == "boulder":
		# Balvan letí obloukem: uprostřed letu je výš, tedy větší, a stín mu uteče.
		var height := sin(PI * clampf(1.0 - position.distance_to(_aim) / maxf(_total, 1.0), 0.0, 1.0))
		var size := (7.0 + splash * 6.0) * (1.0 + 0.6 * height)
		draw_circle(Vector2(0, 26.0 * height).rotated(-rotation), size * 0.8, Color(0, 0, 0, 0.22))
		draw_circle(Vector2.ZERO, size, Color(0.17, 0.11, 0.07))
		draw_circle(Vector2.ZERO, size - 2.5, Color(0.6, 0.6, 0.57))
		draw_circle(Vector2(-size * 0.25, -size * 0.25).rotated(-rotation), size * 0.3, Color(0.74, 0.74, 0.7))
	elif kind == "rocket":
		for i in _trail.size():
			var k := float(i + 1) / _trail.size()
			draw_circle(to_local(_trail[i]) + Vector2(-18, 0), 2.0 + 4.0 * (1.0 - k), Color(0.85, 0.83, 0.78, 0.5 * k))
		draw_colored_polygon(PackedVector2Array([Vector2(-24 - randf() * 8.0, 0), Vector2(-12, -5), Vector2(-12, 5)]), Color(1.0, 0.6, 0.1))
		draw_line(Vector2(-30, 0), Vector2(8, 0), Color(0.17, 0.11, 0.07), 5.0)
		draw_line(Vector2(-29, 0), Vector2(8, 0), Color(0.79, 0.6, 0.36), 2.5)
		draw_line(Vector2(-12, -3), Vector2(3, -3), Color(0.17, 0.11, 0.07), 6.0)
		draw_line(Vector2(-11, -3), Vector2(2, -3), Color(0.82, 0.22, 0.18), 3.5)
		draw_colored_polygon(PackedVector2Array([Vector2(13, 0), Vector2(4, -4), Vector2(4, 4)]), Color(0.8, 0.8, 0.78))
		# zlatý ovaz a bílé opeření jako na voze
		draw_line(Vector2(-4, -5.5), Vector2(-4, 0), Color(0.85, 0.66, 0.25), 2.0)
		for side in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(-30, 0), Vector2(-33, side * 5.0), Vector2(-25, side * 4.0), Vector2(-22, 0)]), Color(0.95, 0.92, 0.84))
	elif kind == "ball":
		for i in _trail.size():
			var k := float(i + 1) / _trail.size()
			draw_circle(to_local(_trail[i]), 4.0 + 5.0 * k, Color(0.8, 0.8, 0.78, 0.3 * k))
		draw_circle(Vector2.ZERO, 11, Color(0.08, 0.07, 0.06))
		draw_circle(Vector2.ZERO, 9, Color(0.3, 0.29, 0.28))
		draw_circle(Vector2(-3, -3).rotated(-rotation), 3, Color(0.62, 0.61, 0.58))
	elif kind == "bullet":
		if not _trail.is_empty():
			draw_line(to_local(_trail[0]), Vector2.ZERO, Color(1.0, 0.92, 0.6, 0.6), 2.5)
		draw_circle(Vector2.ZERO, 4.5, Color(0.1, 0.09, 0.08))
		draw_circle(Vector2(-1, -1), 2.0, Color(0.6, 0.6, 0.58))
	elif kind == "stone":
		draw_circle(Vector2.ZERO, 6, Color(0.35, 0.35, 0.35))
	else:
		# Oštěp, šíp a šipka: násada s hrotem, otočená k cíli.
		var length: float = {"spear": 34.0, "arrow": 24.0, "bolt": 18.0}[kind]
		var width := 3.0 if kind == "arrow" else 4.5
		draw_line(Vector2(-length, 0), Vector2.ZERO, Color(0.45, 0.29, 0.14), width)
		draw_colored_polygon(PackedVector2Array([Vector2(8, 0), Vector2(-2, -5), Vector2(-2, 5)]), Color(0.75, 0.75, 0.72))
