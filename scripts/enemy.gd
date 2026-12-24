class_name Enemy
extends Node2D

signal died(enemy: Enemy)
signal reached_base(enemy: Enemy)
signal entered_cell(enemy: Enemy, cell: Vector2i)

const Art := preload("res://scripts/art.gd")

var data: EnemyData
var _facing: float = 1.0
var max_hp: float
var hp: float
## Ujetá vzdálenost v pixelech, podle ní jednotky vybírají cíl.
var travelled: float = 0.0
var alive: bool = true
var _slow: float = 0.0
var _slow_left: float = 0.0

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
		var dx := _points[_next].x - position.x
		if absf(dx) > 1.0 and signf(dx) != _facing:
			_facing = signf(dx)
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


func slow(amount: float, time: float) -> void:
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
		# Obrázky koukají doprava, doleva se zrcadlí.
		var size := data.radius * 3.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(_facing, 1.0))
		draw_texture_rect(texture, Rect2(-size / 2.0, -size / 2.0, size, size), false)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_circle(Vector2.ZERO, data.radius, data.color)
	if _slow_left > 0.0:
		draw_circle(Vector2(0, -2), data.radius * 0.45, Color(0.42, 0.27, 0.1))
	var width := data.radius * 2.0
	var top := Vector2(-data.radius, -data.radius - 9.0)
	draw_rect(Rect2(top, Vector2(width, 4)), Color(0.2, 0, 0))
	draw_rect(Rect2(top, Vector2(width * clampf(hp / max_hp, 0.0, 1.0), 4)), Color(0.2, 0.9, 0.2))
