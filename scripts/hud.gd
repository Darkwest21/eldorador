class_name Hud
extends CanvasLayer

signal build_selected(data: Resource)
signal next_wave_pressed
signal upgrade_pressed
signal restart_pressed
signal settings_opened
signal settings_closed

var _food: Label
var _lives: Label
var _wave: Label
var _next: Button
var _hint: Label
var _upgrade: Button
var _gear: GearButton
var _panel: SettingsPanel
var _over: Control
var _over_text: Label
var _build_buttons: Array[Button] = []


func setup(config: GameConfig, updater: Updater) -> void:
	# Rozhraní musí reagovat i při zastavené hře.
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	_upgrade = _button(bottom, "Vylepšit")
	_upgrade.visible = false
	_upgrade.pressed.connect(func() -> void: upgrade_pressed.emit())
	_hint = _label(bottom)

	_gear = GearButton.new()
	_gear.position = Vector2(1200, 8)
	_gear.custom_minimum_size = Vector2(64, 56)
	_gear.focus_mode = Control.FOCUS_NONE
	_gear.pressed.connect(_open_settings)
	add_child(_gear)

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

	_panel = SettingsPanel.new()
	add_child(_panel)
	_panel.setup(updater)
	_panel.closed.connect(func() -> void: settings_closed.emit())
	_panel.restart_pressed.connect(func() -> void: restart_pressed.emit())
	updater.changed.connect(func() -> void: _gear.highlight = updater.has_offer())


## Tlačítko Zpět v telefonu zavře nastavení, jinak hru.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _panel != null and _panel.visible:
			_panel.close()
		else:
			get_tree().quit()


func set_hint(text: String) -> void:
	_hint.text = text


## Tlačítko vylepšení pro vybranou jednotku, null = schovat.
func show_upgrade(unit: Unit) -> void:
	_upgrade.visible = unit != null
	if unit == null:
		return
	_upgrade.disabled = not unit.can_upgrade()
	_upgrade.text = "Vylepšit (%d)" % unit.upgrade_price() if unit.can_upgrade() else "Nejvyšší úroveň"
	set_hint("%s, úroveň %d" % [unit.data.display_name, unit.level])


func set_food(value: int) -> void:
	_food.text = "Jídlo: %d" % value


func set_lives(value: int) -> void:
	_lives.text = "Základna: %d" % value


func set_wave(number: int, countdown: float, spawning: bool) -> void:
	_wave.text = "Vlna: %d" % number
	_next.disabled = spawning
	_next.text = "Další vlna (%d s)" % ceili(countdown) if countdown >= 0.0 and Settings.auto_wave else "Další vlna"


func show_game_over(wave: int) -> void:
	_over_text.text = "Konec hry\nDošel(a) jsi do vlny %d" % wave
	_over.visible = true


func _open_settings() -> void:
	_panel.open()
	settings_opened.emit()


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
