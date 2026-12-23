class_name Hud
extends CanvasLayer

signal build_selected(data: Resource)
signal next_wave_pressed
signal restart_pressed

var _food: Label
var _lives: Label
var _wave: Label
var _next: Button
var _over: Control
var _over_text: Label
var _build_buttons: Array[Button] = []


func setup(config: GameConfig) -> void:
	var top := _row(Vector2(16, 8))
	_food = _label(top)
	_lives = _label(top)
	_wave = _label(top)
	_next = _button(top, "Další vlna")
	_next.pressed.connect(func() -> void: next_wave_pressed.emit())

	var bottom := _row(Vector2(16, 656))
	for data in config.units + config.traps:
		var button := _button(bottom, "%s (%d)" % [data.display_name, data.cost])
		button.toggle_mode = true
		button.pressed.connect(_on_build_pressed.bind(button, data))
		_build_buttons.append(button)

	_over = ColorRect.new()
	(_over as ColorRect).color = Color(0, 0, 0, 0.75)
	_over.size = Vector2(1280, 720)
	_over.visible = false
	add_child(_over)
	var box := VBoxContainer.new()
	box.position = Vector2(440, 270)
	box.custom_minimum_size = Vector2(400, 0)
	_over.add_child(box)
	_over_text = _label(box)
	_over_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(box, "Hrát znovu").pressed.connect(func() -> void: restart_pressed.emit())


func set_food(value: int) -> void:
	_food.text = "Jídlo: %d" % value


func set_lives(value: int) -> void:
	_lives.text = "Základna: %d" % value


func set_wave(number: int, countdown: float, spawning: bool) -> void:
	_wave.text = "Vlna: %d" % number
	_next.disabled = spawning
	_next.text = "Další vlna (%d s)" % ceili(countdown) if countdown >= 0.0 else "Další vlna"


func show_game_over(wave: int) -> void:
	_over_text.text = "Konec hry\nDošel(a) jsi do vlny %d" % wave
	_over.visible = true


func _on_build_pressed(button: Button, data: Resource) -> void:
	for other in _build_buttons:
		if other != button:
			other.button_pressed = false
	build_selected.emit(data if button.button_pressed else null)


func _row(pos: Vector2) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.position = pos
	row.add_theme_constant_override("separation", 32)
	add_child(row)
	return row


func _label(parent: Node) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 28)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _button(parent: Node, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(200, 56)
	button.add_theme_font_size_override("font_size", 24)
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button
