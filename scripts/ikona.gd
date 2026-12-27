extends Control
## Jednoduché ikonky tlačítek: šipka, tři šipky, přesun, bourání.

var shape := "up"
const SILVER := Color(0.84, 0.89, 0.96)


func _draw() -> void:
	var c := size / 2.0
	match shape:
		"up":
			_arrow(c, 1.0)
		"star":
			var star := PackedVector2Array()
			for i in 10:
				star.append(c + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (21.0 if i % 2 == 0 else 9.5))
			draw_colored_polygon(star, SILVER)
			star.append(star[0])
			draw_polyline(star, Color(0.1, 0.07, 0.05), 2.0)
		"up_silver":
			_arrow(c, 1.0, SILVER)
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
			_broken_wall(c)
		"next":
			var points := PackedVector2Array()
			for p: Vector2 in [Vector2(-14, -6), Vector2(0, -6), Vector2(0, -15), Vector2(15, 0), Vector2(0, 15), Vector2(0, 6), Vector2(-14, 6)]:
				points.append(c + p)
			draw_colored_polygon(points, Color(0.55, 0.9, 0.35))
			points.append(points[0])
			draw_polyline(points, Color(0.1, 0.07, 0.05), 2.0)


## Rozebraná zeď, hromádka cihel a palice.
func _broken_wall(c: Vector2) -> void:
	var k := size.x / 140.0
	var base := c - Vector2(63, 72) * k
	draw_set_transform(base, 0.0, Vector2.ONE * k)
	var rows := [[0, 1, 2], [0, 1], [0, 1], [0], [0]]
	for r in rows.size():
		for col: int in rows[r]:
			_block(Rect2(6 + col * 22 + (11 if r % 2 == 1 else 0), 104 - r * 13, 22, 13), Color(0.69, 0.42, 0.29))
	for piece: Array in [[72, 104, -22], [92, 108, 14], [81, 93, 38]]:
		draw_set_transform(base + Vector2(piece[0] + 9, piece[1] + 5) * k, deg_to_rad(piece[2]), Vector2.ONE * k)
		_block(Rect2(-9, -6, 18, 13), Color(0.69, 0.42, 0.29))
	draw_set_transform(base + Vector2(92, 32) * k, deg_to_rad(28), Vector2.ONE * k)
	draw_line(Vector2(0, 4), Vector2(0, 58), Color(0.17, 0.11, 0.07), 14.0, true)
	draw_line(Vector2(0, 4), Vector2(0, 56), Color(0.66, 0.46, 0.25), 8.0, true)
	_block(Rect2(-22, -14, 44, 26), Color(0.55, 0.57, 0.6))
	draw_set_transform(Vector2.ZERO)


func _block(rect: Rect2, color: Color) -> void:
	draw_rect(rect, color)
	draw_rect(rect, Color(0.17, 0.11, 0.07), false, 3.0)


func _arrow(at: Vector2, k: float, color := Color(0.55, 0.9, 0.35)) -> void:
	var points := PackedVector2Array()
	for p: Vector2 in [Vector2(0, -20), Vector2(17, -1), Vector2(7, -1), Vector2(7, 19), Vector2(-7, 19), Vector2(-7, -1), Vector2(-17, -1)]:
		points.append(at + p * k)
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, Color(0.1, 0.07, 0.05), 2.0)
