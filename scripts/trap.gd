class_name Trap
extends Node2D
## Past na jedné dlaždici údolí. Použitím se neničí.

const Zvuk := preload("res://scripts/zvuk.gd")
const Art := preload("res://scripts/art.gd")
const Castice := preload("res://scripts/castice.gd")
const Vylepseni := preload("res://scripts/vylepseni.gd")
const SNAP := 0.25

var data: TrapData
## 1..0 po sepnutí nebo položení, past poskočí.
var _snap: float = 0.0


func setup(trap_data: TrapData) -> void:
	data = trap_data


func can_evolve(wave: int) -> bool:
	return data.evolves_to != null and (wave >= data.evolve_wave or Settings.test_mode)


func evolve() -> void:
	data = data.evolves_to
	_snap = 1.0
	Castice.in_battle("gold", position)
	queue_redraw()


func drop_in() -> void:
	_snap = 1.0
	Castice.in_battle("dust", position)


func affect(enemy: Enemy) -> void:
	_snap = 1.0
	if data.slow > 0.0:
		enemy.slow(data.slow, data.slow_time, false)
		Castice.in_battle("splash", position, 1.2)
		Zvuk.play("mud")
	if data.damage > 0.0:
		Castice.in_battle("chips", position, 0.8)
		Zvuk.play("stake")
		if Vylepseni.done.has("poison"):
			enemy.afflict("poison", data.damage * 0.75, 4.0)
		enemy.take_damage(data.damage)


func _process(delta: float) -> void:
	if _snap > 0.0:
		_snap = maxf(_snap - delta / SNAP, 0.0)
		queue_redraw()


func _draw() -> void:
	var half := 32.0 * (1.0 + 0.16 * sin(PI * _snap))
	draw_texture_rect(Art.of(data), Rect2(-half, -half, half * 2.0, half * 2.0), false)
	if data.damage > 0.0 and Vylepseni.done.has("poison"):
		for at: Vector2 in [Vector2(-12, -10), Vector2(2, -16), Vector2(14, -6)]:
			draw_circle(at, 3.5, Color(0.72, 0.23, 0.85))
