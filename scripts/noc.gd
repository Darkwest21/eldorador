extends Node2D
## Noc v Temném lese. Každá 5. vlna je úplněk: potvory běží rychleji a z hrobů lezou zombie.
## Na 3., 8., 13. vlně… padne na chvíli tma a jednotky dohlédnou jen na půl.

signal rise(grave: Vector2i)

const Fx := preload("res://scripts/fx.gd")
const MOON_EVERY := 5
const DARK_AT := 3
const DARK_TIME := 20.0
const MOON_SPEED := 1.3

var map: GameMap
var waves: Node
var entities: Node2D
var full := false
var dark_left := 0.0
## Kdo má ještě vylézt: [sloupec, řádek, za kolik vteřin].
var _pending: Array = []
## Rozhrabaná hlína: [místo, stáří].
var _holes: Array = []
var _moon := 0.0
var _dark := 0.0


func on_wave(number: int) -> void:
	if not map.info.get("night", false):
		return
	full = number % MOON_EVERY == 0
	if full:
		_plan(number)
	elif number % MOON_EVERY == DARK_AT:
		dark_left = DARK_TIME


func graves() -> Array:
	return map.obstacles.keys().filter(func(cell: Vector2i) -> bool: return str(map.obstacles[cell]).begins_with("hrob"))


## Z každého hrobu jeden, od 15. vlny dva, od 30. tři.
func _plan(number: int) -> void:
	var delay := 2.0
	for k in mini(1 + number / 15, 3):
		for cell: Vector2i in graves():
			_pending.append([cell.x, cell.y, delay])
			delay += 1.2


func _process(delta: float) -> void:
	var night: bool = map.info.get("night", false)
	if not night:
		full = false
		dark_left = 0.0
		_pending.clear()
		_holes.clear()
	dark_left = maxf(dark_left - delta, 0.0)
	for i in range(_pending.size() - 1, -1, -1):
		var one: Array = _pending[i]
		one[2] = float(one[2]) - delta
		if one[2] > 0.0:
			continue
		_pending.remove_at(i)
		var cell := Vector2i(int(one[0]), int(one[1]))
		# Rozbitý hrob už nikoho nevydá.
		if str(map.obstacles.get(cell, "")).begins_with("hrob"):
			_holes.append([map.cell_center(cell) + Vector2(0, 18), 0.0])
			rise.emit(cell)
	if full and _pending.is_empty() and Enemy.all.is_empty() and not waves.is_spawning():
		full = false
	Enemy.moon = MOON_SPEED if full else 1.0
	Unit.dark = dark_left > 0.0
	for hole: Array in _holes:
		hole[1] = float(hole[1]) + delta
	_holes = _holes.filter(func(hole: Array) -> bool: return hole[1] < 4.0)
	var moon := move_toward(_moon, 1.0 if full else 0.0, delta)
	var dark := move_toward(_dark, 1.0 if dark_left > 0.0 else 0.0, delta)
	var changed := not is_equal_approx(moon, _moon) or not is_equal_approx(dark, _dark)
	_moon = moon
	_dark = dark
	if changed:
		entities.modulate = Color.WHITE.lerp(Color(0.84, 0.86, 1.0), _dark)
	if changed or not _holes.is_empty():
		queue_redraw()


func _draw() -> void:
	var field := Rect2(0, 0, GameMap.COLS * GameMap.TILE, GameMap.ROWS * GameMap.TILE)
	if _dark > 0.0:
		draw_rect(field, Color(0.0, 0.0, 0.04, 0.45 * _dark))
	if _moon > 0.0:
		draw_rect(field, Color(0.5, 0.66, 1.0, 0.16 * _moon))
		for cell: Vector2i in graves():
			Fx.soft(self, map.cell_center(cell) + Vector2(0, 14), 38.0, Color(0.55, 1.0, 0.6, 0.4 * _moon))
	for hole: Array in _holes:
		var at: Vector2 = hole[0]
		var age: float = hole[1]
		var fade := clampf(4.0 - age, 0.0, 1.0)
		Fx.soft(self, at, 26.0, Color(0.05, 0.03, 0.02, 0.9 * fade))
		for i in 7:
			var t := clampf(age * 2.0 - i * 0.12, 0.0, 1.0)
			var side := Vector2.from_angle(i * TAU / 7.0)
			var spot := at + side * Vector2(24, 12) * t + Vector2(0, -sin(t * PI) * 18.0)
			Fx.dot(self, spot, 3.0 + i % 3, Color(0.27, 0.2, 0.14, fade))


func to_save() -> Dictionary:
	return {"full": full, "dark": dark_left, "pending": _pending.duplicate(true)}


func from_save(state: Dictionary) -> void:
	full = bool(state.get("full", false))
	dark_left = float(state.get("dark", 0.0))
	_pending = (state.get("pending", []) as Array).duplicate(true)
