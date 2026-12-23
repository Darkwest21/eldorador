class_name Projectile
extends Node2D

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
	position = position.move_toward(_target.position, _speed * delta)
	if position.is_equal_approx(_target.position):
		if _slow > 0.0:
			_target.slow(_slow, _slow_time)
		_target.take_damage(_damage)
		queue_free()


func _draw() -> void:
	if _slow > 0.0:
		draw_circle(Vector2.ZERO, 8, Color(0.42, 0.27, 0.1))
		draw_circle(Vector2(0, -7), 5, Color(0.42, 0.27, 0.1))
	else:
		draw_circle(Vector2.ZERO, 6, Color(0.35, 0.35, 0.35))
