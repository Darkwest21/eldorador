class_name Unit
extends Node2D
## Statická jednotka mimo údolí.

const Zvuk := preload("res://scripts/zvuk.gd")
const Vylepseni := preload("res://scripts/vylepseni.gd")
const PROJECTILE := preload("res://scenes/projectile.tscn")
const Vojak := preload("res://scripts/vojak.gd")
const Castice := preload("res://scripts/castice.gd")
const Fx := preload("res://scripts/fx.gd")
const Art := preload("res://scripts/art.gd")
## Jak často se jednotka rozhlíží po lepším cíli. Před každou ranou se podívá vždy.
const LOOK_EVERY := 0.12
const LOAD_TIME := 0.5

var data: UnitData
var level: int = 1

## Sekundy do další rány; pod nulu jde jen o zbytek snímku, aby kadence nezávisela na FPS.
var _cooldown: float = 0.0
var _since: float = 99.0
## Nabíjení před hodem (jen jednotky s obrázkem "<jméno>_load").
var _loading: float = 0.0
var _seen: Enemy
var _look_in: float = randf() * LOOK_EVERY
## Kam jednotka kouká (obrázky koukají doprava).
var _angle: float = PI / 2.0
## Zvláštní rána do okolí: kde a jak dlouho je ještě vidět kruh.
var _smash: float = 0.0
var _smash_at := Vector2.ZERO
## 1..0 po postavení, vylepšení nebo vývoji.
var _fresh: float = 0.0
var _moved: bool = true
## Vývoj: 1..0, v první půlce se stará jednotka stáhne, v druhé vyskočí nová.
var _change: float = 0.0
var _old: UnitData


func damage() -> float:
	var bonus := 1.2 if data.projectile_speed <= 0.0 and Vylepseni.done.has("sharp") else 1.0
	return data.damage * (1.0 + data.damage_per_level * (level - 1)) * bonus


## Vylepšení z osady: jméno jednotky -> kolikrát delší dostřel.
static var boosts: Dictionary = {}


static func boost_of(unit_data: UnitData) -> float:
	return boosts.get(unit_data.resource_path.get_file().get_basename(), 1.0)


func attack_range() -> float:
	return (data.attack_range + data.range_per_level * (level - 1)) * boost_of(data)


func can_upgrade() -> bool:
	return level < data.max_level


func upgrade_price() -> int:
	return data.upgrade_cost * level


func upgrade_all_price() -> int:
	var sum := 0
	for i in range(level, data.max_level):
		sum += data.upgrade_cost * i
	return sum


## Kolik vylepšení si hráč za "budget" může dovolit: x = počet, y = cena dohromady.
func affordable(budget: int) -> Vector2i:
	var count := 0
	var sum := 0
	for i in range(level, data.max_level):
		var price: int = data.upgrade_cost * i
		if sum + price > budget and not Settings.test_mode:
			break
		sum += price
		count += 1
	return Vector2i(count, sum)


## Polovina ceny jednotky (i s vývojem) a polovina toho, co stála vylepšení.
func move_price() -> int:
	var paid := data.cost
	var config: Resource = load("res://data/game.tres")
	for first: UnitData in config.units:
		var step := first
		var sum := first.cost
		while step != null and step != data:
			sum += step.evolve_cost
			step = step.evolves_to as UnitData
		if step == data:
			paid = sum
			break
	for i in range(1, level):
		paid += data.upgrade_cost * i
	return paid / 2


func upgrade() -> void:
	if can_upgrade():
		level += 1
		cheer()


func can_evolve(wave: int) -> bool:
	return data.evolves_to != null and ((wave >= data.evolve_wave and not can_upgrade()) or Settings.test_mode)


func evolve() -> void:
	_old = data
	_change = 1.0
	data = data.evolves_to
	# Nový druh začíná nevylepšený.
	level = 1
	_loading = 0.0
	_since = 99.0
	cheer()


## Záře a poskočení po vylepšení a vývoji.
func cheer() -> void:
	_fresh = 1.0
	Castice.in_battle("gold", position)


## Dopadne na zem, když ji hráč postaví.
func drop_in() -> void:
	_fresh = 1.0
	Castice.in_battle("dust", position + Vector2(0, 14), 1.3)


func setup(unit_data: UnitData) -> void:
	data = unit_data


func _ready() -> void:
	# Na začátku kouká směrem k údolí.
	_angle = PI / 2.0 if position.y < GameMap.ROWS * GameMap.TILE / 2.0 else -PI / 2.0


func _process(delta: float) -> void:
	_since += delta
	_smash = maxf(_smash - delta, 0.0)
	_fresh = maxf(_fresh - delta * 3.0, 0.0)
	_look_in -= delta
	if _look_in <= 0.0 or not is_instance_valid(_seen) or not _in_reach(_seen):
		_look_in = LOOK_EVERY
		_seen = _find_target()
	var turned := false
	if _seen != null:
		var wanted := (_seen.position - position).angle()
		if absf(angle_difference(_angle, wanted)) > 0.01:
			_angle = lerp_angle(_angle, wanted, minf(delta * 12.0, 1.0))
			turned = true
	_fight(delta)
	if _change > 0.0:
		_animate_change(delta)
	var moves := turned or _change > 0.0 or _loading > 0.0 or _fresh > 0.0 or _smash > 0.0 or Vojak.moves(data, _since, _cooldown, _seen != null)
	# O snímek déle, ať se po akci nakreslí i klidová poloha.
	if moves or _moved:
		queue_redraw()
	_moved = moves


func _animate_change(delta: float) -> void:
	_change = maxf(_change - delta / 1.1, 0.0)
	var size := 1.0
	if _change > 0.5:
		size = 1.0 - (1.0 - _change) * 1.1
	else:
		if _old != null:
			_old = null
			Castice.in_battle("gold", position, 1.6)
			Castice.in_battle("dust", position + Vector2(0, 14), 1.4)
		var k := 1.0 - _change * 2.0
		size = 0.45 + 0.55 * k + 0.3 * sin(k * PI)
	scale = Vector2(size, size)
	# Uprostřed proměny se jednotka rozzáří.
	var glow := maxf(1.0 - absf(_change - 0.5) * 2.2, 0.0)
	modulate = Color(1.0 + glow * 1.6, 1.0 + glow * 1.3, 1.0 + glow * 0.4)


func _fight(delta: float) -> void:
	_cooldown -= delta
	if _loading > 0.0:
		_loading -= delta
		if _loading <= 0.0:
			_seen = _find_target()
			if _seen != null:
				_cooldown = _loading
				_attack(_seen)
			_loading = 0.0
		return
	if _cooldown > 0.0:
		return
	if _seen != null:
		_seen = _find_target()
	if _seen == null:
		_cooldown = 0.0
		return
	if Vojak.look(data).loaded != null:
		_loading = LOAD_TIME + maxf(_cooldown, -delta)
		_cooldown = 0.0
		return
	_cooldown = maxf(_cooldown, -delta)
	_attack(_seen)


func _in_reach(enemy: Enemy) -> bool:
	return enemy.alive and not enemy.covered and _can_hit(enemy) and position.distance_to(enemy.position) <= attack_range() * GameMap.TILE


func _attack(target: Enemy) -> void:
	_cooldown = data.cooldown + minf(_cooldown, 0.0)
	_since = 0.0
	var special := randf() < data.special_chance
	var hit := damage() * (data.special_damage if special else 1.0)
	Zvuk.play(_sound())
	if special and data.special_radius > 0.0 and data.projectile_speed <= 0.0:
		Zvuk.play("boom", -8.0)
	elif special and data.special_slow > 0.0:
		Zvuk.play("splat")
	if data.projectile_speed > 0.0:
		_shoot(target, hit, special)
	elif special and data.special_radius > 0.0:
		_smash = 0.35
		_smash_at = target.position - position
		Castice.in_battle("boulder", target.position, data.special_radius * GameMap.TILE * 0.6)
		_hit_around(target.position, hit)
	else:
		Castice.in_battle("hit", target.position, 0.8)
		target.take_damage(hit)
	if special:
		_shout(data.special_name)
	queue_redraw()


## Jaký zvuk dělá útok téhle jednotky.
func _sound() -> String:
	if data.projectile_speed <= 0.0:
		return "thud" if data.resource_path.get_file().get_basename() in ["club", "axe"] else "blade"
	match data.shot:
		"arrow", "bolt":
			return "bow"
		"boulder":
			return "catapult"
		"bullet":
			return "musket"
		"ball":
			return "cannon"
		"rocket":
			return "rocket"
	return "net" if data.volley_min > 1 else "throw"


func _shoot(target: Enemy, hit: float, special: bool) -> void:
	var near := _enemies_around(target.position, 1.2)
	var ahead := Vector2.from_angle(_angle)
	# Kámen vylétne od ruky, střela z ústí hlavně, kameny ze sítě zepředu.
	var mouth := ahead * (data.muzzle if data.muzzle > 0.0 else data.draw_size * 0.35)
	for i in _volley_size():
		var projectile: Projectile = PROJECTILE.instantiate()
		var aim: Enemy = target if i == 0 else near.pick_random()
		projectile.setup(aim, hit, data.projectile_speed * GameMap.TILE)
		projectile.kind = data.shot
		projectile.fire = data.shot in ["arrow", "bolt"] and Vylepseni.done.has("fire")
		projectile.splash = data.splash
		projectile.pierce = data.pierce
		projectile.reach = (attack_range() + 1.0) * GameMap.TILE
		if special:
			projectile.set_slow(data.special_slow, data.special_slow_time)
		# Kameny ze sítě pokryjí plochu: jeden doprostřed, ostatní dokola.
		if data.volley_min > 1 and data.splash > 0.0 and data.shot == "stone" and i > 0:
			projectile.scatter = Vector2.from_angle(i * 2.4 + _angle) * GameMap.TILE * 0.7
		# Kameny ze salvy neletí přesně přes sebe.
		projectile.position = position + mouth + (Vector2.ZERO if i == 0 else Vector2(randf_range(-18, 18), randf_range(-18, 18)))
		if data.shot == "rocket":
			# Rakety vylétají rychle po sobě a trochu se rozptýlí.
			projectile.delay = i * 0.07
			projectile.scatter = Vector2(randf_range(-16, 16), randf_range(-16, 16))
		projectile.z_index = 2
		get_parent().add_child(projectile)
	if data.smoke > 0.0:
		# Rakety kouří dozadu, hlavně dopředu.
		var side := -1.0 if data.shot == "rocket" else 1.0
		Castice.in_battle("gun", position + ahead * data.muzzle * side, data.smoke * 0.75, ahead * side)


func _volley_size() -> int:
	var roll := randf()
	for i in data.volley_chances.size():
		roll -= data.volley_chances[i]
		if roll < 0.0:
			return data.volley_min + i
	return data.volley_min


func _enemies_around(center: Vector2, tiles: float) -> Array:
	return Enemy.all.filter(func(enemy: Enemy) -> bool:
		return enemy.alive and not enemy.covered and center.distance_to(enemy.position) <= tiles * GameMap.TILE)


func _hit_around(center: Vector2, amount: float) -> void:
	for enemy: Enemy in _enemies_around(center, data.special_radius):
		if _can_hit(enemy):
			enemy.take_damage(amount)


## Na letící dosáhnou jen ti, kdo střílejí nebo házejí.
func _can_hit(enemy: Enemy) -> bool:
	return data.projectile_speed > 0.0 or not enemy.data.flying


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
	reach *= reach
	var shooter := data.projectile_speed > 0.0
	var best_flies := false
	for enemy in Enemy.all:
		if not enemy.alive or enemy.covered or not _can_hit(enemy) or position.distance_squared_to(enemy.position) > reach:
			continue
		# Nejdřív letci, teprve pak pozemní; mezi stejnými ten nejdál na cestě.
		var flies: bool = shooter and enemy.data.flying
		if best == null or (flies and not best_flies) or (flies == best_flies and enemy.travelled > best.travelled):
			best = enemy
			best_flies = flies
	return best


func _draw() -> void:
	if _change > 0.0:
		# Točící se paprsky a kruh pod proměňovanou jednotkou.
		var shine := sin(_change * PI)
		Fx.soft(self, Vector2.ZERO, 30.0 + 34.0 * shine, Color(1.0, 0.85, 0.3, 0.7 * shine))
		for i in 8:
			var way := Vector2.from_angle(i * TAU / 8.0 + _change * 5.0)
			Fx.line(self, way * 30.0, way * (36.0 + 30.0 * shine), Color(1.0, 0.92, 0.45, shine), 4.0)
		Fx.ring(self, Vector2.ZERO, 26.0 + (1.0 - _change) * 46.0, Color(1.0, 0.9, 0.4, _change))
	Vojak.draw(self, _old if _old != null else data, Vector2.ZERO, _angle, _since, _cooldown, _seen != null, _loading > 0.0, _fresh)
	# Zlaté „šipky" nahoru jako na uniformě = úroveň.
	for i in level - 1:
		var tip := Vector2(0, 24 + i * 8)
		var stripe := PackedVector2Array([tip + Vector2(-9, 7), tip, tip + Vector2(9, 7)])
		draw_polyline(stripe, Color(0.17, 0.11, 0.07), 6.0)
		draw_polyline(stripe, Color(1, 0.85, 0.1), 3.0)
	if _smash > 0.0:
		var t := 1.0 - _smash / 0.35
		Fx.ring(self, _smash_at, data.special_radius * GameMap.TILE * (0.5 + 0.5 * t), Color(1, 0.6, 0.1, 1.0 - t))
