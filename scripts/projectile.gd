class_name Projectile
extends Node2D

var kind: String = "stone"
var splash: float = 0.0

var _target: Enemy
var _damage: float
var _speed: float
var _slow: float = 0.0
var _slow_time: float = 0.0


func setup(target: Enemy, damage: float, speed: float) -> void:
	_target = target
	_damage = damage
	_speed = speed


## Hovno: cíl po zásahu na chvíli zpomalí.
func set_slow(amount: float, time: float) -> void:
	_slow = amount
	_slow_time = time


func _process(delta: float) -> void:
	if not is_instance_valid(_target) or not _target.alive:
		queue_free()
		return
	rotation = position.angle_to_point(_target.position)
	position = position.move_toward(_target.position, _speed * delta)
	if position.is_equal_approx(_target.position):
		if _slow > 0.0:
			_target.slow(_slow, _slow_time)
		if splash > 0.0:
			for node in get_tree().get_nodes_in_group("enemies"):
				if node.alive and position.distance_to(node.position) <= splash * GameMap.TILE:
					node.take_damage(_damage)
		else:
			_target.take_damage(_damage)
		queue_free()


func _draw() -> void:
	if _slow > 0.0:
		draw_circle(Vector2.ZERO, 8, Color(0.42, 0.27, 0.1))
		draw_circle(Vector2(0, -7), 5, Color(0.42, 0.27, 0.1))
	elif kind == "boulder":
		draw_circle(Vector2.ZERO, 13, Color(0.17, 0.11, 0.07))
		draw_circle(Vector2.ZERO, 10.5, Color(0.6, 0.6, 0.57))
	elif kind == "stone":
		draw_circle(Vector2.ZERO, 6, Color(0.35, 0.35, 0.35))
	else:
		# Oštěp, šíp a šipka: násada s hrotem, otočená k cíli.
		var length: float = {"spear": 34.0, "arrow": 24.0, "bolt": 18.0}[kind]
		var width := 3.0 if kind == "arrow" else 4.5
		draw_line(Vector2(-length, 0), Vector2.ZERO, Color(0.45, 0.29, 0.14), width)
		draw_colored_polygon(PackedVector2Array([Vector2(8, 0), Vector2(-2, -5), Vector2(-2, 5)]), Color(0.75, 0.75, 0.72))
