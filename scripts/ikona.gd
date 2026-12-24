extends Control
## Jednoduché ikonky tlačítek: šipka, tři šipky, přesun, bourání.

var shape := "up"


func _draw() -> void:
	var c := size / 2.0
	match shape:
		"up":
			_arrow(c, 1.0)
		"up3":
			for dx: float in [-14.0, 0.0, 14.0]:
				_arrow(c + Vector2(dx, 4.0 if dx != 0.0 else -4.0), 0.55)
		"move":
			for i in 4:
				var d := Vector2.from_angle(i * PI / 2.0)
				var side := d.orthogonal()
				draw_line(c, c + d * 14.0, Color(0.93, 0.87, 0.74), 4.0)
				draw_colored_polygon(PackedVector2Array([c + d * 21.0, c + d * 12.0 + side * 8.0, c + d * 12.0 - side * 8.0]), Color(0.93, 0.87, 0.74))
		"wreck":
			# Krumpáč.
			draw_line(c + Vector2(-13, 18), c + Vector2(8, -6), Color(0.66, 0.46, 0.25), 7.0)
			draw_polyline(PackedVector2Array([c + Vector2(-10, -15), c + Vector2(7, -11), c + Vector2(17, 8)]), Color(0.75, 0.76, 0.74), 7.0)


func _arrow(at: Vector2, k: float) -> void:
	var points := PackedVector2Array()
	for p: Vector2 in [Vector2(0, -20), Vector2(17, -1), Vector2(7, -1), Vector2(7, 19), Vector2(-7, 19), Vector2(-7, -1), Vector2(-17, -1)]:
		points.append(at + p * k)
	draw_colored_polygon(points, Color(0.55, 0.9, 0.35))
	points.append(points[0])
	draw_polyline(points, Color(0.1, 0.07, 0.05), 2.0)
