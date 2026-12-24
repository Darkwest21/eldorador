class_name Unit
extends Node2D
## Statická jednotka mimo údolí.

const PROJECTILE := preload("res://scenes/projectile.tscn")
const Smoke := preload("res://scripts/smoke.gd")

const Art := preload("res://scripts/art.gd")

var data: UnitData
var level: int = 1

var _cooldown: float = 0.0
var _swing: float = 0.0
var _swing_to := Vector2.ZERO
var _smash: float = 0.0
## Chvíli po hodu se ukazuje obrázek "<jméno>_throw", pokud existuje.
var _thrown: float = 0.0
## Nabíjení před hodem (jen jednotky s obrázkem "<jméno>_load").
var _loading: float = 0.0
## Kam jednotka kouká (obrázky koukají doprava).
var _angle: float = PI / 2.0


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
	return data.evolves_to != null and (wave >= data.evolve_wave or Settings.test_mode)


func evolve() -> void:
	data = data.evolves_to
	queue_redraw()


func setup(unit_data: UnitData) -> void:
	data = unit_data


func _ready() -> void:
	# Na začátku kouká směrem k údolí.
	_angle = PI / 2.0 if position.y < GameMap.ROWS * GameMap.TILE / 2.0 else -PI / 2.0


func _process(delta: float) -> void:
	var seen := _find_target()
	if seen != null:
		var wanted := (seen.position - position).angle()
		if absf(angle_difference(_angle, wanted)) > 0.01:
			_angle = lerp_angle(_angle, wanted, minf(delta * 12.0, 1.0))
			queue_redraw()
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _swing > 0.0:
		_swing -= delta
		queue_redraw()
	if _smash > 0.0:
		_smash -= delta
		queue_redraw()
	if _thrown > 0.0:
		_thrown -= delta
		queue_redraw()
	if _loading > 0.0:
		_loading -= delta
		if _loading <= 0.0:
			queue_redraw()
			if seen != null:
				_attack(seen)
		return
	if _cooldown > 0.0 or seen == null:
		return
	if _art("_load") != null:
		_loading = 0.5
		queue_redraw()
		return
	_attack(seen)


func _art(suffix: String) -> Texture2D:
	return Art.named(data.resource_path.get_file().get_basename() + suffix)


func _attack(target: Enemy) -> void:
	_cooldown = data.cooldown
	var special := randf() < data.special_chance
	var hit := damage() * (data.special_damage if special else 1.0)
	if data.projectile_speed > 0.0:
		var near := _enemies_around(target.position, 1.2)
		_thrown = 0.7 if data.splash >= 0.7 or data.smoke > 0.0 else 0.3
		queue_redraw()
		for i in _volley_size():
			var projectile: Projectile = PROJECTILE.instantiate()
			var aim: Enemy = target if i == 0 else near.pick_random()
			projectile.setup(aim, hit, data.projectile_speed * GameMap.TILE)
			projectile.kind = data.shot
			projectile.splash = data.splash
			projectile.pierce = data.pierce
			projectile.reach = (attack_range() + 1.0) * GameMap.TILE
			if special:
				projectile.set_slow(data.special_slow, data.special_slow_time)
			# Ze sítě vylétají zepředu, kameny ze salvy neletí přesně přes sebe.
			var mouth := Vector2.from_angle(_angle) * (data.muzzle if data.muzzle > 0.0 else (data.draw_size * 0.35 if _art("_throw") != null else 0.0))
			projectile.position = position + mouth + (Vector2.ZERO if i == 0 else Vector2(randf_range(-18, 18), randf_range(-18, 18)))
			if data.shot == "rocket":
				# Rakety vylétají rychle po sobě a trochu se rozptýlí.
				projectile.delay = i * 0.07
				projectile.scatter = Vector2(randf_range(-16, 16), randf_range(-16, 16))
			get_parent().add_child(projectile)
		if data.smoke > 0.0:
			var cloud := Smoke.new()
			# Rakety kouří dozadu, hlavně dopředu.
			var side := -1.0 if data.shot == "rocket" else 1.0
			cloud.position = position + Vector2.from_angle(_angle) * data.muzzle * side
			cloud.direction = Vector2.from_angle(_angle) * side
			cloud.strength = data.smoke
			get_parent().add_child(cloud)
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


func _volley_size() -> int:
	var roll := randf()
	for i in data.volley_chances.size():
		roll -= data.volley_chances[i]
		if roll < 0.0:
			return data.volley_min + i
	return data.volley_min


func _enemies_around(center: Vector2, tiles: float) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(node: Node) -> bool:
		return node.alive and center.distance_to(node.position) <= tiles * GameMap.TILE)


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
	# Velké jednotky (síť, trebuchet) mají uprostřed volno, kulatý stín by tam strašil.
	if data.draw_size <= 80.0:
		draw_circle(Vector2(3, 6), 20.0, Color(0, 0, 0, 0.22))
	var texture := Art.of(data)
	if _loading > 0.0:
		texture = _art("_load")
	elif _thrown > 0.0 and _art("_throw") != null:
		texture = _art("_throw")
	# Velké stroje mají zvlášť stín, posunutý pořád stejně bez ohledu na natočení.
	var shade_art: Texture2D = _art("_throw_shadow") if _thrown > 0.0 else null
	if shade_art == null:
		shade_art = _art("_shadow")
	if shade_art != null:
		draw_set_transform(Vector2(10, 14), _angle, Vector2.ONE)
		draw_texture_rect(shade_art, Rect2(Vector2.ONE * -data.draw_size / 2.0, Vector2.ONE * data.draw_size), false)
		draw_set_transform(Vector2.ZERO)
	if texture != null:
		# Při úderu nablízko se postava vysune dopředu.
		var lunge := Vector2.from_angle(_angle) * (10.0 if _swing > 0.0 else 0.0)
		draw_set_transform(lunge, _angle, Vector2.ONE)
		draw_texture_rect(texture, Rect2(Vector2.ONE * -data.draw_size / 2.0, Vector2.ONE * data.draw_size), false)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_rect(Rect2(-20, -20, 40, 40), data.color)
	# Tečky = úroveň.
	for i in level - 1:
		draw_circle(Vector2(-6 + i * 12, 28), 5.5, Color(0.17, 0.11, 0.07))
		draw_circle(Vector2(-6 + i * 12, 28), 4.0, Color(1, 0.85, 0.1))
	if _smash > 0.0:
		draw_arc(_swing_to, data.special_radius * GameMap.TILE, 0.0, TAU, 48, Color(1, 0.6, 0.1), 6.0, true)
	if _swing > 0.0:
		draw_arc(Vector2.ZERO, _swing_to.length(), _angle - 0.7, _angle + 0.7, 16, Color(1, 1, 1, 0.7), 5.0, true)
