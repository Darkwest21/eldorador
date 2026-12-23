class_name Unit
extends Node2D
## Statická jednotka mimo údolí.

const PROJECTILE := preload("res://scenes/projectile.tscn")

var data: UnitData

var _cooldown: float = 0.0
var _swing: float = 0.0
var _swing_to := Vector2.ZERO


func setup(unit_data: UnitData) -> void:
	data = unit_data


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _swing > 0.0:
		_swing -= delta
		queue_redraw()
	if _cooldown > 0.0:
		return
	var target := _find_target()
	if target == null:
		return
	_cooldown = data.cooldown
	if data.projectile_speed > 0.0:
		var projectile: Projectile = PROJECTILE.instantiate()
		projectile.setup(target, data.damage, data.projectile_speed * GameMap.TILE)
		projectile.position = position
		get_parent().add_child(projectile)
	else:
		_swing = 0.15
		_swing_to = (target.position - position).limit_length(GameMap.TILE * 0.8)
		target.take_damage(data.damage)
		queue_redraw()


## Vybere nepřítele v dosahu, který je nejblíž základně.
func _find_target() -> Enemy:
	var best: Enemy = null
	var reach := data.attack_range * GameMap.TILE
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if not enemy.alive or position.distance_to(enemy.position) > reach:
			continue
		if best == null or enemy.travelled > best.travelled:
			best = enemy
	return best


func _draw() -> void:
	draw_rect(Rect2(-20, -20, 40, 40), data.color)
	draw_circle(Vector2.ZERO, 11, Color(0.95, 0.8, 0.65))
	if _swing > 0.0:
		draw_line(Vector2.ZERO, _swing_to, Color(0.35, 0.2, 0.08), 7.0)
