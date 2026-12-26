extends Control
## Obrázek na kartě v menu "Nová hra": 0 = celá hra, 1 = jen obrana, 2 = jen osada.

const CREAM := Color(0.96, 0.93, 0.84)
const NAMES := ["Celá hra", "Jen obrana", "Jen osada"]
const Art := preload("res://scripts/art.gd")

var kind := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw() -> void:
	var w := size.x - 32.0
	if kind == 0:
		_village(Rect2(16, 16, w, 200))
		_defence(Rect2(16, 228, w, 176))
	elif kind == 1:
		_defence(Rect2(16, 16, w, 388))
	else:
		_village(Rect2(16, 16, w, 388))
	var font := ThemeDB.fallback_font
	var at := Vector2(0, size.y - 40)
	draw_string_outline(font, at, NAMES[kind], HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, 6, Color(0, 0, 0, 0.55))
	draw_string(font, at, NAMES[kind], HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, CREAM)


func _ground(r: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(18)
	draw_style_box(style, r)


func _art(art_name: String, at: Vector2, side: float) -> void:
	draw_texture_rect(Art.named(art_name), Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)


func _shadow(at: Vector2, radius: float) -> void:
	draw_set_transform(at, 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)


func _village(r: Rect2) -> void:
	_ground(r, Color(0.36, 0.56, 0.27))
	var w := r.size.x
	var h := r.size.y
	for spot: Array in [[0.16, 0.24, "tree"], [0.84, 0.22, "tree2"], [0.85, 0.72, "birch"]]:
		var at: Vector2 = r.position + Vector2(w * spot[0], h * spot[1])
		var tree: float = minf(w * 0.26, h * 0.4)
		_shadow(at + Vector2(0, tree * 0.4), tree * 0.3)
		_art(spot[2], at, tree)
	var c := r.position + Vector2(w * 0.48, h * 0.48)
	var big := minf(w * 0.5, h * 0.66)
	_shadow(c + Vector2(0, big * 0.34), big * 0.4)
	_art("tent", c, big)
	_art("man", c + Vector2(-big * 0.42, big * 0.36), big * 0.5)
	_art("woman", c + Vector2(big * 0.34, big * 0.4), big * 0.5)


func _defence(r: Rect2) -> void:
	_ground(r, Color(0.33, 0.52, 0.25))
	var w := r.size.x
	var h := r.size.y
	draw_rect(Rect2(r.position + Vector2(0, h * 0.56), Vector2(w, h * 0.24)), Color(0.72, 0.6, 0.4))
	var side := minf(w * 0.24, h * 0.34)
	_art("stone", r.position + Vector2(w * 0.3, h * 0.32), side)
	_art("club", r.position + Vector2(w * 0.7, h * 0.32), side)
	_art("wolf_0", r.position + Vector2(w * 0.24, h * 0.68), side)
	_art("wolf_3", r.position + Vector2(w * 0.55, h * 0.66), side)
	_art("camp", r.position + Vector2(w * 0.84, h * 0.68), side * 1.1)
