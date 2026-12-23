class_name GearButton
extends Button
## Ozubené kolečko. Zlaté je, když čeká nová verze.

var highlight: bool = false:
	set(value):
		highlight = value
		queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	var color := Color(1.0, 0.78, 0.3) if highlight else Color(0.95, 0.95, 0.95)
	for i in 8:
		var direction := Vector2.from_angle(TAU * i / 8.0)
		draw_line(center + direction * 11.0, center + direction * 20.0, color, 8.0)
	draw_arc(center, 11.0, 0.0, TAU, 32, color, 7.0, true)
