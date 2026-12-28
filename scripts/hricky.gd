extends Node2D
## Hříčky na ťukání, když hráč čeká: jablko ze stromu, červík pod kamenem, obří ryba v jezeře,
## balvan z hory. Na hru nemají žádný vliv.

const Fx := preload("res://scripts/fx.gd")
const Mapy := preload("res://scripts/mapy.gd")
const Zvuk := preload("res://scripts/zvuk.gd")

const TREE_TAPS := 3
const ROCK_TAPS := 5
const LAKE_TAPS := 20
const MOUNTAIN_TAPS := 5
const TREES := ["tree", "tree2"]
const ROCKS := ["rock", "redrock"]
const LONG := {"shake": 0.45, "apple": 4.0, "leaves": 1.0, "worm": 4.2, "ripple": 0.9, "fish": 3.0, "dust": 0.6, "boulder": 3.2}
const LINE := Color(0.14, 0.1, 0.07)

var map: GameMap
var _taps: Dictionary = {}
var _acts: Array[Dictionary] = []
var _board := ""


func tap(cell: Vector2i, at: Vector2) -> void:
	_check_board()
	if map.obstacles.has(cell):
		if map.digging.has(cell) or _busy(str(cell)):
			return
		if map.obstacles[cell] in TREES:
			_tree(cell)
		elif map.obstacles[cell] in ROCKS:
			_rock(cell)
		return
	if _lake().has(cell):
		_water(at)
		return
	var decor: Array = map.info.get("decor", [])
	for i in decor.size():
		var item: Array = decor[i]
		if item[0] != "mountain":
			continue
		var size := float(item[3])
		var box := Rect2(Vector2(item[1], item[2]) * GameMap.TILE - Vector2(size, size) / 2.0, Vector2(size, size))
		if box.has_point(at):
			_mountain(i, box)
			return


## Nová nebo jiná mapa: všechno od začátku.
func _check_board() -> void:
	var now := "%s:%d" % [map.id, map.variant]
	if now == _board:
		return
	_board = now
	_taps.clear()
	_acts.clear()
	map.tucked.clear()
	queue_redraw()


func _count(key: Variant, needed: int) -> bool:
	_taps[key] = int(_taps.get(key, 0)) + 1
	if _taps[key] < needed:
		return false
	_taps[key] = 0
	return true


func _busy(where: String) -> bool:
	return _acts.any(func(a: Dictionary) -> bool: return a["kind"] in ["worm", "fish", "boulder"] and a["where"] == where)


func _add(kind: String, data: Dictionary) -> void:
	data["kind"] = kind
	data["t"] = 0.0
	if not data.has("where"):
		data["where"] = ""
	_acts.append(data)
	queue_redraw()


func _tree(cell: Vector2i) -> void:
	var box: Rect2 = map.obstacle_picture(cell)[1]
	var crown := box.get_center() - Vector2(0, box.size.y * 0.12)
	_add("shake", {"cell": cell, "lean": 0.09})
	_add("leaves", {"at": crown, "wide": box.size.x * 0.35})
	Zvuk.play("rustle")
	if _count(cell, TREE_TAPS):
		var side := randf_range(-0.22, 0.22) * box.size.x
		_add("apple", {"from": crown + Vector2(side, 0), "ground": box.end.y - box.size.y * 0.1})
		Zvuk.play("apple")


func _rock(cell: Vector2i) -> void:
	var box: Rect2 = map.obstacle_picture(cell)[1]
	if _count(cell, ROCK_TAPS):
		_acts = _acts.filter(func(a: Dictionary) -> bool: return a["kind"] != "shake" or a["cell"] != cell)
		_add("worm", {"cell": cell, "where": str(cell), "closed": false})
		Zvuk.play("rustle")
		return
	# Čím víc ťuknutí, tím víc se viklá.
	_add("shake", {"cell": cell, "lean": 0.04 * _taps[cell]})
	_add("dust", {"at": Vector2(box.get_center().x, box.end.y - 6.0)})
	Zvuk.play("tap")


## Obří ryba potřebuje jezero aspoň 2×2.
func _lake() -> Dictionary:
	var cells := Mapy.cells(map.info, "pond_cells")
	for cell: Vector2i in cells:
		if cells.has(cell + Vector2i.RIGHT) and cells.has(cell + Vector2i.DOWN) and cells.has(cell + Vector2i.ONE):
			return cells
	return {}


func _water(at: Vector2) -> void:
	if _busy("lake"):
		return
	_add("ripple", {"at": at})
	Zvuk.play("tap")
	if not _count("lake", LAKE_TAPS):
		return
	var cells := _lake()
	var middle := Vector2.ZERO
	for cell: Vector2i in cells:
		middle += map.cell_center(cell) / cells.size()
	_add("fish", {"where": "lake", "middle": middle, "down": false})
	Zvuk.play("mud")


func _mountain(index: int, box: Rect2) -> void:
	var key := "hora%d" % index
	if _busy(key):
		return
	var top := box.get_center() - Vector2(0, box.size.y * 0.36)
	_add("dust", {"at": top})
	Zvuk.play("tap")
	if _count(key, MOUNTAIN_TAPS):
		_add("boulder", {"where": key, "box": box, "broken": false})
		Zvuk.play("fall")


func _process(delta: float) -> void:
	if _acts.is_empty():
		return
	_check_board()
	var left: Array[Dictionary] = []
	for act in _acts:
		act["t"] += delta
		var kind: String = act["kind"]
		if kind == "shake" or kind == "worm":
			var cell: Vector2i = act["cell"]
			# Kámen nebo strom mezitím někdo začal odklízet.
			if not map.obstacles.has(cell) or map.digging.has(cell):
				_show(cell)
				continue
			if act["t"] >= LONG[kind]:
				_show(cell)
				continue
			if not map.tucked.has(cell):
				map.tucked[cell] = true
				map.queue_redraw()
		if kind == "worm" and not act["closed"] and act["t"] > 3.5:
			act["closed"] = true
			Zvuk.play("thud")
		if kind == "fish" and not act["down"] and act["t"] > 1.5:
			act["down"] = true
			Zvuk.play("mud")
		if kind == "boulder" and not act["broken"] and act["t"] > 1.7:
			act["broken"] = true
			Zvuk.play("smash", -6.0)
		if act["t"] < LONG[kind]:
			left.append(act)
	_acts = left
	queue_redraw()


func _show(cell: Vector2i) -> void:
	map.tucked.erase(cell)
	map.queue_redraw()


func _draw() -> void:
	for act in _acts:
		var t: float = act["t"]
		match act["kind"]:
			"shake":
				_draw_shake(act, t)
			"leaves":
				_draw_leaves(act, t)
			"apple":
				_draw_apple(act, t)
			"worm":
				_draw_worm(act, t)
			"ripple":
				for i in 2:
					var k := t / 0.9 - i * 0.22
					if k > 0.0 and k < 1.0:
						Fx.ring(self, act["at"], 6.0 + k * 30.0, Color(0.92, 0.98, 1.0, 1.0 - k))
			"fish":
				_draw_fish(act, t)
			"dust":
				var k := t / 0.6
				for i in 4:
					var side := Vector2((i - 1.5) * (6.0 + k * 16.0), -k * 10.0 - (i % 2) * 4.0)
					Fx.soft(self, act["at"] + side, 6.0 + k * 9.0, Color(0.72, 0.62, 0.46, 0.8 * (1.0 - k)))
			"boulder":
				_draw_boulder(act, t)


## Překážka nakloněná kolem svého spodku.
func _leaning(cell: Vector2i, angle: float, pivot: Vector2) -> void:
	var picture := map.obstacle_picture(cell)
	var box: Rect2 = picture[1]
	draw_set_transform(pivot, angle)
	draw_texture_rect(picture[0], Rect2(box.position - pivot, box.size), false)
	draw_set_transform(Vector2.ZERO)


func _draw_shake(act: Dictionary, t: float) -> void:
	var cell: Vector2i = act["cell"]
	var picture := map.obstacle_picture(cell)
	var box: Rect2 = picture[1]
	Fx.soft(self, map.cell_center(cell) + picture[2], box.size.x * 0.32, Color(0, 0, 0, 0.3))
	var angle: float = sin(t * 34.0) * act["lean"] * (1.0 - t / 0.45)
	_leaning(cell, angle, Vector2(box.get_center().x, box.end.y - box.size.y * 0.08))


func _draw_leaves(act: Dictionary, t: float) -> void:
	for i in 6:
		var x: float = sin(i * 2.4) * act["wide"] + sin(t * 7.0 + i) * 6.0
		var at: Vector2 = act["at"] + Vector2(x, t * (34.0 + i * 7.0) - 6.0)
		draw_set_transform(at, sin(t * 9.0 + i * 1.7))
		draw_colored_polygon(PackedVector2Array([Vector2(-5, 0), Vector2(0, -3), Vector2(5, 0), Vector2(0, 3)]),
			Color(0.45 + (i % 3) * 0.08, 0.68, 0.24, 1.0 - t))
		draw_set_transform(Vector2.ZERO)


func _draw_apple(act: Dictionary, t: float) -> void:
	var from: Vector2 = act["from"]
	var ground: float = act["ground"]
	var y := ground
	var turn := 0.0
	if t < 0.5:
		y = lerpf(from.y, ground, pow(t / 0.5, 2.0))
	elif t < 0.9:
		y = ground - sin((t - 0.5) / 0.4 * PI) * 14.0
	elif t < 1.15:
		y = ground - sin((t - 0.9) / 0.25 * PI) * 4.0
	var x := from.x + clampf(t - 0.5, 0.0, 0.8) * 18.0
	turn = clampf(t - 0.5, 0.0, 0.8) * 2.0
	var fade := clampf((4.0 - t) / 0.6, 0.0, 1.0)
	Fx.soft(self, Vector2(x, ground + 7.0), 12.0, Color(0, 0, 0, 0.35 * fade))
	draw_set_transform(Vector2(x, y), turn)
	Fx.dot(self, Vector2.ZERO, 11.0, Color(LINE, fade))
	Fx.dot(self, Vector2.ZERO, 9.0, Color(0.86, 0.16, 0.13, fade))
	Fx.dot(self, Vector2(-3, -3), 3.0, Color(1.0, 0.7, 0.62, fade))
	draw_line(Vector2(0, -9), Vector2(2, -15), Color(0.3, 0.18, 0.08, fade), 2.5)
	draw_colored_polygon(PackedVector2Array([Vector2(2, -12), Vector2(7, -16), Vector2(12, -13), Vector2(7, -10)]), Color(0.35, 0.66, 0.2, fade))
	draw_set_transform(Vector2.ZERO)


## Kámen se nakloní, zpod něj vykoukne červík a zase si ho stáhne na sebe.
func _draw_worm(act: Dictionary, t: float) -> void:
	var cell: Vector2i = act["cell"]
	var box: Rect2 = map.obstacle_picture(cell)[1]
	var floor_y := box.end.y - box.size.y * 0.1
	var pivot := Vector2(box.position.x + box.size.x * 0.12, floor_y)
	var tilt := -0.95
	if t < 0.5:
		tilt *= ease(t / 0.5, 0.4)
	elif t > 3.05:
		tilt *= 1.0 - ease(clampf((t - 3.05) / 0.45, 0.0, 1.0), 2.2)
	var hole := Vector2(box.get_center().x + box.size.x * 0.1, floor_y - 2.0)
	draw_set_transform(hole, 0.0, Vector2(1.0, 0.42))
	Fx.dot(self, Vector2.ZERO, box.size.x * 0.34, Color(0.16, 0.11, 0.07))
	draw_set_transform(Vector2.ZERO)
	_leaning(cell, tilt, pivot)
	# Červík: vyleze, rozhlédne se, chytí okraj kamene a zmizí s ním.
	var out := clampf((t - 0.35) / 0.5, 0.0, 1.0) * clampf((3.5 - t) / 0.3, 0.0, 1.0)
	if out > 0.02:
		var head := hole + Vector2(sin(t * 3.4) * 9.0, -30.0 * out + sin(t * 9.0) * 2.0)
		if t > 2.5:
			var edge := pivot + Vector2(box.size.x * 0.72, -box.size.y * 0.12).rotated(tilt)
			head = head.lerp(edge, clampf((t - 2.5) / 0.45, 0.0, 1.0))
		var points: Array[Vector2] = []
		for i in 7:
			var k := i / 6.0
			points.append(hole.lerp(head, k) + Vector2(sin(k * PI * 2.0 + t * 7.0) * 5.0 * (1.0 - k), 0))
		for i in points.size():
			Fx.dot(self, points[i], 7.6, Color(LINE, 1.0))
		for i in points.size():
			Fx.dot(self, points[i], 5.8, Color(0.93, 0.55, 0.55) if i % 2 == 0 else Color(0.87, 0.46, 0.48))
		Fx.dot(self, head, 9.0, LINE)
		Fx.dot(self, head, 7.4, Color(0.95, 0.6, 0.58))
		var blink := 0.6 if fmod(t, 1.3) < 0.12 else 2.8
		for side: float in [-3.6, 3.6]:
			Fx.dot(self, head + Vector2(side, -2), blink + 0.6, Color.WHITE)
			Fx.dot(self, head + Vector2(side + sin(t * 2.5) * 1.2, -2), blink * 0.55, LINE)
	if t > 3.5:
		var k := clampf((t - 3.5) / 0.5, 0.0, 1.0)
		for i in 5:
			Fx.soft(self, Vector2(box.get_center().x + (i - 2) * (10.0 + k * 10.0), floor_y - k * 6.0), 7.0 + k * 8.0, Color(0.72, 0.62, 0.46, 0.8 * (1.0 - k)))


func _splash(at: Vector2, t: float) -> void:
	if t < 0.0 or t > 1.3:
		return
	for i in 4:
		var k := t / 1.1 - i * 0.14
		if k > 0.0 and k < 1.0:
			Fx.ring(self, at, 16.0 + k * 130.0, Color(0.92, 0.98, 1.0, 1.0 - k))
	if t < 0.8:
		var k := t / 0.8
		Fx.soft(self, at, 40.0 + k * 30.0, Color(0.95, 0.99, 1.0, 0.85 * (1.0 - k)))
		for i in 18:
			var angle := -PI + (i + 0.5) / 18.0 * PI
			var speed := 110.0 + (i * 37) % 80
			var drop := at + Vector2(cos(angle) * speed * t, sin(angle) * speed * t * 1.5 + 260.0 * t * t)
			Fx.dot(self, drop, 5.5 * (1.0 - k) + 1.5, Color(0.8, 0.93, 1.0, 1.0 - k * 0.6))


func _draw_fish(act: Dictionary, t: float) -> void:
	var middle: Vector2 = act["middle"]
	var high := clampf(middle.y - 36.0, 54.0, 190.0)
	var from := middle + Vector2(-58, 4)
	var to := middle + Vector2(70, 4)
	_splash(from, t)
	_splash(to, t - 1.5)
	var k := (t - 0.1) / 1.45
	if k <= 0.0 or k >= 1.0:
		return
	var at := from.lerp(to, k) - Vector2(0, sin(k * PI) * high)
	var speed := Vector2(to.x - from.x, -cos(k * PI) * PI * high)
	var grow := 1.05 * clampf(k / 0.12, 0.3, 1.0) * clampf((1.0 - k) / 0.12, 0.3, 1.0)
	draw_set_transform(at, clampf(speed.angle(), -1.2, 1.2), Vector2(grow, grow))
	var wag := sin(t * 22.0) * 8.0
	var tail := PackedVector2Array([Vector2(-48, -8), Vector2(-86, -34 + wag), Vector2(-72, wag), Vector2(-86, 34 + wag), Vector2(-48, 8)])
	_shape(tail, Color(0.2, 0.45, 0.42))
	_shape(PackedVector2Array([Vector2(-18, -28), Vector2(-2, -50), Vector2(26, -44), Vector2(30, -26)]), Color(0.2, 0.45, 0.42))
	var body := PackedVector2Array()
	for i in 24:
		var a := i * TAU / 24.0
		body.append(Vector2(cos(a) * 66.0, sin(a) * (34.0 if cos(a) > -0.3 else 34.0 * (1.0 + (cos(a) + 0.3)) + 6.0)))
	_shape(body, Color(0.3, 0.62, 0.55))
	var belly := PackedVector2Array()
	for i in 11:
		var a := 0.25 + i * (PI - 0.7) / 10.0
		belly.append(Vector2(cos(a) * 62.0, sin(a) * 30.0))
	draw_colored_polygon(belly, Color(0.93, 0.86, 0.62))
	for spot: Vector2 in [Vector2(-28, -10), Vector2(-10, -18), Vector2(-6, -4), Vector2(-30, 4), Vector2(10, -14)]:
		Fx.dot(self, spot, 5.0, Color(0.17, 0.36, 0.33))
	draw_arc(Vector2(24, -2), 24.0, -0.9, 0.9, 10, LINE, 2.5)
	_shape(PackedVector2Array([Vector2(8, 6), Vector2(-14, 36), Vector2(16, 24)]), Color(0.2, 0.45, 0.42))
	Fx.dot(self, Vector2(42, -10), 11.0, LINE)
	Fx.dot(self, Vector2(42, -10), 9.0, Color.WHITE)
	Fx.dot(self, Vector2(45, -10), 4.5, LINE)
	draw_polyline(PackedVector2Array([Vector2(66, 4), Vector2(54, 10), Vector2(44, 9)]), LINE, 3.0)
	draw_set_transform(Vector2.ZERO)


func _shape(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, LINE, 3.0)


## Balvan se skutálí po úbočí a u paty hory se rozsype. Z hory ven nevypadne.
func _draw_boulder(act: Dictionary, t: float) -> void:
	var box: Rect2 = act["box"]
	var middle := box.get_center()
	var size := box.size.x
	var radius := size * 0.085
	var start := middle + Vector2(0, -size * 0.34)
	var end := middle + Vector2(size * 0.3, size * 0.34)
	if t < 1.7:
		var k := pow(t / 1.7, 1.6)
		var hop := absf(sin(k * PI * 3.0)) * size * 0.09 * (1.0 - k * 0.5)
		var at := start.lerp(end, k) - Vector2(0, hop)
		for i in 4:
			var back := maxf(k - 0.07 * (i + 1), 0.0)
			Fx.soft(self, start.lerp(end, back), radius * (0.9 - i * 0.12), Color(0.75, 0.66, 0.52, 0.55 - i * 0.12))
		draw_set_transform(at, k * 14.0)
		var rock := PackedVector2Array()
		for i in 8:
			rock.append(Vector2.from_angle(i * TAU / 8.0) * radius * (1.0 if i % 2 == 0 else 0.82))
		_shape(rock, Color(0.56, 0.54, 0.5))
		draw_line(Vector2(-radius * 0.4, -radius * 0.2), Vector2(radius * 0.2, radius * 0.3), Color(0.36, 0.34, 0.31), 2.0)
		draw_set_transform(Vector2.ZERO)
		return
	var k := clampf((t - 1.7) / 0.5, 0.0, 1.0)
	var fade := clampf((3.2 - t) / 0.7, 0.0, 1.0)
	for i in 5:
		var side := (i - 2) / 2.0
		var at := end + Vector2(side * size * 0.14 * k - size * 0.02, -sin(k * PI) * size * 0.1 * (1.0 - absf(side) * 0.4) + absf(side) * 4.0)
		Fx.dot(self, at, radius * 0.48, Color(LINE, fade))
		Fx.dot(self, at, radius * 0.34, Color(0.58, 0.56, 0.52, fade))
	if k < 1.0:
		for i in 6:
			Fx.soft(self, end + Vector2((i - 2.5) * size * 0.05 * (0.4 + k), -k * size * 0.07), size * 0.05 + k * size * 0.07, Color(0.76, 0.66, 0.5, 0.9 * (1.0 - k)))
