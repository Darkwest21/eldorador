extends Node2D
## Prohra: smečka přiběhne k táboru, rve stan na kusy a roztahá ho po okolí.

## Animace doběhla, může se ukázat konec hry.
signal finished

const Art := preload("res://scripts/art.gd")
const Animal := preload("res://scripts/animal.gd")
const Fx := preload("res://scripts/fx.gd")
const Castice := preload("res://scripts/castice.gd")
const Zvuk := preload("res://scripts/zvuk.gd")
const LENGTH := 6.0
const HIDE := [Color(0.82, 0.64, 0.42), Color(0.7, 0.51, 0.31), Color(0.9, 0.76, 0.54)]
const WOOD := Color(0.55, 0.37, 0.2)
const DARK := Color(0.17, 0.11, 0.07)
## Kdo, odkud (úhel kolem stanu ve stupních), jak blízko, kdy vyběhne a kdy doběhne.
const PACK := [
	["wolf", 196.0, 52.0, 0.0, 1.45], ["wolf", 135.0, 54.0, 0.25, 1.75], ["wolf", 232.0, 54.0, 0.45, 1.95],
	["boar", 102.0, 58.0, 0.7, 2.25], ["boar", 262.0, 62.0, 0.9, 2.45], ["bear", 168.0, 72.0, 1.1, 2.9],
]

var map: Node2D
var at := Vector2.ZERO
var time := 0.0
var _pack: Array = []
var _pieces: Array = []
var _bits: Array = []
var _claws: Array = []
var _shake := 0.0
var _torn := false
var _smashed := false
var _done := false


func start(where: Node2D) -> void:
	map = where
	at = map.camp.get_center()
	z_index = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	map.add_child(self)
	for i in PACK.size():
		var spec: Array = PACK[i]
		var way := Vector2.from_angle(deg_to_rad(spec[1]))
		var from := at + Vector2(-560.0 - i * 25.0, way.y * 190.0)
		_pack.append({"data": load("res://data/enemies/%s.tres" % spec[0]), "from": from, "goal": at + way * float(spec[2]),
			"leave": spec[3], "arrive": spec[4], "pos": from, "angle": 0.0, "walked": 0.0, "phase": i * 1.7, "bite": 0, "carries": null})
	_cut_tent()


## Stan rozstříhaný na dílky: každý drží svůj kousek obrázku.
func _cut_tent() -> void:
	var size: Vector2 = map.camp.size
	var rim: Array = []
	for i in 8:
		var turn := TAU * (i + 0.5) / 8.0
		rim.append(Vector2.from_angle(turn) * size.x * 0.72)
	for i in 8:
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % 8]
		var mid_a := a * randf_range(0.4, 0.62)
		var mid_b := b * randf_range(0.4, 0.62)
		for shape: PackedVector2Array in [PackedVector2Array([Vector2.ZERO, mid_a, mid_b]), PackedVector2Array([mid_a, a, b, mid_b])]:
			var middle := Vector2.ZERO
			for point in shape:
				middle += point / shape.size()
			var local := PackedVector2Array()
			for point in shape:
				local.append(point - middle)
			_pieces.append({"shape": local, "home": middle, "pos": at + middle, "turn": 0.0, "spin": 0.0, "speed": Vector2.ZERO, "height": 0.0, "rise": 0.0, "free": false, "holder": -1})
	# Od kraje ke středu: nejdřív se rvou cípy.
	_pieces.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["home"].length() > q["home"].length())


func _process(delta: float) -> void:
	if map == null:
		return
	time += delta
	# Obraz se pomalu přiblíží k táboru.
	var near := lerpf(1.0, 1.65, smoothstep(0.0, 1.8, time))
	# Bojiště leží mezi lištami (y 72 až 648).
	var top := Vector2(0, 72)
	var room := Vector2(1280, 576) * (1.0 - near)
	map.scale = Vector2(near, near)
	map.position = (Vector2(640, 360) - at * near).clamp(top + room, top)
	_shake = maxf(_shake - delta * 4.0, 0.0)
	for i in _pack.size():
		_move(i, delta)
	for piece: Dictionary in _pieces:
		if not piece["free"]:
			continue
		if piece["holder"] >= 0:
			var owner_: Dictionary = _pack[piece["holder"]]
			var mouth: Vector2 = owner_["pos"] + Vector2.from_angle(owner_["angle"]) * owner_["data"].radius * 1.5
			piece["pos"] = piece["pos"].lerp(mouth, minf(delta * 14.0, 1.0))
			piece["turn"] += sin(time * 19.0 + owner_["phase"]) * delta * 6.0
		else:
			_fall(piece, delta)
	for bit: Dictionary in _bits:
		_fall(bit, delta)
		bit["age"] += delta
	for claw: Dictionary in _claws:
		claw["age"] += delta
	_claws = _claws.filter(func(c: Dictionary) -> bool: return c["age"] < 0.3)
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b["age"] < b["life"])
	if not _smashed and time >= 4.1:
		_smash()
	if not _done and time >= LENGTH:
		_done = true
		finished.emit()
	queue_redraw()


## Kus letí obloukem, dopadne, chvíli klouže a zůstane ležet.
func _fall(item: Dictionary, delta: float) -> void:
	item["rise"] -= 620.0 * delta
	item["height"] += item["rise"] * delta
	if item["height"] <= 0.0:
		item["height"] = 0.0
		item["rise"] = -item["rise"] * 0.25 if item["rise"] < -90.0 else 0.0
		item["speed"] *= maxf(1.0 - delta * 7.0, 0.0)
		item["spin"] *= maxf(1.0 - delta * 7.0, 0.0)
	item["pos"] += item["speed"] * delta
	item["turn"] += item["spin"] * delta


func _move(i: int, delta: float) -> void:
	var a: Dictionary = _pack[i]
	var before: Vector2 = a["pos"]
	var goal: Vector2 = a["goal"]
	var face := (at - before).angle()
	var walk := 0.0
	if time < a["leave"]:
		return
	if time < a["arrive"]:
		# Trysk k táboru, na konci skok.
		var t: float = (time - a["leave"]) / (a["arrive"] - a["leave"])
		a["pos"] = (a["from"] as Vector2).lerp(goal, t * t * (3.0 - 2.0 * t))
		face = (goal - (a["from"] as Vector2)).angle()
		walk = before.distance_to(a["pos"])
	elif time < 4.6 and a["carries"] == null:
		# Rve: výpad dovnitř, škubnutí hlavou, ustoupí a znovu.
		var cycle := fposmod((time - a["arrive"]) * 1.9 + 0.15, 1.0)
		var lunge := sin(minf(cycle / 0.45, 1.0) * PI) * 22.0
		a["pos"] = goal + (at - goal).normalized() * lunge
		face += sin(time * 23.0 + a["phase"]) * (0.28 if cycle > 0.2 and cycle < 0.7 else 0.05)
		walk = delta * 90.0
		var bites := int((time - a["arrive"]) * 1.9 + 0.15 - 0.22) + 1
		if bites > a["bite"]:
			a["bite"] = bites
			_bite(i)
	else:
		# Odtahuje kořist pryč, ostatní krouží kolem trosek.
		var away := (goal - at).normalized()
		var target := goal + away * (70.0 if a["carries"] != null else 26.0)
		target.x = minf(target.x, 1260.0)
		a["pos"] = before.move_toward(target, delta * (60.0 if a["carries"] != null else 38.0))
		walk = before.distance_to(a["pos"])
		if a["carries"] != null:
			face = (at - a["pos"]).angle() + sin(time * 17.0 + a["phase"]) * 0.22
		else:
			face += sin(time * 4.0 + a["phase"]) * 0.3
	a["walked"] += walk
	a["angle"] = lerp_angle(a["angle"], face, minf(delta * 12.0, 1.0))


func _bite(i: int) -> void:
	var a: Dictionary = _pack[i]
	var from: Vector2 = a["goal"]
	var out := (from - at).normalized()
	_shake = 1.0
	Zvuk.play("rip")
	if a["bite"] == 1:
		Zvuk.play("growl")
	_claws.append({"pos": at + out * 20.0 + Vector2(randf_range(-14, 14), randf_range(-14, 14)), "turn": out.angle() + 1.3, "age": 0.0, "size": a["data"].radius})
	_scatter(at + out * 26.0, out, 5)
	Castice.in_battle("dust", at + out * 40.0, 1.3)
	# Utrhne nejbližší díl stanu.
	var best: Variant = null
	for piece: Dictionary in _pieces:
		if not piece["free"] and (best == null or piece["home"].dot(out) > best["home"].dot(out)):
			best = piece
	if best == null:
		return
	_torn = true
	best["free"] = true
	if a["bite"] >= 2 and a["carries"] == null and i % 2 == 0:
		best["holder"] = i
		a["carries"] = best
		return
	var way := out.rotated(randf_range(-0.8, 0.8))
	best["speed"] = way * randf_range(60.0, 190.0)
	best["speed"].x = minf(best["speed"].x, 30.0)
	best["rise"] = randf_range(120.0, 260.0)
	best["spin"] = randf_range(-9.0, 9.0)


func _scatter(from: Vector2, out: Vector2, count: int) -> void:
	for k in count:
		var way := out.rotated(randf_range(-1.3, 1.3))
		var speed := way * randf_range(40.0, 210.0)
		speed.x = minf(speed.x, 40.0)
		_bits.append({"pos": from, "speed": speed, "height": 8.0, "rise": randf_range(90.0, 300.0), "turn": randf() * TAU, "spin": randf_range(-11.0, 11.0),
			"age": 0.0, "life": 30.0, "wood": k % 3 == 0, "size": randf_range(3.0, 7.0), "color": HIDE[randi() % HIDE.size()]})


## Medvěd dorazí: zbytek stanu se rozletí a z prostředka vylétnou tyče.
func _smash() -> void:
	_smashed = true
	_torn = true
	_shake = 2.0
	Zvuk.play("smash")
	for piece: Dictionary in _pieces:
		if piece["free"]:
			continue
		piece["free"] = true
		var way := Vector2.from_angle(randf() * TAU)
		piece["speed"] = way * randf_range(70.0, 220.0)
		piece["speed"].x = minf(piece["speed"].x, 40.0)
		piece["rise"] = randf_range(180.0, 380.0)
		piece["spin"] = randf_range(-12.0, 12.0)
	_scatter(at, Vector2.LEFT, 14)
	for k in 9:
		var way := Vector2.from_angle(TAU * k / 9.0 + randf_range(-0.2, 0.2))
		_bits.append({"pos": at, "speed": way * Vector2(60, 150).x * randf_range(0.6, 1.8), "height": 14.0, "rise": randf_range(160.0, 340.0),
			"turn": randf() * TAU, "spin": randf_range(-8.0, 8.0), "age": 0.0, "life": 30.0, "wood": true, "size": 14.0, "color": WOOD})
	for k in 6:
		Castice.in_battle("dust", at + Vector2.from_angle(TAU * k / 6.0) * 30.0, 2.4)


func _draw() -> void:
	if map == null:
		return
	var ground := clampf((time - 1.9) / 2.2, 0.0, 1.0)
	# Udusaná zem pod táborem.
	Fx.soft(self, at, 30.0 + 55.0 * ground, Color(0.22, 0.14, 0.08, 0.6 * ground))
	var shake := Vector2(sin(time * 55.0) * 5.0, cos(time * 47.0) * 2.0) * _shake
	for piece: Dictionary in _pieces:
		if piece["free"] and piece["holder"] < 0:
			_draw_piece(piece, piece["pos"])
		elif not piece["free"] and _torn:
			_draw_piece(piece, at + piece["home"] + shake)
	if not _torn:
		draw_texture_rect(Art.named("camp"), Rect2(map.camp.position + shake, map.camp.size), false)
	for bit: Dictionary in _bits:
		_draw_bit(bit)
	var order := _pack.duplicate()
	order.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["pos"].y < q["pos"].y)
	for a: Dictionary in order:
		if time >= a["leave"]:
			Animal.draw(self, a["data"], a["pos"], a["angle"], a["walked"], 0.0)
	for piece: Dictionary in _pieces:
		if piece["holder"] >= 0:
			_draw_piece(piece, piece["pos"])
	# Šrámy od drápů.
	for claw: Dictionary in _claws:
		var fade: float = 1.0 - claw["age"] / 0.3
		var along := Vector2.from_angle(claw["turn"])
		var across := along.orthogonal() * 8.0
		for k in [-1, 0, 1]:
			var mid: Vector2 = claw["pos"] + across * k
			var reach: float = claw["size"] * 1.1 * minf(claw["age"] / 0.1, 1.0)
			draw_line(mid - along * reach, mid + along * reach, Color(DARK, fade * 0.8), 6.0)
			draw_line(mid - along * reach, mid + along * reach, Color(1, 0.96, 0.85, fade), 3.0)


func _draw_piece(piece: Dictionary, where: Vector2) -> void:
	var up := Vector2(0, -piece["height"] * 0.55)
	var size: Vector2 = map.camp.size
	var file: Array = Art.Listy.MAP["camp"]
	var sheet := Vector2(Art.SHEET.get_size())
	var world := PackedVector2Array()
	var uvs := PackedVector2Array()
	for point: Vector2 in piece["shape"]:
		world.append(where + up + point.rotated(piece["turn"]))
		# Kde v listu leží tenhle roh stanu (list má oříznuté průhledné okraje).
		var pixel: Vector2 = ((point + piece["home"]) / size + Vector2(0.5, 0.5)) * Vector2(file[6], file[7]) - Vector2(file[4], file[5])
		pixel = pixel.clamp(Vector2.ZERO, Vector2(file[2], file[3]))
		uvs.append((Vector2(file[0], file[1]) + pixel) / sheet)
	if piece["height"] > 1.0:
		var shadow := PackedVector2Array()
		for point: Vector2 in piece["shape"]:
			shadow.append(where + Vector2(3, 5) + point.rotated(piece["turn"]))
		if not Geometry2D.triangulate_polygon(shadow).is_empty():
			draw_colored_polygon(shadow, Color(0, 0, 0, 0.2))
	if not Geometry2D.triangulate_polygon(world).is_empty():
		draw_colored_polygon(world, Color.WHITE, uvs, Art.SHEET)
	if piece["free"]:
		world.append(world[0])
		draw_polyline(world, DARK, 2.0)


func _draw_bit(bit: Dictionary) -> void:
	var size: float = bit["size"]
	draw_set_transform(bit["pos"] + Vector2(0, -bit["height"] * 0.55), bit["turn"])
	if bit["wood"]:
		draw_line(Vector2(-size * 1.4, 0), Vector2(size * 1.4, 0), DARK, size * 0.45 + 2.5)
		draw_line(Vector2(-size * 1.4, 0), Vector2(size * 1.4, 0), WOOD, size * 0.45)
	else:
		var shape := PackedVector2Array([Vector2(-size, -size * 0.7), Vector2(size * 1.1, -size * 0.3), Vector2(size * 0.2, size), Vector2(-size * 0.4, size * 0.2)])
		draw_colored_polygon(shape, bit["color"])
		shape.append(shape[0])
		draw_polyline(shape, DARK, 1.6)
	draw_set_transform(Vector2.ZERO)
