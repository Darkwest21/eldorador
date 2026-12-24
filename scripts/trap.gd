class_name Trap
extends Node2D
## Past na jedné dlaždici údolí. Použitím se neničí.

const Art := preload("res://scripts/art.gd")

var data: TrapData


func setup(trap_data: TrapData) -> void:
	data = trap_data


func can_evolve(wave: int) -> bool:
	return data.evolves_to != null and wave >= data.evolve_wave


func evolve() -> void:
	data = data.evolves_to
	queue_redraw()


func affect(enemy: Enemy) -> void:
	if data.slow > 0.0:
		enemy.slow(data.slow, data.slow_time, false)
	if data.damage > 0.0:
		enemy.take_damage(data.damage)


func _draw() -> void:
	var texture := Art.of(data)
	if texture != null:
		draw_texture_rect(texture, Rect2(-32, -32, 64, 64), false)
		return
	for offset in [Vector2(-16, 8), Vector2(0, -12), Vector2(16, 8)]:
		draw_colored_polygon(PackedVector2Array([
			offset + Vector2(-8, 12), offset + Vector2(0, -14), offset + Vector2(8, 12),
		]), data.color)
