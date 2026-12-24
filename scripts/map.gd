class_name GameMap
extends Node2D
## Mřížka, údolí (cesta) a obsazenost dlaždic.

const Art := preload("res://scripts/art.gd")
const Zem := preload("res://scripts/zem.gd")

const TILE := 64
const COLS := 20
const ROWS := 9
## Střed údolí v souřadnicích mřížky (na hranici dvou dlaždic, proto šířka 2).
const WAYPOINTS: Array[Vector2] = [
	Vector2(0, 3), Vector2(6, 3), Vector2(6, 6),
	Vector2(13, 6), Vector2(13, 3), Vector2(20, 3),
]
const CAMP := Rect2(18.6 * TILE, 2.2 * TILE, 1.5 * TILE, 1.5 * TILE)

var path_tiles: Dictionary = {}
var occupied: Dictionary = {}

var _land: ArrayMesh
## 1..0 po zásahu základny, tábor se třese.
var _shake: float = 0.0


func _init() -> void:
	for i in range(WAYPOINTS.size() - 1):
		var a := WAYPOINTS[i]
		var b := WAYPOINTS[i + 1]
		var from := Vector2i(int(minf(a.x, b.x)) - 1, int(minf(a.y, b.y)) - 1)
		var to := Vector2i(int(maxf(a.x, b.x)) + 1, int(maxf(a.y, b.y)) + 1)
		for x in range(maxi(from.x, 0), mini(to.x, COLS)):
			for y in range(maxi(from.y, 0), mini(to.y, ROWS)):
				path_tiles[Vector2i(x, y)] = true


func _ready() -> void:
	_land = _build_land()


## Trasa jednoho ze dvou pruhů údolí (lane 0 nebo 1) v lokálních pixelech.
func lane_points(lane: int) -> PackedVector2Array:
	var offset := -0.5 if lane == 0 else 0.5
	var points := PackedVector2Array()
	for i in WAYPOINTS.size():
		var shift := Vector2.ZERO
		if i > 0:
			shift += (WAYPOINTS[i] - WAYPOINTS[i - 1]).normalized().orthogonal()
		if i < WAYPOINTS.size() - 1:
			var normal := (WAYPOINTS[i + 1] - WAYPOINTS[i]).normalized().orthogonal()
			# Na rovných koncích se normála nepřičítá dvakrát.
			if not shift.is_equal_approx(normal):
				shift += normal
		points.append((WAYPOINTS[i] + shift * offset) * TILE)
	return points


func cell_at(local_pos: Vector2) -> Vector2i:
	return Vector2i((local_pos / TILE).floor())


func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < COLS and cell.y < ROWS


func can_place_unit(cell: Vector2i) -> bool:
	return is_inside(cell) and not path_tiles.has(cell) and not occupied.has(cell)


func can_place_trap(cell: Vector2i) -> bool:
	return is_inside(cell) and path_tiles.has(cell) and not occupied.has(cell)


## Zvíře došlo do tábora.
func hit_camp() -> void:
	_shake = 1.0


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 2.0, 0.0)
		queue_redraw()


func _draw() -> void:
	draw_mesh(_land, Art.SHEET)
	var shift := Vector2(sin(_shake * 40.0) * 5.0 * _shake, 0)
	draw_texture_rect(Art.named("camp"), Rect2(CAMP.position + shift, CAMP.size), false, Color.WHITE.lerp(Color(1.8, 0.8, 0.7), _shake))


## Tráva, údolí a drobnosti; nemění se, proto jedna síť.
func _build_land() -> ArrayMesh:
	var zem := Zem.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var full := Rect2(0, 0, COLS * TILE, ROWS * TILE)
	zem.box(full, Color(0.3, 0.5, 0.25))
	for i in 46:
		var at := Vector2(rng.randf() * full.size.x, rng.randf() * full.size.y)
		var size := rng.randf_range(120, 300)
		zem.put("fx_soft", at, Vector2(size, size * 0.7), Color(0.42, 0.62, 0.3, 0.3) if i % 2 == 0 else Color(0.18, 0.36, 0.16, 0.3))
	var edge := Color(0.5, 0.39, 0.24)
	for cell: Vector2i in path_tiles:
		zem.box(Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE)), Color(0.72, 0.6, 0.4))
	# Vyšlapaný, světlejší střed údolí.
	for i in WAYPOINTS.size() - 1:
		var length := WAYPOINTS[i].distance_to(WAYPOINTS[i + 1])
		for k in int(length * 1.5):
			var at := WAYPOINTS[i].lerp(WAYPOINTS[i + 1], k / (length * 1.5)) * TILE
			zem.put("fx_soft", at, Vector2(150, 150), Color(0.82, 0.71, 0.5, 0.16))
	for cell: Vector2i in path_tiles:
		var rect := Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))
		# Okraj údolí tam, kde sousedí tráva.
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if is_inside(cell + side) and not path_tiles.has(cell + side):
				var along := Vector2(6, TILE) if side.x != 0 else Vector2(TILE, 6)
				zem.box(Rect2(rect.get_center() + Vector2(side) * (TILE / 2.0 - 3.0) - along / 2.0, along), edge)
	# Slabá mřížka, ať je vidět, kam se staví.
	for x in range(1, COLS):
		zem.box(Rect2(x * TILE - 0.5, 0, 1, full.size.y), Color(0, 0, 0, 0.07))
	for y in range(1, ROWS):
		zem.box(Rect2(0, y * TILE - 0.5, full.size.x, 1), Color(0, 0, 0, 0.07))
	for i in 150:
		var at := Vector2(rng.randf() * full.size.x, rng.randf() * full.size.y)
		if path_tiles.has(cell_at(at)):
			var size := rng.randf_range(7, 12)
			zem.put("fx_pebble%d" % (i % 2), at, Vector2(size, size * 0.8))
		elif not path_tiles.has(cell_at(at + Vector2(0, 14))):
			var size := rng.randf_range(15, 23)
			zem.put("fx_tuft%d" % (i % 3), at, Vector2(size, size * 0.76), Color.WHITE, i % 4 < 2)
			if i % 6 == 0 and not path_tiles.has(cell_at(at + Vector2(28, 14))):
				zem.put("fx_flower%d" % (i % 3), at + Vector2(16, 4), Vector2(15, 14))
	# Odkud zvířata přicházejí: tma mezi stromy.
	zem.put("fx_soft", Vector2(-6, 3 * TILE), Vector2(90, 210), Color(0.05, 0.05, 0.04, 0.95))
	return zem.mesh()
