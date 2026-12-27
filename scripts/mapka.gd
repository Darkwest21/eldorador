extends Control
## Malý nákres mapy na kartě výběru: cesta, voda, překážky a zvláštnosti.

var info: Dictionary = {}


func _draw() -> void:
	var tile := Vector2(size.x / 20.0, size.y / 9.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(info["ground"]))
	for route: Array in info["routes"].values():
		var points := PackedVector2Array()
		for point: Array in route:
			points.append(Vector2(point[0], point[1]) * tile)
		draw_polyline(points, Color(info["path"]), tile.y * 1.7)
		for point in points:
			draw_circle(point, tile.y * 0.85, Color(info["path"]))
	for pair: Array in info.get("water", []):
		draw_rect(Rect2(Vector2(pair[0], pair[1]) * tile, tile), Color(0.27, 0.56, 0.75))
	for pair: Array in info.get("ford", []):
		draw_rect(Rect2(Vector2(pair[0], pair[1]) * tile, tile), Color(0.45, 0.68, 0.78))
	for pair: Array in info.get("bridge", []):
		draw_rect(Rect2(Vector2(pair[0], pair[1]) * tile + Vector2(0, 2), tile - Vector2(1, 4)), Color(0.55, 0.37, 0.2))
	for pair: Array in info.get("swamp", []):
		draw_rect(Rect2(Vector2(pair[0], pair[1]) * tile, tile), Color(0.07, 0.17, 0.13))
	for pair: Array in info.get("tar", []):
		draw_rect(Rect2(Vector2(pair[0], pair[1]) * tile, tile), Color(0.09, 0.07, 0.06))
	for blob: Array in info.get("pond", []):
		draw_circle(Vector2(blob[0], blob[1]) * tile, blob[3] / 128.0 * tile.y, Color(0.27, 0.56, 0.75))
	for item: Array in info.get("scenery", []):
		if item[0] in ["tree", "tree2", "birch", "rock"]:
			draw_circle((Vector2(item[1], item[2]) + Vector2(0.5, 0.5)) * tile, tile.y * 0.4, Color(0.75, 0.74, 0.7) if item[0] == "rock" else Color(0.16, 0.35, 0.14))
	for item: Array in info.get("obstacles", []):
		var color := Color(0.16, 0.35, 0.14)
		if item[0] in ["rock", "redrock", "bones", "lebky", "hrob_1", "hrob_2"]:
			color = Color(0.75, 0.74, 0.7)
		elif item[0] == "ore":
			color = Color(0.85, 0.5, 0.25)
		elif item[0] in ["log", "stump", "drytree", "strasidlo_1", "strasidlo_2", "strasidlo_3"]:
			color = Color(0.4, 0.26, 0.13)
		draw_circle((Vector2(item[1], item[2]) + Vector2(0.5, 0.5)) * tile, tile.y * 0.36, color)
	for item: Array in info.get("decor", []):
		var side: float = item[3] / 64.0 * tile.y
		draw_texture_rect(preload("res://scripts/art.gd").named(item[0]), Rect2(Vector2(item[1], item[2]) * tile - Vector2(side, side) / 2.0, Vector2(side, side)), false)
	if info.has("tunnel"):
		for pair: Array in info["tunnel"]:
			draw_rect(Rect2(Vector2(pair[0], pair[1]) * tile, tile), Color(0.52, 0.48, 0.42))
	draw_texture_rect(preload("res://scripts/art.gd").named("camp"), Rect2(Vector2(info["camp"][0], info["camp"][1]) * tile, tile * 1.7), false)
