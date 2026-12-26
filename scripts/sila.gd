extends Control
## Proužek vedle tlačítek: zranění a dosah teď a po vylepšení, tečky = úroveň.

const CREAM := Color(0.96, 0.93, 0.84)
const GREEN := Color(0.55, 0.9, 0.35)
const GOLD := Color(1.0, 0.8, 0.27)

var _damage: Array[String] = []
var _range: Array[String] = []
var _level := 1
var _max := 4


func _ready() -> void:
	custom_minimum_size = Vector2(560, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_unit(unit: Unit) -> void:
	var data := unit.data
	_level = unit.level
	_max = data.max_level
	_damage = [_number(unit.damage())]
	_range = [_number(unit.attack_range())]
	if unit.can_upgrade():
		# Kolik to bude po dalším vylepšení (i s tím, co vyzkoumala knihovna).
		var factor := unit.damage() / maxf(1.0 + data.damage_per_level * (_level - 1), 0.001)
		_damage.append(_number(factor * (1.0 + data.damage_per_level * _level)))
		_range.append(_number(unit.attack_range() + data.range_per_level * Unit.boost_of(data)))
	queue_redraw()


func _number(value: float) -> String:
	var text := "%.1f" % value
	return text.trim_suffix(".0").replace(".", ",")


func _draw() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.165, 0.188, 0.172)
	style.border_color = Color(0.35, 0.38, 0.34)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	var mid := size.y / 2.0
	# Meč = zranění.
	draw_line(Vector2(21, mid + 11), Vector2(44, mid - 12), Color(0.85, 0.86, 0.87), 6.0, true)
	draw_line(Vector2(21, mid + 1), Vector2(31, mid + 11), Color(0.75, 0.55, 0.28), 5.0, true)
	draw_circle(Vector2(20, mid + 12), 3.5, Color(0.75, 0.55, 0.28))
	_values(56, _damage)
	# Kruh se středem = dosah.
	draw_arc(Vector2(264, mid), 13, 0, TAU, 32, CREAM, 3.0, true)
	draw_circle(Vector2(264, mid), 4, CREAM)
	_values(286, _range)
	for i in _max:
		var color := GOLD if i < _level else (GREEN if i == _level else Color(0.31, 0.33, 0.31))
		draw_circle(Vector2(size.x - 20 - (_max - 1 - i) * 20, mid), 7, color)


func _values(x: float, values: Array[String]) -> void:
	var font := ThemeDB.fallback_font
	var base := size.y / 2.0 + 11.0
	var mid := size.y / 2.0
	for i in values.size():
		draw_string(font, Vector2(x, base), values[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, CREAM if i == 0 else GREEN)
		x += font.get_string_size(values[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 8
		if i + 1 < values.size():
			draw_line(Vector2(x, mid + 1), Vector2(x + 22, mid + 1), GREEN, 4.0, true)
			draw_polyline(PackedVector2Array([Vector2(x + 14, mid - 7), Vector2(x + 23, mid + 1), Vector2(x + 14, mid + 9)]), GREEN, 4.0, true)
			x += 32
