class_name Trap
extends Node2D
## Past na jedné dlaždici údolí. Použitím se neničí.

var data: TrapData


func setup(trap_data: TrapData) -> void:
	data = trap_data


func affect(enemy: Enemy) -> void:
	enemy.take_damage(data.damage)


func _draw() -> void:
	for offset in [Vector2(-16, 8), Vector2(0, -12), Vector2(16, 8)]:
		draw_colored_polygon(PackedVector2Array([
			offset + Vector2(-8, 12), offset + Vector2(0, -14), offset + Vector2(8, 12),
		]), data.color)
