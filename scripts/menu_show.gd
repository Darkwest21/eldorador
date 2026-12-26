extends Node2D
## Animace v pozadí menu: nepřátelé útočí ve vlnách a obránci se postupně vyvíjejí.
## Nic z toho nepatří do hry: nepřátelé i střely jsou jen na okrasu.

const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")
const Zem := preload("res://scripts/zem.gd")
const Animal := preload("res://scripts/animal.gd")
const Vojak := preload("res://scripts/vojak.gd")
const Fallen := preload("res://scripts/fallen.gd")
const Castice := preload("res://scripts/castice.gd")
const PROJECTILE := preload("res://scenes/projectile.tscn")
const WOLF := preload("res://data/enemies/wolf.tres")
const BOAR := preload("res://data/enemies/boar.tres")
const BEAR := preload("res://data/enemies/bear.tres")
const HIPPO := preload("res://data/enemies/hippo.tres")
const MAMMOTH := preload("res://data/enemies/mammoth.tres")
## Kolik ran v menu zvíře vydrží.
const TOUGH := {WOLF: 4.0, BOAR: 9.0, BEAR: 18.0, HIPPO: 26.0, MAMMOTH: 44.0}

const LEFT := 440.0
const ROUTE: Array[Vector2] = [Vector2(390, 256), Vector2(704, 256), Vector2(704, 480), Vector2(1024, 480), Vector2(1024, 288), Vector2(1210, 288)]
const HALF := 56.0
## Čtyři řady vývoje a kde stojí.
const SPOTS := [
	{"at": Vector2(578, 392), "line": ["stone", "sling", "bow", "crossbow", "musket"]},
	{"at": Vector2(864, 368), "line": ["club", "dagger", "sword", "knight"]},
	{"at": Vector2(892, 150), "line": ["net", "catapult_small", "catapult", "trebuchet", "cannon"]},
	{"at": Vector2(656, 618), "line": ["gastraphetes", "oxybeles", "balista", "rockets"]},
]
## Stromy, ať okraje nejsou prázdné (odzadu dopředu, aby se správně překrývaly).
const TREES := [Vector2(520, 110), Vector2(595, 146), Vector2(1210, 210), Vector2(1182, 500), Vector2(512, 580), Vector2(1240, 580),
	Vector2(1135, 640), Vector2(1010, 670), Vector2(1200, 690)]
const EVOLVE_EVERY := 6.0


class Fighter:
	var at: Vector2
	var line: Array
	var step := 0
	var evolve: float
	var cooldown: float
	var since := 99.0
	var angle: float
	var flash := 0.0
	var aims := false


class Beast:
	var data: EnemyData
	var at := ROUTE[0]
	var next := 1
	var angle := 0.0
	var hp: float
	var gone := 0.0
	var hurt := 0.0
	var side := randf_range(-30.0, 30.0)


class Shot:
	var node: Projectile
	var goal: Beast
	var to: Vector2
	var delay: float
	var scatter := Vector2.ZERO


var _units: Array[Fighter] = []
var _enemies: Array[Beast] = []
## Padlá zvířata a lebky, kreslí se pod živými.
var _bodies: Array[Dictionary] = []
var _shots: Array[Shot] = []
var _wave := 0
var _wave_wait := 0.5
var _wave_shown := 0.0
var _queue: Array = []
var _spawn_wait := 0.0
var _clock := 0.0
var _land: ArrayMesh
var _air: Node2D


func _ready() -> void:
	_land = _build_land()
	_air = Castice.new()
	add_child(_air)
	for i in SPOTS.size():
		var unit := Fighter.new()
		unit.at = SPOTS[i]["at"]
		unit.line = SPOTS[i]["line"].map(func(n: String) -> UnitData: return load("res://data/units/%s.tres" % n))
		unit.evolve = 3.5 + i * 1.5
		unit.cooldown = 1.0 + i * 0.3
		unit.angle = PI / 2.0 if unit.at.y < 360.0 else -PI / 2.0
		_units.append(unit)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	# Rychlost hry z nastavení se menu netýká.
	var dt := minf(delta / Engine.time_scale, 0.05)
	_clock += dt
	_spawn(dt)
	for enemy in _enemies:
		_move_enemy(enemy, dt)
	_enemies = _enemies.filter(func(e: Beast) -> bool: return e.hp > 0.0)
	for body in _bodies:
		if body["age"] < Fallen.THUD and body["age"] + dt >= Fallen.THUD:
			_air.burst("dust", body["at"], body["data"].radius / 14.0)
		body["age"] += dt
	_bodies = _bodies.filter(func(b: Dictionary) -> bool: return b["age"] < Fallen.TIME)
	for unit in _units:
		_run_unit(unit, dt)
	for shot in _shots:
		_move_shot(shot, dt)
	_shots = _shots.filter(func(s: Shot) -> bool: return s.node != null)
	queue_redraw()


func _spawn(dt: float) -> void:
	_wave_shown = maxf(_wave_shown - dt, 0.0)
	if _queue.is_empty():
		_wave_wait -= dt
		if _wave_wait <= 0.0:
			_wave += 1
			_wave_shown = 2.2
			_wave_wait = 3.5
			for i in 6 + (_wave % 3) * 3:
				_queue.append(WOLF)
			for i in (_wave % 4):
				_queue.insert(mini(3 + i * 3, _queue.size()), BOAR)
			# Každá druhá vlna přivede někoho velkého.
			if _wave % 2 == 0:
				_queue.append([BEAR, HIPPO, MAMMOTH][(_wave / 2 - 1) % 3])
		return
	_spawn_wait -= dt
	if _spawn_wait <= 0.0:
		_spawn_wait = 0.45
		var enemy := Beast.new()
		enemy.data = _queue.pop_front()
		enemy.hp = TOUGH[enemy.data]
		_enemies.append(enemy)


func _move_enemy(enemy: Beast, dt: float) -> void:
	var step := enemy.data.speed * 64.0 * dt
	var target := ROUTE[enemy.next] + Vector2(enemy.side, enemy.side) * 0.7
	enemy.angle = lerp_angle(enemy.angle, (target - enemy.at).angle(), minf(dt * 10.0, 1.0))
	enemy.at = enemy.at.move_toward(target, step)
	enemy.gone += step
	enemy.hurt = maxf(enemy.hurt - dt, 0.0)
	if enemy.at.is_equal_approx(target):
		enemy.next += 1
		if enemy.next >= ROUTE.size():
			enemy.hp = 0.0
			_air.burst("dust", enemy.at, 2.0)


func _hit(enemy: Beast, amount: float) -> void:
	if enemy.hp <= 0.0:
		return
	enemy.hp -= amount
	enemy.hurt = 0.15
	if enemy.hp <= 0.0:
		_bodies.append({"data": enemy.data, "at": enemy.at, "angle": enemy.angle, "age": 0.0})


func _hit_around(at: Vector2, radius: float, amount: float) -> void:
	for enemy in _enemies:
		if at.distance_to(enemy.at) <= radius:
			_hit(enemy, amount)


func _run_unit(unit: Fighter, dt: float) -> void:
	unit.since += dt
	unit.flash = maxf(unit.flash - dt, 0.0)
	unit.evolve -= dt
	if unit.evolve <= 0.0:
		unit.step = (unit.step + 1) % unit.line.size()
		# Na vrcholu řady zůstane déle, ať je vidět.
		unit.evolve = EVOLVE_EVERY * (2.0 if unit.step == unit.line.size() - 1 else 1.0)
		unit.flash = 1.2
		unit.since = 99.0
		unit.cooldown = 0.5
		_air.burst("gold", unit.at)
	var data: UnitData = unit.line[unit.step]
	var reach := data.attack_range * 64.0 + 20.0
	var best: Beast = null
	for enemy in _enemies:
		if enemy.at.x > LEFT + 20.0 and unit.at.distance_to(enemy.at) <= reach and (best == null or enemy.gone > best.gone):
			best = enemy
	unit.cooldown = maxf(unit.cooldown - dt, 0.0)
	unit.aims = best != null
	if best == null:
		return
	unit.angle = lerp_angle(unit.angle, (best.at - unit.at).angle(), minf(dt * 10.0, 1.0))
	if unit.cooldown > 0.0:
		return
	unit.cooldown = data.cooldown * 0.75
	unit.since = 0.0
	if data.projectile_speed <= 0.0:
		_air.burst("hit", best.at, 0.8)
		_hit_around(best.at, 60.0 if data.draw_size > 90.0 else 30.0, 2.0)
	else:
		_shoot(unit, data, best)


func _shoot(unit: Fighter, data: UnitData, best: Beast) -> void:
	var ahead := Vector2.from_angle(unit.angle)
	for i in maxi(data.volley_min, 1):
		var shot := Shot.new()
		shot.goal = best if i == 0 else _enemies.pick_random()
		shot.to = shot.goal.at
		shot.delay = i * 0.07
		if i > 0:
			shot.scatter = Vector2(randf_range(-18, 18), randf_range(-18, 18))
		# Pohyb řídí menu samo, střela se jen kreslí.
		shot.node = PROJECTILE.instantiate()
		shot.node.process_mode = Node.PROCESS_MODE_DISABLED
		shot.node.kind = data.shot
		shot.node.splash = data.splash
		shot.node.pierce = data.pierce
		shot.node._speed = data.projectile_speed * 64.0
		shot.node.position = unit.at + ahead * (data.muzzle if data.muzzle > 0.0 else data.draw_size * 0.35)
		shot.node.visible = false
		add_child(shot.node)
		_shots.append(shot)
	if data.smoke > 0.0:
		var side := -1.0 if data.shot == "rocket" else 1.0
		_air.burst("gun", unit.at + ahead * data.muzzle * side, data.smoke * 0.75, ahead * side)


func _move_shot(shot: Shot, dt: float) -> void:
	if shot.delay > 0.0:
		shot.delay -= dt
		return
	var node := shot.node
	node.visible = true
	if shot.goal.hp > 0.0:
		shot.to = shot.goal.at + shot.scatter
	if Projectile.TRAILS.has(node.kind):
		node.remember()
	node.fly(shot.to, dt)
	if not node.position.is_equal_approx(shot.to):
		return
	if node.splash > 0.0:
		_hit_around(shot.to, node.splash * 64.0, 1.0 if node.kind == "rocket" else 4.0)
	else:
		_hit_around(shot.to, 30.0 + node.pierce * 6.0, 2.0)
	node.burst(_air)
	node.queue_free()
	shot.node = null


# --- Kreslení ---

func _draw() -> void:
	draw_mesh(_land, Art.SHEET)
	draw_texture_rect(Art.named("camp"), Rect2(1170, 240, 96, 96), false)
	for body in _bodies:
		Fallen.paint(self, body["data"], body["at"], body["angle"], body["age"])
	for enemy in _enemies:
		Animal.draw(self, enemy.data, enemy.at, enemy.angle, enemy.gone, enemy.hurt)
		Animal.bar(self, enemy.data, enemy.at, enemy.hp / float(TOUGH[enemy.data]))
	for unit in _units:
		Vojak.draw(self, unit.line[unit.step], unit.at, unit.angle, unit.since, unit.cooldown, unit.aims, false, (unit.flash - 0.7) / 0.5)
	for i in TREES.size():
		var at: Vector2 = TREES[i]
		draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(sin(_clock * 1.2 + at.x * 0.01) * 0.018, 1), at))
		draw_texture_rect(Art.named("tree" if i % 2 == 0 else "tree2"), Rect2(-60, -96, 120, 120), false)
	draw_set_transform(Vector2.ZERO)
	for unit in _units:
		if unit.flash > 0.0:
			# Nahoře jsou tipy, jméno horní jednotky je pak pod ní.
			var up := -46.0 - 20.0 * (1.0 - unit.flash / 1.2)
			if Settings.tips and unit.at.y < 200.0:
				up = 66.0
			_text(unit.line[unit.step].display_name, unit.at + Vector2(0, up), 26, Color(1, 0.9, 0.45, minf(unit.flash * 2.0, 1.0)))
	if _wave_shown > 0.0:
		_text("Vlna %d" % _wave, Vector2(1140, 140 if Settings.tips else 90), 40, Color(1, 0.85, 0.35, minf(_wave_shown, 1.0)))


## Tráva a údolí se nemění, proto jedna síť.
func _build_land() -> ArrayMesh:
	var zem := Zem.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var blots: Array = []
	for i in 34:
		var size := rng.randf_range(120, 300)
		blots.append([Vector2(rng.randf_range(LEFT, 1280), rng.randf_range(0, 720)), Vector2(size, size * 0.7),
			Color(0.42, 0.62, 0.3, 0.3) if i % 2 == 0 else Color(0.18, 0.36, 0.16, 0.3)])
	zem.cover(Rect2(LEFT, 0, 1280 - LEFT, 720), Color(0.3, 0.5, 0.25), blots)
	var valley: Array[Rect2] = []
	for i in ROUTE.size() - 1:
		valley.append(Rect2(ROUTE[i], Vector2.ZERO).expand(ROUTE[i + 1]).grow(HALF))
	for rect in valley:
		zem.box(rect.grow(5.0), Color(0.5, 0.39, 0.24))
	for rect in valley:
		zem.box(rect, Color(0.72, 0.6, 0.4))
	for i in 150:
		var at := Vector2(rng.randf_range(LEFT, 1276), rng.randf_range(8, 714))
		var inside := valley.any(func(r: Rect2) -> bool: return r.has_point(at))
		if inside:
			zem.put("fx_pebble%d" % (i % 2), at, Vector2(10, 8))
		elif not valley.any(func(r: Rect2) -> bool: return r.grow(14.0).has_point(at)):
			var size := rng.randf_range(15, 23)
			zem.put("fx_tuft%d" % (i % 3), at, Vector2(size, size * 0.76), Color.WHITE, i % 4 < 2)
			if i % 6 == 0 and not valley.any(func(r: Rect2) -> bool: return r.grow(16.0).has_point(at + Vector2(16, 4))):
				zem.put("fx_flower%d" % (i % 3), at + Vector2(16, 4), Vector2(15, 14))
	return zem.mesh()


func _text(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var at := center - Vector2(150, 0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 300, font_size, 8, Color(0.1, 0.07, 0.04, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 300, font_size, color)
