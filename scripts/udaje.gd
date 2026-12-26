extends Control
## Čísla v bublině po podržení: meč = poškození, kruh = dosah, blesk = útoků za sekundu, tlapa = zpomalení.

const Sila := preload("res://scripts/sila.gd")
const CREAM := Color(0.96, 0.93, 0.84)
const SIZE := 30

## Dvojice [ikonka, číslo].
var _values: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(352, 50)


## Jednotka pošle tři čísla (poškození, dosah, rychlost), past rovnou dvojice [ikonka, číslo].
func put(values: Array) -> void:
	_values = []
	for i in values.size():
		_values.append([i, values[i]] if values[i] is String else values[i])
	queue_redraw()


func _draw() -> void:
	if _values.is_empty():
		return
	var font := ThemeDB.fallback_font
	var mid := size.y / 2.0
	var wide := 0.0
	var parts: Array[float] = []
	for value: Array in _values:
		# Tlapa je širší než ostatní ikonky.
		parts.append((44.0 if value[0] == 3 else 36.0) + font.get_string_size(value[1], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x)
		wide += parts.back()
	var gap := 28.0
	var x := (size.x - wide - gap * (_values.size() - 1)) / 2.0
	for i in _values.size():
		var pad := 44.0 if _values[i][0] == 3 else 36.0
		Sila.icon(self, _values[i][0], Vector2(x + 13, mid))
		draw_string(font, Vector2(x + pad, mid + 11), _values[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, CREAM)
		x += parts[i] + gap
