extends Control
## Úplněk nebo tma: malý znak v liště a na začátku velký uprostřed, ať je jasné, co se děje.

var kind := ""
var seconds := 0.0


func show_kind(next: String, left: float) -> void:
	var whole := ceilf(left)
	if next == kind and whole == seconds:
		return
	kind = next
	seconds = whole
	visible = kind != ""
	queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) / 2.0
	var mid := Vector2(r, size.y / 2.0)
	if kind == "moon":
		draw_circle(mid, r, Color(0.7, 0.8, 1.0, 0.25))
		draw_circle(mid, r * 0.74, Color(0.93, 0.94, 0.86))
		for spot: Array in [[Vector2(-0.24, -0.18), 0.16], [Vector2(0.22, 0.08), 0.21], [Vector2(-0.1, 0.34), 0.1]]:
			draw_circle(mid + spot[0] * r, spot[1] * r, Color(0.74, 0.76, 0.72))
	else:
		draw_circle(mid, r * 0.86, Color(0.12, 0.13, 0.24))
		draw_arc(mid, r * 0.86, 0, TAU, 32, Color(0.55, 0.6, 0.9), 2.0, true)
		draw_circle(mid + Vector2(-0.1, 0) * r, r * 0.5, Color(0.7, 0.74, 0.95))
		draw_circle(mid + Vector2(0.14, -0.16) * r, r * 0.45, Color(0.12, 0.13, 0.24))
