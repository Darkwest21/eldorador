class_name SettingsPanel
extends ColorRect
## Nastavení. Aktualizace jsou vždycky úplně dole.

signal closed
signal restart_pressed
## Obrana od začátku, osada zůstane.
signal defence_restart
signal menu_pressed
## false = poznámky k verzím, true = nahlásit chybu.
signal report_pressed(bug: bool)

const Zvuk := preload("res://scripts/zvuk.gd")

var _updater: Updater
var _back: Button
var _again: Button
var _menu_button: Button
var _game_row: HBoxContainer
var _defence_again: Button
var _speed_buttons: Array[Button] = []
var _graphics: PanelContainer
var _fps_free: Button
var _fps_field: LineEdit
var _fps_note: Label
var _picture_buttons: Array[Button] = []
var _update_text: Label
var _update_button: Button
var _check_button: Button


func setup(updater: Updater) -> void:
	_updater = updater
	color = Color(0, 0, 0, 0.8)
	size = Vector2(1280, 720)
	visible = false

	var panel := PanelContainer.new()
	panel.position = Vector2(290, 8)
	panel.size = Vector2(700, 704)
	panel.add_theme_stylebox_override("panel", _flat(Color(0.16, 0.19, 0.15)))
	add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24 if side in ["left", "right"] else 10)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	margin.add_child(box)

	var head := _row(box)
	_label(head, "Nastavení", 34).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Kulaté "i" jsou novinky, "!" nahlášení chyby.
	for item: Array in [["i", false, Color(0.25, 0.42, 0.62)], ["!", true, Color(0.66, 0.3, 0.2)]]:
		var round_button := _button(head, item[0])
		round_button.custom_minimum_size = Vector2(56, 56)
		round_button.add_theme_font_size_override("font_size", 32)
		for state: String in ["normal", "hover", "pressed"]:
			var style := _flat(item[2] if state == "normal" else (item[2] as Color).lightened(0.2))
			style.set_corner_radius_all(28)
			style.set_border_width_all(3)
			style.border_color = Color(0.95, 0.9, 0.75)
			style.content_margin_left = 0
			style.content_margin_right = 0
			round_button.add_theme_stylebox_override(state, style)
		var bug: bool = item[1]
		round_button.pressed.connect(func() -> void: report_pressed.emit(bug))
	_back = _button(head, "Zpět do hry")
	_back.pressed.connect(close)

	var speeds := _row(box)
	_label(speeds, "Rychlost hry", 26).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for value in [1, 2, 3]:
		var button := _button(speeds, "%d×" % value)
		button.toggle_mode = true
		button.pressed.connect(_set_speed.bind(value))
		_speed_buttons.append(button)
	_set_speed(Settings.speed)

	_switch(box, "Zvuky", Settings.sound,
		func(on: bool) -> void: Settings.sound = on)
	# Hlavní menu hned pod zvuky, velké a oranžové, ať se nehledá. Vedle něj grafika.
	var middle := _row(box)
	var menu := _button(middle, "Hlavní menu")
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var graphics := _button(middle, "Grafika")
	graphics.custom_minimum_size = Vector2(180, 54)
	graphics.pressed.connect(func() -> void: _graphics.visible = true)
	menu.custom_minimum_size.y = 54
	menu.add_theme_font_size_override("font_size", 30)
	for state: String in ["normal", "hover", "pressed"]:
		var style := _flat(Color(0.8, 0.5, 0.15) if state == "normal" else Color(0.9, 0.6, 0.22))
		style.set_border_width_all(3)
		style.border_color = Color(0.98, 0.9, 0.68)
		menu.add_theme_stylebox_override(state, style)
	menu.pressed.connect(func() -> void:
		close()
		menu_pressed.emit())
	_menu_button = menu
	_switch(box, "Ukazovat dosah všech jednotek", Settings.show_ranges,
		func(on: bool) -> void: Settings.show_ranges = on)
	_switch(box, "Testovací režim (vše odemčené, neukládá se)", Settings.test_mode,
		func(on: bool) -> void: Settings.test_mode = on)
	_game_row = _row(box)
	var again := _button(_game_row, "Začít hru znovu")
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_again = again
	again.pressed.connect(func() -> void:
		# Smaže uloženou hru, proto na dvě ťuknutí.
		if again.text == "Začít hru znovu":
			again.text = "Opravdu smazat?"
		else:
			restart_pressed.emit())

	_defence_again = _button(box, "Restart obrany")
	_defence_again.pressed.connect(func() -> void:
		# Na dvě ťuknutí, ať se rozehraný boj nesmaže omylem.
		if _defence_again.text == "Restart obrany":
			_defence_again.text = "Opravdu začít znovu?"
		else:
			close()
			defence_restart.emit())

	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(space)
	box.add_child(HSeparator.new())

	if _updater.is_supported():
		_switch(box, "Hledat aktualizace jednou denně", Settings.auto_update,
			func(on: bool) -> void: Settings.auto_update = on)
	_update_text = _label(box, "", 22)
	_update_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_update_button = _button(box, "Aktualizovat")
	_update_button.pressed.connect(_updater.install)
	var bottom := _row(box)
	_label(bottom, "Verze %d" % Version.BUILD, 22).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_check_button = _button(bottom, "Zkontrolovat aktualizaci")
	_check_button.visible = _updater.is_supported()
	_check_button.pressed.connect(_updater.check)
	_updater.changed.connect(_show_update)
	_show_update()
	_build_graphics()


## Podstránka s grafikou přes celé nastavení.
func _build_graphics() -> void:
	_graphics = PanelContainer.new()
	_graphics.position = Vector2(290, 8)
	_graphics.size = Vector2(700, 704)
	_graphics.visible = false
	_graphics.add_theme_stylebox_override("panel", _flat(Color(0.16, 0.19, 0.15)))
	add_child(_graphics)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24 if side in ["left", "right"] else 10)
	_graphics.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	margin.add_child(box)
	var head := _row(box)
	_label(head, "Grafika", 34).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := _button(head, "Zpět")
	back.pressed.connect(func() -> void: _graphics.visible = false)

	_label(box, "Snímky za sekundu (FPS)", 28)
	var row := _row(box)
	_fps_free = _button(row, "Neomezené")
	_fps_free.toggle_mode = true
	_fps_free.custom_minimum_size = Vector2(220, 60)
	_fps_free.pressed.connect(func() -> void: _set_fps(0))
	_fps_field = LineEdit.new()
	_fps_field.placeholder_text = "číslo"
	_fps_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_fps_field.max_length = 3
	_fps_field.custom_minimum_size = Vector2(160, 60)
	_fps_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps_field.add_theme_font_size_override("font_size", 30)
	row.add_child(_fps_field)
	var apply := _button(row, "Zamknout")
	apply.custom_minimum_size = Vector2(180, 60)
	apply.pressed.connect(func() -> void: _set_fps(_fps_field.text.to_int()))
	_fps_field.text_submitted.connect(func(text: String) -> void: _set_fps(text.to_int()))
	_fps_note = _label(box, "", 22)
	_fps_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_label(box, "Obraz", 28)
	var picture := _row(box)
	for item: Array in [["Úsporný (plynulejší)", true], ["Ostrý", false]]:
		var button := _button(picture, item[0])
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(300, 60)
		var light: bool = item[1]
		button.pressed.connect(func() -> void: _set_picture(light))
		_picture_buttons.append(button)
	var about := _label(box, "Úsporný kreslí v nižším rozlišení, telefon má o dost méně práce.", 22)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_fps(Settings.fps_limit)
	_set_picture(Settings.light_picture)


func _set_fps(value: int) -> void:
	Settings.fps_limit = 0 if value <= 0 else clampi(value, 15, 240)
	_fps_free.button_pressed = Settings.fps_limit == 0
	_fps_field.text = "" if Settings.fps_limit == 0 else str(Settings.fps_limit)
	_fps_field.release_focus()
	_fps_note.text = "Bez omezení: kolik zvládne displej a telefon." if Settings.fps_limit == 0 else "Zamknuto na %d FPS (15 až 240)." % Settings.fps_limit
	Engine.max_fps = Settings.fps_limit
	Settings.save_all()


func _set_picture(light: bool) -> void:
	Settings.light_picture = light
	for i in _picture_buttons.size():
		_picture_buttons[i].button_pressed = (i == 0) == light
	if is_inside_tree():
		Settings.apply_graphics(get_window())
	Settings.save_all()


func open(from_menu: bool = false, village: bool = false) -> void:
	_defence_again.text = "Restart obrany"
	_defence_again.visible = not from_menu and not village
	_again.text = "Začít hru znovu"
	_back.text = "Zpět" if from_menu else "Zpět do hry"
	# Nová hra se zakládá jen z hlavního menu.
	_game_row.visible = false
	_menu_button.visible = not from_menu
	_graphics.visible = false
	visible = true


func close() -> void:
	visible = false
	Settings.save_all()
	closed.emit()


func _set_speed(value: int) -> void:
	Settings.speed = value
	for i in _speed_buttons.size():
		_speed_buttons[i].button_pressed = i + 1 == value


func _show_update() -> void:
	var text := _updater.message
	if _updater.has_offer() and text == "":
		text = "Je tu nová verze %d. %s" % [int(_updater.offer["build"]), _updater.offer.get("news", "")]
	_update_text.text = text
	_update_text.visible = text != ""
	_update_button.visible = _updater.has_offer() and not _updater.busy
	_check_button.disabled = _updater.busy


func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row


func _label(parent: Node, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _button(parent: Node, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(88, 52)
	button.add_theme_font_size_override("font_size", 24)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", _flat(Color(0.3, 0.35, 0.28)))
	button.add_theme_stylebox_override("hover", _flat(Color(0.35, 0.41, 0.33)))
	button.add_theme_stylebox_override("pressed", _flat(Color(0.75, 0.5, 0.15)))
	button.add_theme_stylebox_override("disabled", _flat(Color(0.2, 0.23, 0.19)))
	button.pressed.connect(func() -> void: Zvuk.play("tap"))
	parent.add_child(button)
	return button


func _flat(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(8)
	style.content_margin_left = 16
	style.content_margin_right = 16
	return style


func _switch(parent: Node, text: String, on: bool, action: Callable) -> void:
	var button := CheckButton.new()
	button.text = text
	button.button_pressed = on
	button.custom_minimum_size = Vector2(0, 44)
	button.add_theme_font_size_override("font_size", 26)
	button.focus_mode = Control.FOCUS_NONE
	button.toggled.connect(action)
	parent.add_child(button)
