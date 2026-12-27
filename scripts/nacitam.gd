extends CanvasLayer
## Závoj "Načítám…" přes celou obrazovku: ukáže se před novým sestavením hry a zmizí,
## až je hotovo, ať je po ťuknutí hned vidět, že se něco děje.

const NAME := "Nacitam"

var _box: Control


func _init() -> void:
	name = NAME
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = Control.new()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_box)
	var shade := ColorRect.new()
	shade.color = Color(0.07, 0.09, 0.07, 0.94)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.add_child(shade)
	var text := Label.new()
	text.text = "Načítám…"
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 56)
	text.add_theme_color_override("font_color", Color(1.0, 0.8, 0.27))
	_box.add_child(text)


## Hra je sestavená: chvíli počká a plynule odhalí obraz.
func leave() -> void:
	name = "NacitamPryc"
	await get_tree().process_frame
	await get_tree().process_frame
	var tween := create_tween()
	tween.tween_property(_box, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)
