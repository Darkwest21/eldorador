class_name GameMap
extends Node2D
## Mřížka, údolí (cesta) a obsazenost dlaždic.

const TILE := 64
const COLS := 20
const ROWS := 9
## Střed údolí v souřadnicích mřížky (na hranici dvou dlaždic, proto šířka 2).
const WAYPOINTS: Array[Vector2] = [
	Vector2(0, 3), Vector2(6, 3), Vector2(6, 6),
	Vector2(13, 6), Vector2(13, 3), Vector2(20, 3),
]

var path_tiles: Dictionary = {}
var occupied: Dictionary = {}


func _init() -> void:
	for i in range(WAYPOINTS.size() - 1):
		var a := WAYPOINTS[i]
		var b := WAYPOINTS[i + 1]
		var from := Vector2i(int(minf(a.x, b.x)) - 1, int(minf(a.y, b.y)) - 1)
		var to := Vector2i(int(maxf(a.x, b.x)) + 1, int(maxf(a.y, b.y)) + 1)
		for x in range(maxi(from.x, 0), mini(to.x, COLS)):
			for y in range(maxi(from.y, 0), mini(to.y, ROWS)):
				path_tiles[Vector2i(x, y)] = true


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


func _draw() -> void:
	for x in COLS:
		for y in ROWS:
			var cell := Vector2i(x, y)
			var color := Color(0.72, 0.6, 0.4) if path_tiles.has(cell) else Color(0.3, 0.5, 0.25)
			var rect := Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))
			draw_rect(rect, color)
			draw_rect(rect, Color(0, 0, 0, 0.12), false, 1.0)
	# Základna na konci údolí a spawn na začátku.
	draw_rect(Rect2(19.6 * TILE, 2 * TILE, 0.4 * TILE, 2 * TILE), Color(0.8, 0.2, 0.2))
	draw_rect(Rect2(0, 2 * TILE, 0.15 * TILE, 2 * TILE), Color(0.1, 0.1, 0.1))
