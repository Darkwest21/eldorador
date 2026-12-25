extends Control
## Mapa osady: starý pergamen v barvách krajiny. Jen odkrytá zem, vzácné suroviny a hlavy lidí.
## Ťuknutí na hlavu člověka označí, ťuknutí jinam tam přesune pohled.

## Podklad, les, voda, rám.
const TINTS := {
	"les": [Color("#e3d6a4"), Color("#5f7a3a"), Color("#5d7f93"), Color("#7a5433")],
	"step": [Color("#ead9a0"), Color("#9a8a3c"), Color("#6a8796"), Color("#8a6234")],
	"prales": [Color("#d3d3a0"), Color("#2f6b45"), Color("#3f7f7a"), Color("#5a4a26")],
	"savana": [Color("#edd08f"), Color("#8c7a2e"), Color("#67849a"), Color("#8a5426")],
	"polopoust": [Color("#f0cf9a"), Color("#9a7a48"), Color("#6c8e9e"), Color("#9a5a2e")],
	"tajga": [Color("#d9dcc4"), Color("#365a46"), Color("#54788f"), Color("#4e4434")],
	"tundra": [Color("#e4e8e4"), Color("#66817a"), Color("#7fa6bd"), Color("#5f6a72")],
}
const INK := Color(0.17, 0.11, 0.07)
const PAPER_HEAD := Color(1.0, 0.97, 0.88)
const AREA := Rect2(90, 62, 1100, 596)

var eko: Node2D
var _again := 0.0
## Výřez mapy v polích: to, co už je odkryté, s malým okrajem.
var _view := Rect2i()


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open(village: Node2D) -> void:
	eko = village
	visible = true
	move_to_front()
	_measure()
	queue_redraw()


func close() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_again -= delta
	if _again <= 0.0:
		_again = 0.4
		_measure()
		queue_redraw()


func _measure() -> void:
	var area: Rect2i = eko.bounds()
	var low: Vector2i = area.end
	var high: Vector2i = area.position
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if eko.is_seen(Vector2i(x, y)):
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x + 1, y + 1))
	var seen := Rect2i(low, (high - low).max(Vector2i.ONE)).grow(2)
	# Aspoň 30 × 17 polí, ať na začátku nejsou obří značky.
	var add := (Vector2i(30, 17) - seen.size).max(Vector2i.ZERO)
	_view = Rect2i(seen.position - add / 2, seen.size + add)


## Kolik bodů má jedno pole a kde mapa začíná.
func _fit() -> Array:
	var cells: Vector2i = _view.size
	var k := minf(AREA.size.x / cells.x, AREA.size.y / cells.y)
	return [k, AREA.position + (AREA.size - Vector2(cells) * k) / 2.0]


func _spot(cell_pos: Vector2) -> Vector2:
	var fit := _fit()
	return fit[1] + (cell_pos - Vector2(_view.position)) * fit[0]


## Hlavy se nepřekrývají: když by ležely na sobě, rozestoupí se.
func _heads() -> Array:
	var placed: Array = []
	for person in eko.people:
		var at := _spot(person.pos / float(eko.TILE))
		for attempt in 12:
			var free := true
			for other: Array in placed:
				if at.distance_to(other[1]) < 26.0:
					at = other[1] + Vector2.from_angle(attempt * 2.4) * 27.0
					free = false
					break
			if free:
				break
		placed.append([person, at])
	return placed


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or click.pressed:
		return
	accept_event()
	var fit := _fit()
	var sheet := Rect2(fit[1], Vector2(_view.size) * fit[0])
	# Hlavy stojí blízko sebe: vybere se ta nejbližší k prstu.
	var best: Array = []
	for head: Array in _heads():
		if click.position.distance_to(head[1]) <= (30.0 if best.is_empty() else click.position.distance_to(best[1])):
			best = head
	if not best.is_empty():
		eko.map_pick(best[0])
		close()
		return
	if sheet.has_point(click.position):
		eko.map_go((Vector2(_view.position) + (click.position - sheet.position) / fit[0]) * eko.TILE)
	close()


func _draw() -> void:
	if eko == null:
		return
	var tint: Array = TINTS.get(eko.biome, TINTS["les"])
	var paper: Color = tint[0]
	var fit := _fit()
	var k: float = fit[0]
	var sheet := Rect2(fit[1], Vector2(_view.size) * k)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.72))
	draw_rect(sheet.grow(16), tint[3])
	draw_rect(sheet.grow(8), paper)
	draw_rect(sheet, paper.darkened(0.3))
	# Odkrytá zem je světlý pergamen.
	var corner: Vector2i = _view.position
	for y in _view.size.y:
		var from := -1
		for x in _view.size.x + 1:
			var lit: bool = x < _view.size.x and eko.is_seen(corner + Vector2i(x, y))
			if lit and from < 0:
				from = x
			elif not lit and from >= 0:
				draw_rect(Rect2(sheet.position + Vector2(from, y) * k, Vector2((x - from) * k + 0.5, k + 0.5)), paper)
				from = -1
	var rare: Array = []
	for cell: Vector2i in eko.things:
		if not eko.is_seen(cell):
			continue
		var at := _spot(Vector2(cell) + Vector2(0.5, 0.5))
		var kind: String = eko.things[cell]
		match kind:
			"water":
				draw_circle(at, k * 0.85, tint[2])
			"tree":
				_tree(at, k, tint[1])
			"mountain":
				_hill(at, k * 0.9, paper.darkened(0.22))
			"rock", "redrock", "ore":
				draw_circle(at, k * 0.5, INK)
				draw_circle(at, k * 0.36, Color(0.66, 0.65, 0.6))
			"sandstone", "tar", "poison":
				rare.append([kind, at])
	for cell: Vector2i in eko.buildings:
		var at := _spot(Vector2(cell) + Vector2(0.5, 0.0))
		var house := PackedVector2Array([at + Vector2(-8, -2), at + Vector2(0, -10), at + Vector2(8, -2), at + Vector2(6, -2), at + Vector2(6, 7), at + Vector2(-6, 7), at + Vector2(-6, -2)])
		draw_colored_polygon(house, Color("#b9793e"))
		house.append(house[0])
		draw_polyline(house, INK, 1.6, true)
	var camp := _spot(Vector2(eko.camp) + Vector2(0.5, 0.0))
	var tent := PackedVector2Array([camp + Vector2(-13, 9), camp + Vector2(0, -13), camp + Vector2(13, 9), camp + Vector2(-13, 9)])
	draw_colored_polygon(tent.slice(0, 3), Color("#e0b477"))
	draw_polyline(tent, INK, 2.0, true)
	for item: Array in rare:
		_rare(item[0], item[1])
	for head: Array in _heads():
		_head(head[1], eko._is_woman(head[0]), head[0] == eko.selected or head[0] in eko.group)


func _tree(at: Vector2, k: float, color: Color) -> void:
	if eko.biome in ["tajga", "tundra"]:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-k * 0.5, k * 0.35), at + Vector2(0, -k * 0.75), at + Vector2(k * 0.5, k * 0.35)]), color)
	elif eko.biome in ["savana", "step"]:
		draw_circle(at + Vector2(0, -k * 0.2), k * 0.42, color)
		draw_line(at, at + Vector2(0, k * 0.55), color.darkened(0.35), 1.2)
	else:
		draw_circle(at, k * 0.55, color)


func _hill(at: Vector2, k: float, color: Color) -> void:
	var points := PackedVector2Array([at + Vector2(-k, k * 0.7), at + Vector2(0, -k), at + Vector2(k, k * 0.7)])
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, INK, 1.4, true)


func _disc(at: Vector2, radius: float) -> void:
	draw_circle(at, radius + 1.8, INK)
	draw_circle(at, radius, PAPER_HEAD)


func _rare(kind: String, at: Vector2) -> void:
	_disc(at, 12.0)
	match kind:
		"sandstone":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 6), at + Vector2(-6, -5), at + Vector2(5, -7), at + Vector2(9, 5)]), Color("#d9a94f"))
			draw_line(at + Vector2(-6, 0), at + Vector2(7, -1), Color("#8a6230"), 1.6)
		"tar":
			draw_circle(at + Vector2(0, 3), 6.0, Color("#1d1a18"))
			draw_colored_polygon(PackedVector2Array([at + Vector2(-5.6, 1), at + Vector2(0, -9), at + Vector2(5.6, 1)]), Color("#1d1a18"))
		"poison":
			for d: Vector2 in [Vector2(-4, 3), Vector2(4, 3), Vector2(0, -4)]:
				draw_circle(at + d, 4.4, Color("#8e3fb0"))


func _head(at: Vector2, woman: bool, marked: bool) -> void:
	if marked:
		draw_circle(at, 17.0, Color(1.0, 0.85, 0.15))
	_disc(at, 12.0)
	var hair := Color("#8a4b22") if woman else Color("#5a3a22")
	if woman:
		draw_circle(at + Vector2(0, -1), 9.0, hair)
		draw_rect(Rect2(at + Vector2(-9, -1), Vector2(18, 9)), hair)
	draw_circle(at + Vector2(0, 1), 6.2, Color("#e8b48a"))
	draw_arc(at + Vector2(0, -0.5), 6.0, PI, TAU, 10, hair, 3.4, true)
	if not woman:
		draw_arc(at + Vector2(0, 2.5), 4.4, 0.0, PI, 10, hair, 3.6, true)
	for side: float in [-2.2, 2.2]:
		draw_circle(at + Vector2(side, 0.8), 1.0, INK)
