extends Control
## Čísla jednotky v bublině po podržení: meč = poškození, kruh = dosah, blesk = útoků za sekundu.

const Sila := preload("res://scripts/sila.gd")
const CREAM := Color(0.96, 0.93, 0.84)
const SIZE := 30

var _values: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(352, 50)


func put(values: Array) -> void:
	_values = values
	queue_redraw()


func _draw() -> void:
	if _values.size() < 3:
		return
	var font := ThemeDB.fallback_font
	var mid := size.y / 2.0
	var wide := 0.0
	var parts: Array[float] = []
	for value: String in _values:
		parts.append(36.0 + font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x)
		wide += parts.back()
	var gap := 28.0
	var x := (size.x - wide - gap * 2.0) / 2.0
	for i in 3:
		Sila.icon(self, i, Vector2(x + 13, mid))
		draw_string(font, Vector2(x + 36, mid + 11), _values[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, CREAM)
		x += parts[i] + gap
