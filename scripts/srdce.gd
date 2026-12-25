extends Node2D
## Životy tábora: kožené srdce na stanu. Ukáže se po zásahu nebo po ťuknutí na stan,
## čím méně životů, tím víc je záplatované, a na nule vybouchne.

## Po výbuchu: může se ukázat konec hry.
signal burst_done

const Art := preload("res://scripts/art.gd")
const SIZE := 84.0
const PEEK := 4.0
const AFTER_HIT := 2.5
const SWELL := 0.55
const BURST := 1.1
const DARK := Color(0.17, 0.11, 0.07)

var map: Node2D
var lives := 1
var full := 1
var _left := 0.0
var _alpha := 0.0
var _bump := 0.0
var _dying := -1.0
var _done := false
var _bits: Array = []


func setup(where: Node2D) -> void:
	map = where
	z_index = 60
	map.add_child(self)


func set_lives(value: int, most: int) -> void:
	lives = value
	full = maxi(most, 1)
	queue_redraw()


func hit() -> void:
	_left = maxf(_left, AFTER_HIT)
	_bump = 1.0


func peek() -> void:
	_left = PEEK
	_bump = 0.5


func explode() -> void:
	# Hra už stojí, výbuch ale musí doběhnout.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dying = 0.0
	_alpha = 1.0
	_done = false


func showing() -> bool:
	return _alpha > 0.0


func _level() -> int:
	var part := float(lives) / full
	return 0 if part > 0.75 else 1 if part > 0.5 else 2 if part > 0.25 else 3


func _process(delta: float) -> void:
	if _dying >= 0.0:
		var before := _dying
		_dying += delta
		if before < SWELL and _dying >= SWELL:
			_scatter()
		for bit: Dictionary in _bits:
			bit["speed"] += Vector2(0, 520.0) * delta
			bit["at"] += bit["speed"] * delta
			bit["turn"] += bit["spin"] * delta
		if not _done and _dying >= SWELL + BURST:
			_done = true
			burst_done.emit()
		queue_redraw()
		return
	if _left <= 0.0 and _alpha <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	_alpha = move_toward(_alpha, 1.0 if _left > 0.0 else 0.0, delta * 4.0)
	_bump = maxf(_bump - delta * 2.5, 0.0)
	queue_redraw()


func _scatter() -> void:
	for i in 26:
		var way := Vector2.from_angle(randf() * TAU)
		var drop := i >= 16
		_bits.append({"at": way * randf_range(4.0, 20.0), "speed": way * randf_range(90.0, 260.0) + Vector2(0, -130), "turn": randf() * TAU,
			"spin": randf_range(-9.0, 9.0), "size": randf_range(3.0, 5.0) if drop else randf_range(7.0, 13.0), "drop": drop,
			"color": Color(0.71, 0.12, 0.1) if drop else [Color(0.78, 0.26, 0.18), Color(0.6, 0.18, 0.15), Color(0.72, 0.52, 0.28)][i % 3]})


func _draw() -> void:
	if map == null or _alpha <= 0.0:
		return
	var at: Vector2 = map.camp.get_center()
	if _dying >= SWELL:
		var t := (_dying - SWELL) / BURST
		draw_circle(at, 20.0 + 120.0 * t, Color(1.0, 0.75, 0.4, maxf(0.75 - t * 2.2, 0.0)))
		draw_arc(at, 30.0 + 150.0 * t, 0.0, TAU, 40, Color(1.0, 0.45, 0.3, maxf(1.0 - t * 1.6, 0.0)), 6.0)
		var fade := clampf(1.6 - t * 1.6, 0.0, 1.0)
		for bit: Dictionary in _bits:
			var size: float = bit["size"]
			draw_set_transform(at + bit["at"], bit["turn"])
			if bit["drop"]:
				draw_circle(Vector2.ZERO, size, Color(bit["color"], fade))
			else:
				var shape := PackedVector2Array([Vector2(-size, -size * 0.6), Vector2(size, -size * 0.2), Vector2(-size * 0.2, size)])
				draw_colored_polygon(shape, Color(bit["color"], fade))
				shape.append(shape[0])
				draw_polyline(shape, Color(DARK, fade), 2.0)
		draw_set_transform(Vector2.ZERO)
		return
	var scale_ := 1.0 + 0.22 * _bump * absf(sin(_bump * 14.0))
	if _dying >= 0.0:
		scale_ = 1.0 + _dying / SWELL * 0.55
		at.x += sin(_dying * 75.0) * 5.0 * _dying / SWELL
	draw_set_transform(at, 0.0, Vector2(scale_, scale_))
	draw_texture_rect(Art.named("srdce_%d" % (3 if _dying >= 0.0 else _level())), Rect2(Vector2(-SIZE, -SIZE) / 2.0, Vector2(SIZE, SIZE)), false, Color(1, 1, 1, _alpha))
	var font := ThemeDB.fallback_font
	var text := str(lives)
	var from := Vector2(-40, 6)
	draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, 80, 22, 7, Color(DARK, _alpha))
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, 80, 22, Color(1, 1, 1, _alpha))
	draw_set_transform(Vector2.ZERO)
