extends Control
## Rychlost jako posuvná pilulka: ťukni na číslo nebo táhni, oranžový jezdec tam sjede.

signal chosen(value: float)

const Settings := preload("res://scripts/settings.gd")

## Kde jezdec je (v pořadí rychlostí, i mezi dvěma).
var _at := 0.0
var _to := 0
var _held := false


func _ready() -> void:
	custom_minimum_size = Vector2(392, 46)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP


func show_value(value: float) -> void:
	_to = maxi(Settings.SPEEDS.find(value), 0)
	if not is_visible_in_tree():
		_at = _to
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
		if _held:
			_pick(event.position.x)
		accept_event()
	elif event is InputEventMouseMotion and _held:
		_pick(event.position.x)
		accept_event()


func _pick(x: float) -> void:
	var i := clampi(int(x / (size.x / Settings.SPEEDS.size())), 0, Settings.SPEEDS.size() - 1)
	if i != _to:
		chosen.emit(Settings.SPEEDS[i])


func _process(delta: float) -> void:
	if not is_equal_approx(_at, _to):
		# Rychlost hry nesmí měnit, jak rychle jezdec jede.
		_at = move_toward(_at, _to, delta / maxf(Engine.time_scale, 0.01) * 14.0)
		queue_redraw()


func _draw() -> void:
	var step := size.x / Settings.SPEEDS.size()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.13, 0.17, 0.12)
	back.set_corner_radius_all(int(size.y / 2.0))
	draw_style_box(back, Rect2(Vector2.ZERO, size))
	var knob := StyleBoxFlat.new()
	knob.bg_color = Color(0.77, 0.51, 0.15)
	knob.border_color = Color(0.96, 0.91, 0.8)
	knob.set_border_width_all(3)
	knob.set_corner_radius_all(int(size.y / 2.0))
	draw_style_box(knob, Rect2(_at * step + 1.0, 3.0, step - 2.0, size.y - 6.0))
	var font := get_theme_default_font()
	for i in Settings.SPEEDS.size():
		var text := ("%s×" % str(Settings.SPEEDS[i]).trim_suffix(".0")).replace(".", ",")
		var picked := i == _to
		var letters := 22 if picked else 19
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		var at := Vector2((i + 0.5) * step - wide / 2.0, size.y / 2.0 + letters * 0.36)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters,
				Color.WHITE if picked else Color(0.8, 0.82, 0.76))
