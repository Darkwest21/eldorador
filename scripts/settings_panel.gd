class_name SettingsPanel
extends ColorRect

const SpeedPill := preload("res://scripts/posuvna_pilulka.gd")
## Nastavení. Aktualizace jsou vždycky úplně dole.

signal closed
signal restart_pressed
## Obrana od začátku, osada zůstane.
signal defence_restart
signal menu_pressed
## false = poznámky k verzím, true = nahlásit chybu.
signal report_pressed(bug: bool)

const Zvuk := preload("res://scripts/zvuk.gd")
const Art := preload("res://scripts/art.gd")

var _updater: Updater
var _back: Button
var _again: Button
var _menu_button: Button
var _game_row: HBoxContainer
var _defence_again: Button
var _sure := false
var _pulse: Tween
var _speed_pill: SpeedPill
var _graphics: PanelContainer
var _audio: PanelContainer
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
	_back = _icon_button(head, "ico_close", Vector2(64, 56), 32)
	_back.pressed.connect(close)

	var speeds := _line(box, "ico_set_speed", "Rychlost")
	# Řádek sám není tlačítko, jinak po ťuknutí na slovo jen problikne.
	speeds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_pill = SpeedPill.new()
	_speed_pill.chosen.connect(_set_speed)
	speeds.get_child(0).add_child(_speed_pill)
	_set_speed(Settings.speed)
	var audio := _line(box, "ico_set_sound", "Zvuk a hudba")
	var more := _label(audio.get_child(0), "›", 40)
	more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	audio.pressed.connect(func() -> void: _audio.visible = true)
	_switch_line(box, "ico_set_range", "Dosah jednotek", Settings.show_ranges,
		func(on: bool) -> void: Settings.show_ranges = on)
	_switch_line(box, "ico_set_test", "Testovací režim", Settings.test_mode,
		func(on: bool) -> void: Settings.test_mode = on)
	_switch_line(box, "ico_set_tips", "Tipy pro nováčky", Settings.tips,
		func(on: bool) -> void:
			Settings.tips = on
			# Po zapnutí se herní tipy ukážou znovu.
			Settings.seen_tips = []
			Settings.save_all())
	var graphics := _line(box, "ico_set_gfx", "Grafika")
	var arrow := _label(graphics.get_child(0), "›", 40)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	graphics.pressed.connect(func() -> void: _graphics.visible = true)

	# Dole velké ikony. Vedle nich je místo na další dvě.
	var icons := _row(box)
	_menu_button = _icon_button(icons, "ico_set_menu", Vector2(102, 86), 58)
	for state: String in ["normal", "hover", "pressed"]:
		_menu_button.add_theme_stylebox_override(state, _flat(Color(0.8, 0.5, 0.15) if state == "normal" else Color(0.9, 0.6, 0.22)))
	_menu_button.pressed.connect(func() -> void:
		close()
		menu_pressed.emit())
	_defence_again = _icon_button(icons, "ico_set_restart", Vector2(102, 86), 58)
	for state: String in ["normal", "hover", "pressed"]:
		_defence_again.add_theme_stylebox_override(state, _flat(Color(0.59, 0.29, 0.22) if state == "normal" else Color(0.7, 0.36, 0.26)))
	_defence_again.pressed.connect(func() -> void:
		# Na dvě ťuknutí, ať se rozehraný boj nesmaže omylem.
		if not _sure:
			_sure = true
			_arm_defence(true)
		else:
			close()
			defence_restart.emit())

	# Nová hra se zakládá jen z hlavního menu, tady zůstává skrytá.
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
	_build_audio()


## Po prvním ťuknutí se restart roztáhne, zezlátne, pulzuje a řekne si o druhé.
func _arm_defence(on: bool) -> void:
	if _pulse != null:
		_pulse.kill()
		_pulse = null
	_defence_again.modulate = Color.WHITE
	_defence_again.text = "Ťukni znovu!" if on else ""
	_defence_again.icon = Art.named("ico_check" if on else "ico_set_restart")
	# S nápisem stojí ikonka vlevo, ať se nepřekrývají.
	_defence_again.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if on else HORIZONTAL_ALIGNMENT_CENTER
	_defence_again.custom_minimum_size.x = 360 if on else 102
	_defence_again.add_theme_font_size_override("font_size", 34)
	var normal := Color(0.82, 0.52, 0.12) if on else Color(0.59, 0.29, 0.22)
	for state: String in ["normal", "hover", "pressed"]:
		var style := _flat(normal if state == "normal" else normal.lightened(0.12))
		if on:
			style.set_border_width_all(4)
			style.border_color = Color(1.0, 0.95, 0.75)
		_defence_again.add_theme_stylebox_override(state, style)
	if on:
		_pulse = _defence_again.create_tween().set_loops()
		_pulse.tween_property(_defence_again, "modulate", Color(1.3, 1.25, 1.1), 0.35)
		_pulse.tween_property(_defence_again, "modulate", Color.WHITE, 0.35)


func _icon_button(parent: Node, art: String, size_: Vector2, picture: int) -> Button:
	var button := _button(parent, "")
	button.icon = Art.named(art)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", picture)
	button.custom_minimum_size = size_
	return button


## Řádek nastavení: ikonka, název a vpravo ovládání (v get_child(0)).
func _line(parent: Node, art: String, text: String) -> Button:
	var button := _button(parent, "")
	button.custom_minimum_size = Vector2(0, 58)
	button.add_theme_stylebox_override("normal", _flat(Color(0.2, 0.235, 0.19)))
	button.add_theme_stylebox_override("hover", _flat(Color(0.23, 0.27, 0.22)))
	button.add_theme_stylebox_override("pressed", _flat(Color(0.26, 0.3, 0.24)))
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var picture := TextureRect.new()
	picture.texture = Art.named(art)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(42, 42)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var label := _label(row, text, 26)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return button


func _switch_line(parent: Node, art: String, text: String, on: bool, action: Callable) -> void:
	var button := _line(parent, art, text)
	button.toggle_mode = true
	button.set_pressed_no_signal(on)
	var knob := Control.new()
	knob.custom_minimum_size = Vector2(68, 32)
	knob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.get_child(0).add_child(knob)
	knob.draw.connect(func() -> void:
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.56, 0.84, 0.35) if button.button_pressed else Color(0.36, 0.39, 0.34)
		track.set_corner_radius_all(16)
		knob.draw_style_box(track, Rect2(0, 0, 68, 32))
		knob.draw_circle(Vector2(52 if button.button_pressed else 16, 16), 13.0, Color(0.96, 0.92, 0.82)))
	button.toggled.connect(func(value: bool) -> void:
		knob.queue_redraw()
		action.call(value))


## Podstránka se zvukem: dva posuvníky, na procenta se dá ťuknout a číslo napsat.
func _build_audio() -> void:
	_audio = PanelContainer.new()
	_audio.position = Vector2(290, 8)
	_audio.size = Vector2(700, 704)
	_audio.visible = false
	_audio.add_theme_stylebox_override("panel", _flat(Color(0.16, 0.19, 0.15)))
	add_child(_audio)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24 if side in ["left", "right"] else 10)
	_audio.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	margin.add_child(box)
	var head := _row(box)
	_label(head, "Zvuk a hudba", 34).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := _button(head, "Zpět")
	back.pressed.connect(func() -> void:
		_audio.visible = false
		Settings.save_all())
	_volume(box, "Zvuky hry", Settings.volume_game, func(value: int) -> void: Settings.volume_game = value)
	_volume(box, "Hudba", Settings.volume_music, func(value: int) -> void: Settings.volume_music = value)
	var about := _label(box, "Hudba hraje v boji. Na procenta můžeš ťuknout a napsat číslo.", 22)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _volume(parent: Node, text: String, value: int, action: Callable) -> void:
	_label(parent, text, 28)
	var row := _row(parent)
	row.add_theme_constant_override("separation", 26)
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 1
	slider.value = value
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 60)
	var track := _flat(Color(0.3, 0.35, 0.28))
	var filled := _flat(Color(0.56, 0.84, 0.35))
	for style: StyleBoxFlat in [track, filled]:
		style.content_margin_top = 7
		style.content_margin_bottom = 7
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled)
	for icon: String in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(icon, _knob())
	row.add_child(slider)
	var field := LineEdit.new()
	field.text = "%d %%" % value
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	field.max_length = 5
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size = Vector2(130, 60)
	field.add_theme_font_size_override("font_size", 30)
	row.add_child(field)
	slider.value_changed.connect(func(number: float) -> void:
		action.call(int(number))
		if not field.has_focus():
			field.text = "%d %%" % int(number))
	# Při posouvání ťukne, ať je slyšet, jak to bude nahlas.
	slider.drag_ended.connect(func(_changed: bool) -> void:
		field.release_focus()
		field.text = "%d %%" % int(slider.value)
		Zvuk.play("tap")
		Settings.save_all())
	field.focus_entered.connect(func() -> void:
		field.text = str(int(slider.value))
		field.select_all.call_deferred())
	field.text_changed.connect(func(written: String) -> void:
		if written.strip_edges().trim_suffix("%").strip_edges().is_valid_int():
			slider.value = clampi(written.to_int(), 0, 100))
	var done := func() -> void:
		field.text = "%d %%" % int(slider.value)
		Settings.save_all()
	field.text_submitted.connect(func(_written: String) -> void:
		field.release_focus()
		done.call()
		Zvuk.play("tap"))
	field.focus_exited.connect(done)


## Velké kolečko na posuvníku, ať se dobře chytá prstem.
func _knob() -> Texture2D:
	var image := Image.create(44, 44, false, Image.FORMAT_RGBA8)
	for y in 44:
		for x in 44:
			var far := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(22, 22))
			image.set_pixel(x, y, Color(0.96, 0.92, 0.82, clampf(21.5 - far, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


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
	_sure = false
	_arm_defence(false)
	_defence_again.visible = not from_menu and not village
	_again.text = "Začít hru znovu"
	# Nová hra se zakládá jen z hlavního menu.
	_game_row.visible = false
	_menu_button.visible = not from_menu
	_graphics.visible = false
	_audio.visible = false
	visible = true


func close() -> void:
	visible = false
	Settings.save_all()
	closed.emit()


func _set_speed(value: float) -> void:
	Settings.speed = value
	_speed_pill.show_value(value)


func _show_update() -> void:
	var text := _updater.message
	if _updater.has_offer() and text == "":
		var mb := _updater.offer_mb()
		var size_text := "" if mb <= 0.0 else " (%s MB)" % ("%.1f" % mb).replace(".", ",")
		text = "Je tu nová verze %d%s. %s" % [int(_updater.offer["build"]), size_text, _updater.offer.get("news", "")]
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
