class_name Hud
extends CanvasLayer

signal build_selected(data: Resource)
signal next_wave_pressed
signal upgrade_pressed
signal evolve_pressed
signal recruit_pressed(art: String)
signal eko_build(kind: String)
signal restart_pressed
signal menu_pressed
## Hráč si v menu vybral, kam jde: boj, nebo osada.
signal game_requested(village: bool)
signal settings_opened
signal settings_closed

const EKO := preload("res://scripts/eko.gd")
const MENU_SHOW := preload("res://scripts/menu_show.gd")

var _food: Label
var _lives: Label
var _wave: Label
var _next: Button
var _hint: Label
var _upgrade: Button
var _in_village: bool = false
var _wood: Label
var _branches: Label
var _battle_row: HBoxContainer
var _eko_row: HBoxContainer
var _eko_hint: Label
var _recruit_row: HBoxContainer
var _recruit_buttons: Array[Button] = []
var _eko_buttons: Dictionary = {}
var _evolve: Button
var _shown: Node2D
var _wave_number: int = 0
var _gear: GearButton
var _panel: SettingsPanel
var _over: Control
var _over_text: Label
var _menu: Control
var _defence: Button
var _village: Button
var _new_game: Button
var _menu_settings: Button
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

	_wood = _label(top)
	_wood.visible = false
	_branches = _label(top)
	_branches.visible = false
	set_branches(0)
	# Mezi bojem a osadou se přechází jen přes menu.
	var menu_button := _button(top, "Menu")
	menu_button.custom_minimum_size = Vector2(130, 56)
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())

	var bottom := _row(Vector2(16, 656))
	_battle_row = bottom
	bottom.position.y = 652
	bottom.add_theme_constant_override("separation", 12)
	for data in config.units + config.traps:
		var button := _button(bottom, "%s\n%d" % [data.display_name, data.cost])
		button.custom_minimum_size = Vector2(158, 64)
		button.add_theme_font_size_override("font_size", 21)
		button.toggle_mode = true
		button.pressed.connect(_on_build_pressed.bind(button, data))
		_build_buttons.append(button)
	_upgrade = _button(bottom, "Vylepšit")
	_upgrade.visible = false
	_upgrade.pressed.connect(func() -> void: upgrade_pressed.emit())
	_evolve = _button(bottom, "Vývoj")
	_evolve.visible = false
	_evolve.pressed.connect(func() -> void: evolve_pressed.emit())
	_hint = _hint_label()

	_eko_row = _row(Vector2(16, 656))
	_eko_row.visible = false
	for kind in ["sawmill", "farm", "house", "townhall", "lodge"]:
		var button := _button(_eko_row, "")
		button.pressed.connect(func() -> void: eko_build.emit(kind))
		_eko_buttons[kind] = button
	_recruit_row = _row(Vector2(16, 656))
	_recruit_row.visible = false
	for art in ["worker", "gatherer"]:
		var button := _button(_recruit_row, "")
		button.pressed.connect(func() -> void: recruit_pressed.emit(art))
		_recruit_buttons.append(button)
	var back := _button(_recruit_row, "Zpět")
	back.pressed.connect(func() -> void: set_recruit(""))
	_eko_hint = _hint_label()
	_eko_hint.visible = false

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
	_button(box, "Hlavní menu").pressed.connect(func() -> void: menu_pressed.emit())

	_build_menu()

	_panel = SettingsPanel.new()
	add_child(_panel)
	_panel.setup(updater)
	_panel.closed.connect(func() -> void: settings_closed.emit())
	_panel.restart_pressed.connect(func() -> void: restart_pressed.emit())
	_panel.menu_pressed.connect(func() -> void: menu_pressed.emit())
	updater.changed.connect(func() -> void:
		_gear.highlight = updater.has_offer()
		_menu_settings.text = "Nastavení (nová verze)" if updater.has_offer() else "Nastavení")


func _paint(button: Button, main_one: bool) -> void:
	var fill := Color(0.72, 0.5, 0.16) if main_one else Color(0.22, 0.27, 0.23)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = fill.lightened(0.12) if state != "normal" else fill
		style.set_corner_radius_all(14)
		style.border_width_bottom = 4
		style.border_color = fill.darkened(0.4)
		button.add_theme_stylebox_override(state, style)


## Úvodní menu. Leží pod nastavením, takže nastavení se otevírá nad ním.
## Vlevo tlačítka, vpravo animace, která je nepřekrývá.
func _build_menu() -> void:
	_menu = Control.new()
	_menu.size = Vector2(1280, 720)
	_menu.visible = false
	add_child(_menu)
	_menu.add_child(MENU_SHOW.new())
	# Panel je přidaný po animaci, takže leží nad ní.
	var side := ColorRect.new()
	side.color = Color(0.11, 0.129, 0.118)
	side.size = Vector2(440, 720)
	_menu.add_child(side)
	var edge := ColorRect.new()
	edge.color = Color(0.92, 0.75, 0.39)
	edge.position = Vector2(440, 0)
	edge.size = Vector2(5, 720)
	_menu.add_child(edge)
	var icon := TextureRect.new()
	icon.texture = preload("res://art/ikona.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(155, 36)
	icon.size = Vector2(130, 130)
	_menu.add_child(icon)
	var title := _label(_menu)
	title.text = "Věžář"
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_color", Color(0.953, 0.933, 0.894))
	title.position = Vector2(0, 172)
	title.size = Vector2(440, 96)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := VBoxContainer.new()
	box.position = Vector2(40, 290)
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 12)
	_menu.add_child(box)
	_defence = _button(box, "Obrana")
	_defence.pressed.connect(func() -> void:
		hide_menu()
		game_requested.emit(false))
	_village = _button(box, "Osada")
	_village.pressed.connect(func() -> void:
		hide_menu()
		game_requested.emit(true))
	_new_game = _button(box, "Nová hra")
	_new_game.pressed.connect(func() -> void:
		# Začít čistě, ale až po druhém ťuknutí.
		if _new_game.text == "Nová hra" and _defence.visible:
			_new_game.text = "Opravdu? Smaže uloženou hru"
		else:
			restart_pressed.emit())
	_menu_settings = _button(box, "Nastavení")
	_menu_settings.pressed.connect(_open_settings)
	var quit := _button(box, "Konec")
	quit.pressed.connect(func() -> void: get_tree().quit())
	for button: Button in box.get_children():
		button.custom_minimum_size = Vector2(360, 62)
		button.add_theme_font_size_override("font_size", 26)
		_paint(button, false)
	var version := _label(_menu)
	version.text = "Verze " + Version.NAME
	version.add_theme_font_size_override("font_size", 18)
	version.add_theme_color_override("font_color", Color(0.56, 0.62, 0.57))
	version.position = Vector2(40, 680)


## saved = je co ztratit, over = hra skončila porážkou (zbývá jen nová).
func show_menu(saved: bool, over: bool = false) -> void:
	_new_game.text = "Nová hra"
	_new_game.visible = saved or over
	_defence.visible = not over
	_village.visible = not over
	# Zlaté je to, co člověk nejspíš chce zmáčknout.
	_paint(_defence, true)
	_paint(_village, true)
	_paint(_new_game, over)
	_over.visible = false
	_menu.visible = true


func hide_menu() -> void:
	_menu.visible = false


func menu_open() -> bool:
	return _menu.visible


## Tlačítko Zpět v telefonu: zavře nastavení, ze hry jde do menu, z menu ven.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _panel != null and _panel.visible:
			_panel.close()
		elif _menu.visible:
			get_tree().quit()
		else:
			menu_pressed.emit()


func set_hint(text: String) -> void:
	_hint.text = text


## Tlačítka pro vybranou jednotku nebo past, null = schovat.
func show_upgrade(unit: Node2D) -> void:
	# U vybrané jednotky je dole jen vylepšení, stavění se vrátí po ťuknutí vedle.
	_shown = unit
	_upgrade.visible = unit is Unit
	_refresh_evolve()
	for button in _build_buttons:
		button.visible = unit == null
	if unit == null:
		return
	if not unit is Unit:
		set_hint(unit.data.display_name)
		return
	_upgrade.disabled = not unit.can_upgrade()
	_upgrade.text = "Vylepšit (%d)" % unit.upgrade_price() if unit.can_upgrade() else "Nejvyšší úroveň"
	set_hint("%s, úroveň %d" % [unit.data.display_name, unit.level])


func _refresh_evolve() -> void:
	var next: Resource = _shown.data.evolves_to if _shown != null else null
	_evolve.visible = next != null
	if next == null:
		return
	var open: bool = _shown.can_evolve(_wave_number)
	_evolve.disabled = not open
	_evolve.text = "Vývoj: %s (%d)" % [next.display_name, _shown.data.evolve_cost] if open \
		else "%s od vlny %d" % [next.display_name, _shown.data.evolve_wave]


func show_eko(on: bool) -> void:
	_in_village = on
	for node in [_lives, _wave, _next, _battle_row, _hint]:
		node.visible = not on
	_wood.visible = on
	_branches.visible = on
	_eko_row.visible = on
	_recruit_row.visible = false
	_eko_hint.visible = on


func set_eko(wood: int) -> void:
	_wood.text = "Dřevo: %d" % wood
	_eko_buttons["sawmill"].text = "Pila (2 dřeva)"
	_eko_buttons["farm"].text = "Farma (5 dřeva)"
	_eko_buttons["house"].text = "Domeček (10 dřeva)"
	_eko_buttons["townhall"].text = "Radnice (15 dřeva)"
	_eko_buttons["lodge"].text = "Hájovna (10 dřeva)"


func set_branches(count: int) -> void:
	_branches.text = "Větve: %d" % count


## Tlačítka verbování místo stavění, "" = zpět na stavění.
func set_recruit(kind: String) -> void:
	var open := EKO.RECRUIT.has(kind) and _in_village
	_recruit_row.visible = open
	_eko_row.visible = not open and _in_village
	if open:
		var cost: int = EKO.RECRUIT[kind]["cost"]
		_recruit_buttons[0].text = "Muž (%d jídla)" % cost
		_recruit_buttons[1].text = "Žena (%d jídla)" % cost


func set_eko_hint(text: String) -> void:
	_eko_hint.text = text


## Zruší vybranou stavbu (odmáčkne tlačítka).
func clear_build() -> void:
	for button in _build_buttons:
		button.button_pressed = false


func set_food(value: int) -> void:
	_food.text = "Jídlo: ∞" if Settings.test_mode else "Jídlo: %d" % value


func set_lives(value: int) -> void:
	_lives.text = "Základna: %d" % value


func set_wave(number: int, countdown: float, spawning: bool) -> void:
	_wave.text = "Vlna: %d" % number
	if number != _wave_number:
		_wave_number = number
		_refresh_evolve()
	_next.disabled = spawning
	_next.text = "Další vlna (%d s)" % ceili(countdown) if countdown >= 0.0 and Settings.auto_wave else "Další vlna"


func show_game_over(wave: int) -> void:
	_over_text.text = "Konec hry\nDošel(a) jsi do vlny %d" % wave
	_over.visible = true


func _open_settings() -> void:
	_panel.open(_menu.visible)
	settings_opened.emit()


func _on_build_pressed(button: Button, data: Resource) -> void:
	for other in _build_buttons:
		if other != button:
			other.button_pressed = false
	build_selected.emit(data if button.button_pressed else null)


## Nápověda leží nad spodní lištou, ať se do ní vejdou všechna tlačítka.
func _hint_label() -> Label:
	var label := _label(self)
	label.position = Vector2(16, 604)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	return label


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
