extends Node2D
## Na začátku mapy ukáže v cestě stopami tlap, kudy zvířata poběží. Po chvíli samy zmizí.

## Stopy stojí na místě, naskakují jedna za druhou od vstupu a zase mizí.
const SPACING := 38.0
const EVERY := 0.07
const SHOWN := 0.8
const FADE := 0.3
## Kolikrát stopa proběhne od vstupu k táboru.
const PASSES := 2

var map: GameMap
var _age := 0.0
## Celá délka ukázky; 0 = neběží.
var _time := 0.0
var _pass := 0.0
var _ways: Array = []
## Hotové stopy {"at", "angle", "step"}; kde se cesty potkají, je jen jedna řada.
var _prints: Array = []


## Spustí ukázku pro právě načtenou mapu.
func start() -> void:
	_ways.clear()
	for route: String in map.info["routes"]:
		# Kde se cesta dělí k mostu, stopy se rozdvojí; jeskyně ožije až později.
		if route == "cave":
			continue
		var points := PackedVector2Array()
		for point: Array in map.info["routes"][route]:
			points.append(Vector2(point[0], point[1]) * GameMap.TILE)
		_ways.append(points)
	var longest := 0.0
	for points: PackedVector2Array in _ways:
		longest = maxf(longest, _length(points))
	_pass = longest / SPACING * EVERY + SHOWN
	_lay()
	_time = _pass * PASSES
	_age = 0.0
	queue_redraw()


func stop() -> void:
	if _age < _time:
		_age = _time
		queue_redraw()


func running() -> bool:
	return _age < _time


func _process(delta: float) -> void:
	if _age >= _time:
		return
	# Dlouhý snímek po načtení nesmí přeskočit začátek stopy.
	_age += minf(delta, 0.05)
	queue_redraw()


func _length(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total


## Rozmístí stopy. Na společném úseku rozhoduje první cesta, druhá tam už nic nepřidá.
func _lay() -> void:
	_prints.clear()
	var taken: Array = []
	for points: PackedVector2Array in _ways:
		var total := _length(points)
		var far := 36.0
		var step := 0
		var mine: Array = []
		while far < total - 40.0:
			var left := far
			for i in range(1, points.size()):
				var length := points[i - 1].distance_to(points[i])
				if left <= length:
					var way := points[i - 1].direction_to(points[i])
					var middle := points[i - 1] + way * left
					if not taken.any(func(other: Vector2) -> bool: return other.distance_to(middle) < SPACING * 0.85):
						# Střídavě vlevo a vpravo od středu.
						_prints.append({"at": middle + way.orthogonal() * (13.0 if step % 2 == 0 else -13.0), "angle": way.angle(), "step": step})
						mine.append(middle)
					break
				left -= length
			far += SPACING
			step += 1
		taken.append_array(mine)


func _draw() -> void:
	if _age >= _time:
		return
	var now := fmod(_age, _pass)
	for paw: Dictionary in _prints:
		var age: float = now - int(paw["step"]) * EVERY
		if age >= 0.0 and age < SHOWN:
			_paw(paw["at"], paw["angle"], minf(age / 0.06, 1.0) * minf((SHOWN - age) / FADE, 1.0))


## Jedna stopa, prsty ukazují směr.
func _paw(at: Vector2, angle: float, alpha: float) -> void:
	var dark := Color(0.27, 0.15, 0.06, 0.92 * alpha)
	draw_set_transform(at, angle)
	draw_circle(Vector2(-3, 0), 8.0, dark, true, -1.0, true)
	for toe: Vector2 in [Vector2(5, -9.5), Vector2(10, -3.5), Vector2(10, 3.5), Vector2(5, 9.5)]:
		draw_circle(toe, 3.2, dark, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
