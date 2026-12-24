class_name Enemy
extends Node2D

signal died(enemy: Enemy)
signal reached_base(enemy: Enemy)
signal entered_cell(enemy: Enemy, cell: Vector2i)

const Art := preload("res://scripts/art.gd")

var data: EnemyData
var _angle: float = 0.0
var max_hp: float
var hp: float
## Ujetá vzdálenost v pixelech, podle ní jednotky vybírají cíl.
var travelled: float = 0.0
var alive: bool = true
var _slow: float = 0.0
var _slow_left: float = 0.0
var _muddy: bool = false

var _points: PackedVector2Array
var _next: int = 1
var _cell := Vector2i(-1, -1)


func setup(enemy_data: EnemyData, points: PackedVector2Array, hp_multiplier: float) -> void:
	data = enemy_data
	max_hp = data.max_hp * hp_multiplier
	hp = max_hp
	_points = points
	position = points[0]


func _process(delta: float) -> void:
	if not alive:
		return
	if _next < _points.size():
		var wanted := (_points[_next] - position).angle()
		if absf(angle_difference(_angle, wanted)) > 0.01:
			_angle = lerp_angle(_angle, wanted, minf(delta * 10.0, 1.0))
			queue_redraw()
	var step := data.speed * GameMap.TILE * delta
	if _slow_left > 0.0:
		step *= 1.0 - _slow
		_slow_left -= delta
		if _slow_left <= 0.0:
			queue_redraw()
	while step > 0.0 and _next < _points.size():
		var distance := position.distance_to(_points[_next])
		var moved := minf(step, distance)
		position = position.move_toward(_points[_next], moved)
		travelled += moved
		step -= moved
		if position.is_equal_approx(_points[_next]):
			_next += 1

	if _next >= _points.size():
		alive = false
		reached_base.emit(self)
		queue_free()
		return

	# Past zraní jen ve chvíli, kdy nepřítel vstoupí na novou dlaždici.
	var cell := Vector2i((position / GameMap.TILE).floor())
	if cell != _cell:
		_cell = cell
		entered_cell.emit(self, cell)


func to_save() -> Dictionary:
	var route: Array = []
	for point in _points:
		route.append([point.x, point.y])
	return {"data": data.resource_path, "hp": hp, "max_hp": max_hp, "x": position.x, "y": position.y,
		"next": _next, "route": route, "travelled": travelled, "slow": _slow, "slow_left": _slow_left, "muddy": _muddy}


func from_save(state: Dictionary) -> void:
	var route := PackedVector2Array()
	for point in state["route"]:
		route.append(Vector2(point[0], point[1]))
	setup(load(state["data"]), route, 1.0)
	max_hp = state["max_hp"]
	hp = state["hp"]
	position = Vector2(state["x"], state["y"])
	_next = int(state["next"])
	travelled = state["travelled"]
	_slow = state["slow"]
	_slow_left = state["slow_left"]
	_muddy = state.get("muddy", false)
	# Ať past nezraní podruhé hned po načtení.
	_cell = Vector2i((position / GameMap.TILE).floor())


func slow(amount: float, time: float, thrown: bool = true) -> void:
	_muddy = not thrown
	_slow = amount
	_slow_left = time
	queue_redraw()


func is_slowed() -> bool:
	return _slow_left > 0.0


func take_damage(amount: float) -> void:
	if not alive:
		return
	hp -= amount
	queue_redraw()
	if hp <= 0.0:
		alive = false
		died.emit(self)
		queue_free()


func _draw() -> void:
	var texture := Art.of(data)
	if texture != null:
		# Pohled shora, obrázky koukají doprava.
		var size := data.radius * 3.5
		draw_circle(Vector2(3, 5), data.radius * 0.8, Color(0, 0, 0, 0.22))
		draw_set_transform(Vector2.ZERO, _angle, Vector2.ONE)
		draw_texture_rect(texture, Rect2(-size / 2.0, -size / 2.0, size, size), false)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_circle(Vector2.ZERO, data.radius, data.color)
	if _slow_left > 0.0:
		if _muddy:
			# Cákance bahna od nohou.
			for spot in [Vector2(-0.8, 0.7), Vector2(0.1, 0.95), Vector2(0.85, 0.6)]:
				draw_circle(spot * data.radius, data.radius * 0.22, Color(0.37, 0.26, 0.15))
		else:
			draw_circle(Vector2(0, -2), data.radius * 0.45, Color(0.42, 0.27, 0.1))
	var width := data.radius * 2.0
	var top := Vector2(-data.radius, -data.radius - 9.0)
	draw_rect(Rect2(top, Vector2(width, 4)), Color(0.2, 0, 0))
	draw_rect(Rect2(top, Vector2(width * clampf(hp / max_hp, 0.0, 1.0), 4)), Color(0.2, 0.9, 0.2))
