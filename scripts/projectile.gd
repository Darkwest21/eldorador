class_name Projectile
extends Node2D

var _target: Enemy
var _damage: float
var _speed: float


func setup(target: Enemy, damage: float, speed: float) -> void:
	_target = target
	_damage = damage
	_speed = speed


func _process(delta: float) -> void:
	if not is_instance_valid(_target) or not _target.alive:
		queue_free()
		return
	position = position.move_toward(_target.position, _speed * delta)
	if position.is_equal_approx(_target.position):
		_target.take_damage(_damage)
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 6, Color(0.35, 0.35, 0.35))
