extends Node2D
## Na začátku mapy ukáže v cestě šipkami, kudy zvířata poběží. Po chvíli samy zmizí.

const TIME := 4.6
const SPACING := 112.0
const SPEED := 120.0

var map: GameMap
var _age := TIME
var _ways: Array = []


## Spustí ukázku pro právě načtenou mapu.
func start() -> void:
	_ways.clear()
	for route: String in map.info["routes"]:
		# Most v Brodu a jeskyně se otevírají až později.
		if route in ["bridge", "cave"]:
			continue
		var points := PackedVector2Array()
		for point: Array in map.info["routes"][route]:
			points.append(Vector2(point[0], point[1]) * GameMap.TILE)
		_ways.append(points)
	_age = 0.0
	queue_redraw()


func stop() -> void:
	if _age < TIME:
		_age = TIME
		queue_redraw()


func running() -> bool:
	return _age < TIME


func _process(delta: float) -> void:
	if _age >= TIME:
		return
	_age += delta
	queue_redraw()


func _draw() -> void:
	if _age >= TIME:
		return
	var fade := minf(clampf(_age / 0.4, 0.0, 1.0), clampf((TIME - _age) / 0.8, 0.0, 1.0))
	for points: PackedVector2Array in _ways:
		var total := 0.0
		for i in range(1, points.size()):
			total += points[i - 1].distance_to(points[i])
		var far := fposmod(_age * SPEED, SPACING) + 24.0
		while far < total - 16.0:
			# Šipky se rozbíhají od vstupu dál po cestě.
			if far < 120.0 + _age * 620.0:
				_arrow(points, far, fade * clampf((far - 24.0) / 40.0, 0.0, 1.0) * clampf((total - far) / 60.0, 0.0, 1.0))
			far += SPACING


func _arrow(points: PackedVector2Array, far: float, alpha: float) -> void:
	for i in range(1, points.size()):
		var length := points[i - 1].distance_to(points[i])
		if far <= length:
			var way := points[i - 1].direction_to(points[i])
			var at := points[i - 1] + way * far
			var side := way.orthogonal()
			var shape := PackedVector2Array([at - way * 8.0 + side * 15.0, at + way * 8.0, at - way * 8.0 - side * 15.0])
			draw_polyline(shape, Color(0.22, 0.1, 0.02, 0.8 * alpha), 11.0, true)
			draw_polyline(shape, Color(1.0, 0.95, 0.72, alpha), 5.0, true)
			return
		far -= length
