extends Node2D
## Animace v pozadí menu: nepřátelé útočí ve vlnách a obránci se postupně vyvíjejí.
## Nic z toho nepatří do hry: nepřátelé i střely jsou jen na okrasu (bez skupin a poškození ve hře).

const Art := preload("res://scripts/art.gd")
const Animal := preload("res://scripts/animal.gd")
const Fallen := preload("res://scripts/fallen.gd")
const Smoke := preload("res://scripts/smoke.gd")
const Impact := preload("res://scripts/impact.gd")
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
const EVOLVE_EVERY := 6.0

var _units: Array[Dictionary] = []
var _enemies: Array[Dictionary] = []
## Padlá zvířata a lebky, kreslí se pod živými.
var _bodies: Array[Dictionary] = []
var _shots: Array[Dictionary] = []
var _wave := 0
var _wave_wait := 0.5
var _wave_shown := 0.0
var _queue: Array = []
var _spawn_wait := 0.0


func _ready() -> void:
	for i in SPOTS.size():
		var spot: Dictionary = SPOTS[i]
		var line: Array = spot["line"].map(func(n: String) -> UnitData: return load("res://data/units/%s.tres" % n))
		_units.append({"at": spot["at"], "line": line, "step": 0, "evolve": 3.5 + i * 1.5, "cooldown": 1.0 + i * 0.3,
			"angle": PI / 2.0 if spot["at"].y < 360.0 else -PI / 2.0, "thrown": 0.0, "swing": 0.0, "flash": 0.0})


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	# Rychlost hry z nastavení se menu netýká.
	var dt := minf(delta / Engine.time_scale, 0.05)
	_spawn(dt)
	_move_enemies(dt)
	for body in _bodies:
		body["age"] += dt
	_bodies = _bodies.filter(func(b: Dictionary) -> bool: return b["age"] < Fallen.TIME)
	for unit in _units:
		_run_unit(unit, dt)
	_move_shots(dt)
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
		var data: EnemyData = _queue.pop_front()
		var hp: float = TOUGH[data]
		_enemies.append({"data": data, "at": ROUTE[0], "next": 1, "angle": 0.0, "hp": hp, "max": hp, "gone": 0.0, "hurt": 0.0,
			"side": randf_range(-30.0, 30.0)})


func _move_enemies(dt: float) -> void:
	for enemy in _enemies:
		var step: float = enemy["data"].speed * 64.0 * dt
		var at: Vector2 = enemy["at"]
		var target: Vector2 = ROUTE[enemy["next"]] + Vector2(enemy["side"], enemy["side"]) * 0.7
		enemy["angle"] = lerp_angle(enemy["angle"], (target - at).angle(), minf(dt * 10.0, 1.0))
		enemy["at"] = at.move_toward(target, step)
		enemy["gone"] += step
		enemy["hurt"] = maxf(enemy["hurt"] - dt, 0.0)
		if enemy["at"].is_equal_approx(target):
			enemy["next"] += 1
			if enemy["next"] >= ROUTE.size():
				enemy["hp"] = 0.0
				_puff(enemy["at"])
	_enemies = _enemies.filter(func(e: Dictionary) -> bool: return e["hp"] > 0.0)


func _hit(enemy: Dictionary, amount: float) -> void:
	if enemy["hp"] <= 0.0:
		return
	enemy["hp"] -= amount
	enemy["hurt"] = 0.15
	if enemy["hp"] <= 0.0:
		_bodies.append({"data": enemy["data"], "at": enemy["at"], "angle": enemy["angle"], "age": 0.0})


func _hit_around(at: Vector2, radius: float, amount: float) -> void:
	for enemy in _enemies:
		if at.distance_to(enemy["at"]) <= radius:
			_hit(enemy, amount)


func _puff(at: Vector2) -> void:
	var dust := Impact.new()
	dust.position = at
	dust.radius = 24.0
	add_child(dust)


func _run_unit(unit: Dictionary, dt: float) -> void:
	for key in ["thrown", "swing", "flash"]:
		unit[key] = maxf(unit[key] - dt, 0.0)
	unit["evolve"] -= dt
	if unit["evolve"] <= 0.0:
		unit["step"] = (unit["step"] + 1) % unit["line"].size()
		var last: bool = unit["step"] == unit["line"].size() - 1
		# Na vrcholu řady zůstane déle, ať je vidět.
		unit["evolve"] = EVOLVE_EVERY * (2.0 if last else 1.0)
		unit["flash"] = 1.2
		unit["thrown"] = 0.0
		unit["cooldown"] = 0.5
	var data: UnitData = unit["line"][unit["step"]]
	var at: Vector2 = unit["at"]
	var reach := data.attack_range * 64.0 + 20.0
	var best: Variant = null
	for enemy in _enemies:
		if enemy["at"].x > LEFT + 20.0 and at.distance_to(enemy["at"]) <= reach and (best == null or enemy["gone"] > best["gone"]):
			best = enemy
	unit["cooldown"] = maxf(unit["cooldown"] - dt, 0.0)
	if best == null:
		return
	unit["angle"] = lerp_angle(unit["angle"], (best["at"] - at).angle(), minf(dt * 10.0, 1.0))
	if unit["cooldown"] > 0.0:
		return
	unit["cooldown"] = data.cooldown * 0.75
	if data.projectile_speed <= 0.0:
		unit["swing"] = 0.18
		_hit_around(best["at"], 60.0 if data.draw_size > 90.0 else 30.0, 2.0)
		return
	unit["thrown"] = 0.6 if data.splash >= 0.7 or data.smoke > 0.0 else 0.3
	var aim := Vector2.from_angle(unit["angle"])
	for i in maxi(data.volley_min, 1):
		var node: Projectile = PROJECTILE.instantiate()
		# Pohyb řídí menu samo, skript střely jen kreslí.
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.kind = data.shot
		node.splash = data.splash
		node.position = at + aim * (data.muzzle if data.muzzle > 0.0 else 16.0)
		node.visible = false
		add_child(node)
		var goal: Dictionary = best if i == 0 else _enemies.pick_random()
		_shots.append({"node": node, "enemy": goal, "to": goal["at"], "delay": i * 0.07,
			"speed": data.projectile_speed * 64.0, "splash": data.splash * 64.0, "pierce": data.pierce,
			"scatter": Vector2(randf_range(-18, 18), randf_range(-18, 18)) if i > 0 else Vector2.ZERO})
	if data.smoke > 0.0:
		var side := -1.0 if data.shot == "rocket" else 1.0
		var cloud := Smoke.new()
		cloud.position = at + aim * data.muzzle * side
		cloud.direction = aim * side
		cloud.strength = data.smoke
		add_child(cloud)


func _move_shots(dt: float) -> void:
	for shot in _shots:
		if shot["delay"] > 0.0:
			shot["delay"] -= dt
			continue
		var node: Projectile = shot["node"]
		node.visible = true
		if shot["enemy"]["hp"] > 0.0:
			shot["to"] = shot["enemy"]["at"] + shot["scatter"]
		var to: Vector2 = shot["to"]
		if node._total <= 0.0:
			node._total = maxf(node.position.distance_to(to), 1.0)
		node._aim = to
		if node.kind in ["rocket", "ball", "bullet"]:
			node._trail.append(node.position)
			if node._trail.size() > (9 if node.kind == "rocket" else 5):
				node._trail.remove_at(0)
		node.rotation = node.position.angle_to_point(to)
		node.position = node.position.move_toward(to, shot["speed"] * dt)
		node.queue_redraw()
		if not node.position.is_equal_approx(to):
			continue
		if shot["splash"] > 0.0:
			_hit_around(to, shot["splash"], 1.0 if node.kind == "rocket" else 4.0)
			if shot["splash"] >= 44.0 or node.kind == "rocket":
				var boom := Impact.new()
				boom.position = to
				boom.radius = shot["splash"]
				boom.fire = node.kind == "ball" or node.kind == "rocket"
				add_child(boom)
		else:
			_hit_around(to, 30.0 + shot["pierce"] * 6.0, 2.0)
		node.queue_free()
		shot["node"] = null
	_shots = _shots.filter(func(s: Dictionary) -> bool: return s["node"] != null)


func _draw() -> void:
	_draw_land()
	for body in _bodies:
		Fallen.paint(self, body["data"], body["at"], body["angle"], body["age"])
	for enemy in _enemies:
		_draw_enemy(enemy)
	for unit in _units:
		_draw_unit(unit)
	if _wave_shown > 0.0:
		_text("Vlna %d" % _wave, Vector2(1140, 90), 40, Color(1, 0.85, 0.35, minf(_wave_shown, 1.0)))


func _draw_land() -> void:
	draw_rect(Rect2(LEFT - 40, 0, 1320 - LEFT, 720), Color(0.3, 0.5, 0.25))
	for i in 70:
		var spot := Vector2(LEFT + float((i * 137) % 830), float((i * 89 + 31) % 710))
		for blade in [-5, 0, 5]:
			draw_line(spot, spot + Vector2(blade, -8), Color(0.22, 0.4, 0.18), 2.0)
	for pass_i in 2:
		var width := HALF * 2.0 + (10.0 if pass_i == 0 else 0.0)
		var color := Color(0.5, 0.39, 0.24) if pass_i == 0 else Color(0.72, 0.6, 0.4)
		for i in ROUTE.size() - 1:
			var a := ROUTE[i]
			var b := ROUTE[i + 1]
			var box := Rect2(a, Vector2.ZERO).expand(b)
			draw_rect(box.grow(width / 2.0), color)
	for i in 46:
		var part := i % (ROUTE.size() - 1)
		var spot := ROUTE[part].lerp(ROUTE[part + 1], float((i * 37) % 100) / 100.0)
		draw_circle(spot + Vector2((i * 53) % 80 - 40, (i * 29) % 80 - 40), 2.5 + i % 2, Color(0.55, 0.45, 0.3))
	draw_texture_rect(preload("res://art/camp.svg"), Rect2(1170, 240, 96, 96), false)
	# Stromy, ať okraje nejsou prázdné (odzadu dopředu, aby se správně překrývaly).
	var trees := [preload("res://art/tree.svg"), preload("res://art/tree2.svg")]
	var spots := [Vector2(470, 30), Vector2(545, 66), Vector2(1160, 130), Vector2(462, 500),
		Vector2(1132, 420), Vector2(1190, 500), Vector2(1085, 560), Vector2(960, 590), Vector2(1150, 610)]
	for i in spots.size():
		draw_texture_rect(trees[i % 2], Rect2(spots[i], Vector2(100, 100)), false)


func _draw_enemy(enemy: Dictionary) -> void:
	var data: EnemyData = enemy["data"]
	var at: Vector2 = enemy["at"]
	Animal.draw(self, data, at, enemy["angle"], enemy["gone"], enemy["hurt"])
	if enemy["hp"] < enemy["max"]:
		var top: Vector2 = at + Vector2(-data.radius, -data.radius * 1.45 - 6.0)
		draw_rect(Rect2(top, Vector2(data.radius * 2.0, 4)), Color(0.2, 0, 0))
		draw_rect(Rect2(top, Vector2(data.radius * 2.0 * enemy["hp"] / enemy["max"], 4)), Color(0.2, 0.9, 0.2))


func _draw_unit(unit: Dictionary) -> void:
	var data: UnitData = unit["line"][unit["step"]]
	var at: Vector2 = unit["at"]
	var file := data.resource_path.get_file().get_basename()
	var flash: float = unit["flash"]
	if flash > 0.0:
		# Záře a kruh při vývoji.
		var t := 1.0 - flash / 1.2
		draw_circle(at, 30.0 + 50.0 * t, Color(1.0, 0.85, 0.3, 0.45 * (1.0 - t)))
		draw_arc(at, 24.0 + 70.0 * t, 0.0, TAU, 48, Color(1.0, 0.9, 0.5, 1.0 - t), 5.0, true)
	if data.draw_size <= 80.0:
		draw_circle(at + Vector2(3, 6), 20.0, Color(0, 0, 0, 0.22))
	var thrown: bool = unit["thrown"] > 0.0
	var texture := Art.named(file + "_throw") if thrown else null
	if texture == null:
		texture = Art.of(data)
	var shade: Texture2D = Art.named(file + "_throw_shadow") if thrown else null
	if shade == null:
		shade = Art.named(file + "_shadow")
	# Po vývoji jednotka krátce "vyskočí".
	var scale_by := 1.0 + 0.25 * sin(PI * clampf((flash - 0.7) / 0.5, 0.0, 1.0))
	var rect := Rect2(Vector2.ONE * -data.draw_size / 2.0, Vector2.ONE * data.draw_size)
	if shade != null:
		draw_set_transform(at + Vector2(10, 14), unit["angle"], Vector2.ONE * scale_by)
		draw_texture_rect(shade, rect, false)
	var lunge := Vector2.from_angle(unit["angle"]) * (10.0 if unit["swing"] > 0.0 else 0.0)
	draw_set_transform(at + lunge, unit["angle"], Vector2.ONE * scale_by)
	draw_texture_rect(texture, rect, false)
	draw_set_transform(Vector2.ZERO)
	if unit["swing"] > 0.0:
		draw_arc(at, 52.0, unit["angle"] - 0.7, unit["angle"] + 0.7, 16, Color(1, 1, 1, 0.7), 5.0, true)
	if flash > 0.0:
		_text(data.display_name, at + Vector2(0, -46.0 - 20.0 * (1.0 - flash / 1.2)), 26, Color(1, 0.9, 0.45, minf(flash * 2.0, 1.0)))


func _text(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var at := center - Vector2(150, 0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 300, font_size, 8, Color(0.1, 0.07, 0.04, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 300, font_size, color)
