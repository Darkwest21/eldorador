extends Node2D
## Kartáčový výstřel: hrst kulek ve vějíři. Zraní každého, k němuž vějíř doletí.

const Fx := preload("res://scripts/fx.gd")
const Castice := preload("res://scripts/castice.gd")
const Schopnost := preload("res://scripts/schopnost.gd")
const SPEED := 620.0
const PELLETS := 16

var heading := 0.0
var damage := 0.0

var _age := 0.0
var _hit: Dictionary = {}
var _pellets: Array = []


func _ready() -> void:
	z_index = 2
	for i in PELLETS:
		var angle := heading + lerpf(-Schopnost.CANISTER_ANGLE, Schopnost.CANISTER_ANGLE, (i + randf() * 0.8) / PELLETS)
		_pellets.append([Vector2.from_angle(angle), randf_range(0.82, 1.0)])


func _length() -> float:
	return Schopnost.CANISTER_TILES * GameMap.TILE


func _process(delta: float) -> void:
	_age += delta
	var front := minf(_age * SPEED, _length())
	for enemy: Enemy in Enemy.all.duplicate():
		if not enemy.alive or enemy.covered or enemy.under or _hit.has(enemy.get_instance_id()):
			continue
		var to := enemy.position - position
		var far := to.length()
		if far > front + enemy.data.radius:
			continue
		if absf(angle_difference(heading, to.angle())) > Schopnost.CANISTER_ANGLE + atan2(enemy.data.radius, maxf(far, 1.0)):
			continue
		_hit[enemy.get_instance_id()] = true
		Castice.in_battle("hit", enemy.position, 0.8)
		enemy.take_damage(damage)
	if _age * SPEED > _length() / 0.82 + 40.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var flash := maxf(1.0 - _age / 0.14, 0.0)
	if flash > 0.0:
		Fx.soft(self, Vector2.from_angle(heading) * 20.0, 34.0 + 30.0 * (1.0 - flash), Color(1.0, 0.75, 0.25, flash))
	for pellet: Array in _pellets:
		var far: float = _age * SPEED * float(pellet[1])
		if far >= _length():
			continue
		var way: Vector2 = pellet[0]
		var alpha := clampf((_length() - far) / 60.0, 0.0, 1.0)
		Fx.line(self, way * maxf(far - 26.0, 0.0), way * far, Color(1.0, 0.85, 0.45, 0.55 * alpha), 3.0)
		Fx.dot(self, way * far, 3.6, Color(0.16, 0.14, 0.13, alpha))
