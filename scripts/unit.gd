class_name Unit
extends Node2D
## Statická jednotka mimo údolí.

const PROJECTILE := preload("res://scenes/projectile.tscn")

const Art := preload("res://scripts/art.gd")

var data: UnitData
var level: int = 1

var _cooldown: float = 0.0
var _swing: float = 0.0
var _swing_to := Vector2.ZERO
var _smash: float = 0.0


func damage() -> float:
	return data.damage * (1.0 + data.damage_per_level * (level - 1))


func attack_range() -> float:
	return data.attack_range + data.range_per_level * (level - 1)


func can_upgrade() -> bool:
	return level < data.max_level


func upgrade_price() -> int:
	return data.upgrade_cost * level


func upgrade() -> void:
	if can_upgrade():
		level += 1
		queue_redraw()


func can_evolve(wave: int) -> bool:
	return data.evolves_to != null and wave >= data.evolve_wave


func evolve() -> void:
	data = data.evolves_to
	queue_redraw()


func setup(unit_data: UnitData) -> void:
	data = unit_data


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _swing > 0.0:
		_swing -= delta
		queue_redraw()
	if _smash > 0.0:
		_smash -= delta
		queue_redraw()
	if _cooldown > 0.0:
		return
	var target := _find_target()
	if target == null:
		return
	_cooldown = data.cooldown
	var special := randf() < data.special_chance
	var hit := damage() * (data.special_damage if special else 1.0)
	if data.projectile_speed > 0.0:
		var projectile: Projectile = PROJECTILE.instantiate()
		projectile.setup(target, hit, data.projectile_speed * GameMap.TILE)
		projectile.kind = data.shot
		if special:
			projectile.set_slow(data.special_slow, data.special_slow_time)
		projectile.position = position
		get_parent().add_child(projectile)
	else:
		_swing = 0.15
		_swing_to = (target.position - position).limit_length(GameMap.TILE * 0.8)
		if special and data.special_radius > 0.0:
			_smash = 0.3
			_hit_around(target.position, hit)
		else:
			target.take_damage(hit)
		queue_redraw()
	if special:
		_shout(data.special_name)


func _hit_around(center: Vector2, amount: float) -> void:
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy.alive and center.distance_to(enemy.position) <= data.special_radius * GameMap.TILE:
			enemy.take_damage(amount)


## Krátký nápis nad jednotkou, ať je zvláštní útok vidět.
func _shout(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.position = position + Vector2(-60, -52)
	label.custom_minimum_size = Vector2(120, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	get_parent().add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 24.0, 0.7)
	tween.tween_callback(label.queue_free)


## Vybere nepřítele v dosahu, který je nejblíž základně.
func _find_target() -> Enemy:
	var best: Enemy = null
	var reach := attack_range() * GameMap.TILE
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if not enemy.alive or position.distance_to(enemy.position) > reach:
			continue
		if best == null or enemy.travelled > best.travelled:
			best = enemy
	return best


func _draw() -> void:
	var texture := Art.of(data)
	if texture != null:
		draw_texture_rect(texture, Rect2(-32, -36, 64, 64), false)
	else:
		draw_rect(Rect2(-20, -20, 40, 40), data.color)
	# Tečky = úroveň.
	for i in level - 1:
		draw_circle(Vector2(-12 + i * 12, 24), 4.5, Color(1, 0.85, 0.1))
	if _smash > 0.0:
		draw_arc(_swing_to, data.special_radius * GameMap.TILE, 0.0, TAU, 48, Color(1, 0.6, 0.1), 6.0, true)
	if _swing > 0.0:
		draw_line(Vector2.ZERO, _swing_to, Color(0.35, 0.2, 0.08), 7.0)
