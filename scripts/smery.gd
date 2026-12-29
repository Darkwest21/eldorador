extends Node2D
## Na začátku mapy ukáže v cestě stopami tlap, kudy zvířata poběží. Po chvíli samy zmizí.

const TIME := 4.6
const SPACING := 56.0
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


## Jedna stopa: střídavě vlevo a vpravo od středu, prsty ukazují směr.
func _arrow(points: PackedVector2Array, far: float, alpha: float) -> void:
	for i in range(1, points.size()):
		var length := points[i - 1].distance_to(points[i])
		if far <= length:
			var way := points[i - 1].direction_to(points[i])
			# Číslo stopy jde s ní, ať při pohybu nepřeskakuje ze strany na stranu.
			var step := roundi((far - _age * SPEED) / SPACING)
			var at := points[i - 1] + way * far + way.orthogonal() * (12.0 if posmod(step, 2) == 0 else -12.0)
			var dark := Color(0.27, 0.15, 0.06, 0.92 * alpha)
			draw_set_transform(at, way.angle())
			draw_circle(Vector2(-3, 0), 9.0, dark, true, -1.0, true)
			for toe: Vector2 in [Vector2(6, -11), Vector2(11, -4), Vector2(11, 4), Vector2(6, 11)]:
				draw_circle(toe, 3.6, dark, true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
			return
		far -= length
