class_name Hud
extends CanvasLayer

signal build_selected(data: Resource)
signal next_wave_pressed
## Testovací režim: rovnou na finálního bosse.
signal boss_test_pressed
signal upgrade_pressed
signal upgrade_all_pressed
signal sell_toggled
signal sell_confirmed
signal lines_toggled
signal line_chosen(base: Resource)
signal move_pressed
signal demolish_pressed
signal evolve_pressed
signal recruit_pressed(art: String)
signal recruit_cancelled
signal out_pressed
## Objednávka nástroje u řezbáře.
signal tool_pressed(tool: String)
signal mine_pressed
## Po zániku osady: nová jen pro osadu, boj zůstane.
signal new_village_chosen(biome: String, seed_: int)
## Ťuknutí na počet lidí bez práce.
signal idle_pressed
signal eko_build(kind: String)
signal build_confirmed
signal build_cancelled
## Rozkaz označenému člověku.
signal person_command(what: String)
signal lasso_pressed
signal research_pressed(what: String)
signal restart_pressed
## Hráč si vybral krajinu a obtížnost pro novou hru.
signal new_defence_chosen
## Restart z nastavení: stejná mapa.
signal defence_restart_chosen
signal new_game_chosen(biome: String, seed_: int, difficulty: String, village: bool)
## Hráč po návratu do hry ťukl na Pokračovat.
signal resume_pressed
signal menu_pressed
signal building_closed
## Hráč si v menu vybral, kam jde: boj, nebo osada.
signal game_requested(village: bool)
signal settings_opened
signal settings_closed

const Zvuk := preload("res://scripts/zvuk.gd")
const Ikona := preload("res://scripts/ikona.gd")
const EKO := preload("res://scripts/eko.gd")
const MENU_SHOW := preload("res://scripts/menu_show.gd")
const TIPY := preload("res://scripts/tipy.gd")
## Herní tip nahoře nad bojištěm.
var _tip_box: Button
const Krajiny := preload("res://scripts/krajiny.gd")
const Zvirata := preload("res://scripts/zvirata.gd")
const Art := preload("res://scripts/art.gd")
const Encyklopedie := preload("res://scripts/encyklopedie.gd")
const Hlaseni := preload("res://scripts/hlaseni.gd")
const PANEL := Color(0.11, 0.129, 0.118)
const CREAM := Color(0.953, 0.933, 0.894)
const GOLD := Color(0.92, 0.75, 0.39)

var _food: Label
var _wave: Label
var _next: Button
var _hint: Label
var _upgrade: Button
## Statistiky jednotky: jen při podržení tlačítka vylepšení (a chvíli po puštění).
var _peeking := false
## Poslední zmáčknuté tlačítko s cenou a do kdy bliká počítadlo.
var _touched: Button
var _blink := 0
var _peek_until := 0
var _upgrade_all: Button
var _move: Button
var _out: Button
var _out_count: HBoxContainer
var _wreck: Button
## Tlačítka jednotek, které se odemknou až od určité vlny.
var _locked: Dictionary = {}
var _in_village: bool = false
var _wood: Label
## Jídlo osady (v boji se počítá jiné).
var _larder: Label
var _branches: Label
var _stone: Label
var _hides: Label
var _mine: Button
var _lost: ColorRect
var _book: ColorRect
var _village_only: bool = false
var _chooser_title: Label
var _level_row: HBoxContainer
var _craft_row: HBoxContainer
var _tool_buttons: Dictionary = {}
var _craft_queue: HBoxContainer
var _shop_open: bool = false
var _queued := 0
var _carve_bar: ColorRect
var _map: Control
const MapaOsady := preload("res://scripts/mapa_osady.gd")
signal tool_cancelled(index: int)
signal map_pressed
## Tmavý podklad pod počítadly v osadě, ať se čísla neztrácejí ve stromech.
var _tray: Panel
## Všechno, co patří ke hře samotné. Pod menu se nekreslí.
var _stage: Control
var _bars: Array[ColorRect] = []
## Čerstvá "+N" nahoře: surovina -> [nápis, kolik, kdy].
var _gains: Dictionary = {}
var _battle_row: HBoxContainer
var _eko_row: HBoxContainer
var _place_row: HBoxContainer
var _place_ok: Button
var _person_row: HBoxContainer
const CRAFT_BUTTONS := ["mallet"]
var _person_groups: Dictionary = {}
var _person_back: Button
var _person_cancel: Button
var _person_open := ""
var _person_parts: PackedStringArray = []
var _person_buttons: Dictionary = {}
var _placing: bool = false
var _recruit_open: bool = false
var _person: String = ""
var _eko_hint: Label
var _recruit_row: HBoxContainer
var _recruit_buttons: Array[Button] = []
var _queue: Button
var _queue_pictures: HBoxContainer
## Poznámky k verzím a hlášení chyby.
var report := Hlaseni.new()
var _people_box: HBoxContainer
var _people_count: Label
var _idle_count: Label
var _idle: Button
var _food_now: int = 0
var _eko_buttons: Dictionary = {}
var _info: Control
var _loss: Button
var _pause: Control
## Pořadí dlaždic: budova, co dělá (krátce), podrobnosti do "i".
## [název, obrázek, budovy]
const CATEGORIES := [["Lidé", "house", ["house", "townhall"]],
	["Suroviny", "sawmill", ["farm", "sawmill", "lodge", "quarry"]], ["Nářadí", "carver", ["carver", "library"]]]
var _category_tiles: Array[Button] = []
var _category_back: Button
var _farm_choices: Array[Button] = []
var _farm_prices: Array = []
## Oranžové plnění v počitadle lidí: jak daleko je nejbližší verbování.
var _recruit_fill: Control
var _recruit_part := -1.0
## Všechna tlačítka dole v osadě jsou stejně velké čtverce bez textu.
const SIDE := 92
const ROW_Y := 720 - SIDE - 12
## Co stavba dělá: značka a obrázky v rohu dlaždice.
const EFFECTS := {"sawmill": ["2×", ["ico_axe"]], "farm": ["+", ["ico_food"]], "house": ["+", ["man", "woman"]],
	"townhall": ["+5", ["man"]], "lodge": ["+", ["tree"]], "quarry": ["+", ["ico_stone"]], "carver": ["", ["ico_axe", "ico_mallet"]], "library": ["+", ["ico_fire"]]}
## Obrázek povelu: hlavní a případně menší v rohu.
const COMMANDS := {"mallet": ["ico_mallet"], "build": ["house", "ico_hammer"], "chop": ["tree", "ico_axe"],
	"farm": ["ico_farm"], "explore": ["ico_explore"], "collect": ["ico_collect"], "stop": ["ico_hand"]}
var _info_button: Button
const Bublina := preload("res://scripts/bublina.gd")
const Sila := preload("res://scripts/sila.gd")
## Podržení prstu: [ovládací prvek, [název, popis, cena]].
var _tips: Array = []
var _bubble: Bublina
var _hold: Control
var _hold_what: Array = []
var _hold_at := Vector2.ZERO
var _hold_since := 0
var _lib_row: HBoxContainer
var _lib_open := false
## Výzkum -> {"button", "cost", "state"}.
var _lib_buttons: Dictionary = {}
## Vlevo dole: obkroužit prstem víc lidí.
var _lasso_button: Button
var _eko_prices: Dictionary = {}
var _recruit_prices: Array[Label] = []
var _cropped: Dictionary = {}
var _category := ""
var _open_kinds: Array = EKO.UNLOCKS.keys()
var _waiting_cards: Array = []
var _cards_shown: Array = []
const Mapy := preload("res://scripts/mapy.gd")

signal pick_toggled(on: bool)
signal map_chosen(id: String)
signal maps_opened
signal maps_closed

var _pick_button: Button
var _maps: Control
var _map_cards: Dictionary = {}
var _map_records: Dictionary = {}
var _map_note: Label

const BUILDINGS := [
	["sawmill", "rychlé kácení", "Nosí se sem dřevo. Kácení je 2× rychlejší, řezání 1,5×."],
	["farm", "+ jídlo", "Vyber klas (sad, pšenice, kukuřice, slepice; sklízí žena) nebo prase (prasata, krávy; pracuje muž, dávají i kůži). +1 jídlo za 9 s, s motykou +2."],
	["house", "+ člověk", "Z prvního přijde žena. Další lidé: 10 jídla, 45 s. Nosí se sem i dřevo."],
	["townhall", "levnější lidé", "Verbování za 5 jídla a 12 s, osada unese o 5 lidí víc. Chce domeček, je jen jedna."],
	["lodge", "+ stromy", "Pošli sem muže, stane se lesníkem: sází a ošetřuje nové stromy."],
	["quarry", "+ kámen", "Pošli sem muže jako kameníka. Jiné muže pošli na skály, nosí kámen sem."],
	["carver", "nářadí", "Pošli sem muže jako řezbáře. Vyrábí sekyru, motyku, kladivo a luk."],
	["library", "výzkum", "Zkoumá vylepšení do obrany. Výzkum se ukáže, až v nové zemi najdeš dehet, jedovaté borůvky nebo pískovec. Stojí i 10 kamenů."],
]
var _evolve: Button
var _shown: Node2D
var _wave_number: int = 0
## Do kdy je „Další vlna“ po ťuknutí zamčená, ať se omylem nepošlou dvě.
const NEXT_GAP := 1000
var _next_until := 0
var _gear: GearButton
var _panel: SettingsPanel
var _over: Control
var _victory: ColorRect
var _victory_title: Label
var _victory_text: Label
var _over_text: Label
var _menu: Control
var _defence: Button
var _map_play: Button
var _picked_map := ""
## Kolik map je na jedné stránce výběru; další (Temný les) je na druhé.
const MAP_PAGE := 4
var _map_page := 0
var _map_next: Button
var _map_prev: Button
var _village: Button
var _new_game: Button
var _menu_box: VBoxContainer
const NOVA_KARTA := preload("res://scripts/nova_karta.gd")
const SILA := preload("res://scripts/sila.gd")
var _fresh_box: Control
var _fresh_cards: Array[Button] = []
var _fresh_note: Label
var _fresh_pick := 0
## Zranění a dosah vybrané jednotky.
var _power: Control
## Měšec vedle kolečka, fajfka u prodávané jednotky a karty vývoje řad.
var _pouch: Button
var _confirm: Button
var _evolve_lines: Button
var _line_row: HBoxContainer
var _menu_settings: Button
var _build_buttons: Array[Button] = []
var _spacer: Control
var _star_gap: Control
var _move_gap: Control
## Otevřené okno o hvězdě (null = zavřené).
var star_info: Control
## Drží se zrovna tlačítko vývoje (čísla pak ukazují vývoj, ne hvězdu).
var _peek_evolve := false
var _peek_all := false
## Kdy naposledy přišlo tlačítko Zpět (ms).
var _back_at: int = -1000
## Je co ztratit novou hrou.
var _has_save: bool = false
## Výběr nové hry.
var _chooser: Control
var _cards: Dictionary = {}
var _previews: Dictionary = {}
var _levels: Dictionary = {}
var _about: Label
var _warning: Label
var _pick_biome: String = "les"
var _pick_level: String = "stredni"
var _pick_seed: int = 1
var _pick_village: bool = true


func setup(config: GameConfig, updater: Updater) -> void:
	# Rozhraní musí reagovat i při zastavené hře.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage = Control.new()
	_stage.size = Vector2(1280, 720)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	# Tmavé lišty nad a pod bojištěm, ať do nich nepřesahuje tráva ani dosah jednotek.
	for bar in [Rect2(0, 0, 1280, 72), Rect2(0, 648, 1280, 72)]:
		var strip := ColorRect.new()
		strip.color = PANEL
		strip.position = bar.position
		strip.size = bar.size
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(strip)
		_bars.append(strip)
	_tray = Panel.new()
	var tray_style := StyleBoxFlat.new()
	tray_style.bg_color = Color(PANEL, 0.92)
	tray_style.set_corner_radius_all(14)
	tray_style.set_border_width_all(2)
	tray_style.border_color = Color(CREAM, 0.22)
	_tray.add_theme_stylebox_override("panel", tray_style)
	_tray.position = Vector2(8, 8)
	_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray.visible = false
	_stage.add_child(_tray)
	var top := _row(Vector2(18, 8))
	top.sort_children.connect(func() -> void: _tray.size = Vector2((_hides if _hides.get_parent().visible else _stone).get_parent().get_rect().end.x + 24, 56))
	_food = _counter(top, "food")
	_wave = _label(top)
	_next = _button(top, "Další vlna")
	_paint(_next, false)
	_next.pressed.connect(func() -> void:
		if Time.get_ticks_msec() < _next_until:
			return
		_next_until = Time.get_ticks_msec() + NEXT_GAP
		_next.disabled = true
		next_wave_pressed.emit())

	_wood = _counter(top, "wood")
	_wood.get_parent().visible = false
	_larder = _counter(top, "food")
	_larder.get_parent().visible = false
	set_larder(0)
	_branches = _counter(top, "branch")
	_branches.get_parent().visible = false
	set_branches(0)
	_stone = _counter(top, "stone")
	_stone.get_parent().visible = false
	set_stone(0)
	_hides = _counter(top, "hide")
	_hides.get_parent().visible = false
	# Krumpáč odstraňuje překážky.
	_pick_button = _icon_square(top, "pickaxe")
	_pick_button.custom_minimum_size = Vector2(62, 56)
	_pick_button.add_theme_constant_override("icon_max_width", 44)
	_pick_button.pressed.connect(func() -> void: pick_toggled.emit(not _marking))
	_evolve_lines = _icon_square(top, "evolve")
	_evolve_lines.custom_minimum_size = Vector2(62, 56)
	_evolve_lines.add_theme_constant_override("icon_max_width", 44)
	_evolve_lines.pressed.connect(func() -> void: lines_toggled.emit())
	# Vývoj řady je zatím schovaný.
	_evolve_lines.visible = false

	var bottom := _row(Vector2(16, 656))
	_battle_row = bottom
	bottom.position.y = 652
	bottom.custom_minimum_size.x = 1248
	bottom.add_theme_constant_override("separation", 12)
	for data in config.units + config.traps:
		if data is TrapData and _spacer == null:
			# Pasti stojí úplně vpravo.
			_spacer = Control.new()
			_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bottom.add_child(_spacer)
		var button := _picture_button(bottom, data.resource_path.get_file().get_basename(), "food", Vector2(104, 64))
		button.set_meta("data", data)
		button.set_meta("price", data.cost)
		button.set_meta("base", data)
		_price_label(button).text = str(data.cost)
		_fit(button)
		_paint(button, false)
		button.toggle_mode = true
		_paint_chosen(button)
		button.pressed.connect(func() -> void: _on_build_pressed(button, button.get_meta("data")))
		# Cena už je na tlačítku, v bublině jsou čísla.
		_tip(button, data.display_name, "")
		_tips.back()[1] = [data.display_name, "", "", data] if data is UnitData else _trap_bubble(data, 1)
		_build_buttons.append(button)
		if data is UnitData and data.unlock_wave > 0:
			_locked[button] = data
	_upgrade = _act_button(bottom, "up")
	_upgrade.pressed.connect(func() -> void:
		_peek_until = 0
		upgrade_pressed.emit())
	_evolve = _act_button(bottom, "")
	_evolve.pressed.connect(func() -> void:
		_peek_until = 0
		evolve_pressed.emit())
	_upgrade_all = _act_button(bottom, "up3")
	_upgrade_all.custom_minimum_size.x = 174
	_upgrade_all.pressed.connect(func() -> void: upgrade_all_pressed.emit())
	# Přesun má jedno stálé místo úplně vpravo.
	_move_gap = Control.new()
	_move_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_move_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_move_gap.visible = false
	bottom.add_child(_move_gap)
	_move = _act_button(bottom, "move")
	_move.toggle_mode = true
	_paint_chosen(_move)
	_move.pressed.connect(func() -> void: move_pressed.emit())
	_power = SILA.new()
	_power.visible = false
	bottom.add_child(_power)
	# Prodej je úplně vpravo, ať se neťukne omylem.
	# Mezera, která tlačítko s hvězdou odsune úplně doprava.
	_star_gap = Control.new()
	_star_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_star_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_gap.visible = false
	bottom.add_child(_star_gap)
	_tip(_upgrade, "Vylepšit", "Bude to silnější.")
	_tip(_upgrade_all, "Vylepšit naplno", "Šipky a vývoj, na které máš maso. Stříbrnou cestu klikáš zvlášť.")
	_tip(_evolve, "Vývoj", "Jednotka se změní na silnější.")
	_tip(_move, "Přesunout", "Jednotku postavíš jinam.")
	_hint = _hint_label()

	_eko_row = _row(Vector2(16, ROW_Y))
	_eko_row.visible = false
	_center(_eko_row, ROW_Y, 10)
	# Nejdřív kategorie; ťuknutím je nahradí budovy a šipka vrací zpět.
	for item: Array in CATEGORIES:
		var tile := _square(_eko_row)
		match item[0]:
			"Lidé":
				_put(tile, "house", Rect2(4, 6, 84, 80))
			"Suroviny":
				_put(tile, "farm", Rect2(4, 6, 84, 80))
			_:
				_put(tile, "ico_axe", Rect2(8, 16, 44, 60))
				_put(tile, "ico_mallet", Rect2(40, 16, 44, 60))
		var title: String = item[0]
		_tip(tile, title, {"Lidé": "Budovy, kde přibývají lidé.", "Suroviny": "Budovy na jídlo, dřevo a kámen.", "Nářadí": "Řezbář a knihovna."}[title])
		tile.pressed.connect(func() -> void: _open_category(title))
		_category_tiles.append(tile)
	for item in BUILDINGS:
		var kind: String = item[0]
		var button := _tile(_eko_row, kind)
		if kind == "farm":
			# Farma se nejdřív zeptá: obilí, nebo zvířata.
			button.pressed.connect(func() -> void: _open_category("Farma"))
		else:
			button.pressed.connect(func() -> void: eko_build.emit(kind))
		_eko_buttons[kind] = button
		var price := "Stojí %d dřeva, staví se %d s" % [EKO.COSTS[kind], int(EKO.BUILD_TIMES[kind])]
		if kind == "library":
			price = "Stojí %d dřeva a %d kamenů, staví se %d s" % [EKO.COSTS[kind], EKO.LIBRARY_STONE, int(EKO.BUILD_TIMES[kind])]
		_tip(button, EKO.NAMES[kind], item[2], price)
	for item: Array in [["farm", "ico_wheat"], ["farm_herd", "ico_pig"]]:
		var choice := _square(_eko_row)
		_put(choice, item[1], Rect2(12, 5, 68, 56))
		if item[0] == "farm":
			_tip(choice, "Obilí a slepice", "Sad, pšenice, kukuřice nebo slepice. Sklízí žena.", "Stojí %d dřeva" % EKO.COSTS["farm"])
		else:
			_tip(choice, "Zvířata", "Prasata nebo krávy. Pracuje muž, dávají i kůži.", "Stojí %d dřeva" % EKO.COSTS["farm"])
		_farm_prices.append(_cost(choice, [[EKO.COSTS["farm"], "ico_wood"]]).get_child(0))
		var sent: String = item[0]
		choice.pressed.connect(func() -> void: eko_build.emit(sent))
		_farm_choices.append(choice)
	_category_back = _icon_square(_eko_row, "back")
	_category_back.pressed.connect(func() -> void: _open_category("Suroviny" if _category == "Farma" else ""))
	_open_category("")
	# Podrobnosti: malé „i“ bez rámečku úplně vpravo dole.
	_info_button = _button(_stage, "i")
	_info_button.custom_minimum_size = Vector2(56, 56)
	_info_button.position = Vector2(1280 - 60, 720 - 64)
	_info_button.size = Vector2(56, 56)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		_info_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_info_button.add_theme_font_size_override("font_size", 40)
	_info_button.add_theme_constant_override("outline_size", 10)
	_info_button.add_theme_color_override("font_outline_color", Color(0.08, 0.07, 0.06))
	_info_button.visible = false
	_info_button.pressed.connect(func() -> void:
		_info.visible = true
		_appear(_info))
	_lasso_button = _icon_square(_stage, "lasso")
	_lasso_button.position = Vector2(12, ROW_Y)
	_lasso_button.size = Vector2(SIDE, SIDE)
	_lasso_button.visible = false
	_lasso_button.pressed.connect(func() -> void: lasso_pressed.emit())
	_tip(_lasso_button, "Obkroužit", "Prstem obkroužíš víc lidí najednou.")

	_place_row = _row(Vector2(16, ROW_Y))
	_place_row.visible = false
	_center(_place_row, ROW_Y, 24)
	_place_ok = _icon_square(_place_row, "ok")
	_paint(_place_ok, true)
	_place_ok.pressed.connect(func() -> void: build_confirmed.emit())
	var cancel := _icon_square(_place_row, "cancel")
	cancel.pressed.connect(func() -> void: build_cancelled.emit())
	_person_row = _row(Vector2(0, ROW_Y))
	_person_row.visible = false
	_center(_person_row, ROW_Y, 10)
	# Nejdřív jen dvě volby; po ťuknutí se ukáže, co jde vyrobit, nebo kam poslat.
	for group: Array in [["craft", "ico_mallet", Color(0.29, 0.2, 0.13), Color(0.85, 0.64, 0.35)],
			["send", "ico_send", Color(0.12, 0.21, 0.31), Color(0.44, 0.69, 0.91)]]:
		var tile := _square(_person_row)
		_tint(tile, group[2], group[3])
		_put(tile, group[1], Rect2(14, 14, 64, 64))
		var key: String = group[0]
		tile.pressed.connect(func() -> void: _open_person(key))
		if key == "craft":
			_tip(tile, "Vyrobit", "Člověk si vyrobí jednoduché nářadí.")
		else:
			_tip(tile, "Poslat", "Vybereš, kam má jít pracovat.")
		_person_groups[key] = tile
	for what: String in COMMANDS:
		var craft: bool = what in CRAFT_BUTTONS
		var button := _square(_person_row)
		_tint(button, Color(0.29, 0.2, 0.13) if craft else Color(0.12, 0.21, 0.31), Color(0.85, 0.64, 0.35) if craft else Color(0.44, 0.69, 0.91))
		var art: Array = COMMANDS[what]
		if craft:
			_put(button, art[0], Rect2(18, 6, 56, 56))
			_cost(button, [[1, "ico_stone"], [1, "ico_branch"]])
		elif art.size() > 1:
			_put(button, art[0], Rect2(8, 8, 58, 66))
			_put(button, art[1], Rect2(48, 48, 38, 38))
		else:
			_put(button, art[0], Rect2(14, 14, 64, 64))
		button.pressed.connect(func() -> void: person_command.emit(what))
		_person_buttons[what] = button
		var about: Array = {"mallet": ["Kladivo", "Vyrobí si prosté kladivo na kácení i stavění.", "1 kámen a 1 větev"],
			"build": ["Stavět", "Vybereš stavbu a člověk ji jde stavět."], "chop": ["Kácet", "Ťukni na strom, bude kácet v okolí."],
			"farm": ["Na farmu", "Ťukni na farmu, bude tam pracovat."], "explore": ["Průzkum", "Chodí v kruzích a odkrývá mapu."],
			"collect": ["Sbírat", "Sbírá kameny a větve ze země a nosí je domů."], "stop": ["Zastavit", "Nechá práce a počká."]}.get(what, [what, ""])
		_tip(button, about[0], about[1], about[2] if about.size() > 2 else "")
	# Stavění je hned vedle „vyrobit“ a „poslat“, ne schované pod posíláním.
	_person_row.move_child(_person_buttons["build"], 1)
	_person_back = _icon_square(_person_row, "back")
	_person_back.pressed.connect(func() -> void: _open_person(""))
	_person_cancel = _icon_square(_person_row, "cancel")
	_person_cancel.pressed.connect(func() -> void: person_command.emit("back"))

	# Řezbář: co vyrobit, cena a kolik leží na skládku.
	_craft_row = _row(Vector2(0, ROW_Y))
	_craft_row.visible = false
	_center(_craft_row, ROW_Y, 8)
	var icons := {"wood": "ico_wood", "stone": "ico_stone", "branch": "ico_branch", "food": "ico_food", "hide": "ico_hide"}
	for tool: String in EKO.CARVE:
		var button := _square(_craft_row)
		button.custom_minimum_size = Vector2(124, SIDE)
		_put(button, "ico_" + tool, Rect2(34, 6, 56, 54))
		var price: Array = []
		for kind: String in EKO.CARVE[tool]["cost"]:
			price.append([EKO.CARVE[tool]["cost"][kind] / 2, icons[kind]])
		_cost(button, price).size.x = 124
		var have := _label(button)
		have.position = Vector2(80, 2)
		have.size = Vector2(38, 26)
		have.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		have.add_theme_font_size_override("font_size", 22)
		have.add_theme_color_override("font_color", Color(0.55, 1.0, 0.4))
		have.add_theme_color_override("font_outline_color", Color.BLACK)
		have.add_theme_constant_override("outline_size", 6)
		if EKO.CARVE[tool].has("makes"):
			var makes := _label(button)
			makes.text = "×%d" % EKO.CARVE[tool]["makes"]
			makes.position = Vector2(8, 34)
			makes.add_theme_font_size_override("font_size", 18)
			makes.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
		button.pressed.connect(func() -> void: tool_pressed.emit(tool))
		var words := {"wood": "dřeva", "stone": "kamene", "branch": "větví", "hide": "kůže"}
		var costs: Array = []
		for kind: String in EKO.CARVE[tool]["cost"]:
			costs.append("%d %s" % [EKO.CARVE[tool]["cost"][kind] / 2, words[kind]])
		var made := " (vyrobí %d)" % EKO.CARVE[tool]["makes"] if EKO.CARVE[tool].has("makes") else ""
		_tip(button, EKO.CARVE[tool]["name"], {"axe": "Rychlejší kácení.", "hoe": "O 1 jídlo víc z farmy.", "hammer": "Rychlejší stavění.", "bow": "Lovec střílí z dálky."}[tool], " a ".join(PackedStringArray(costs)) + made)
		_tool_buttons[tool] = have
	# Fronta: vlastní řada nad tlačítky, ťuknutím se věc zruší.
	_craft_queue = HBoxContainer.new()
	_center(_craft_queue, ROW_Y - 66, 6)
	_craft_queue.visible = false
	_stage.add_child(_craft_queue)
	var shop_wreck := _square(_craft_row)
	var shop_pick := Ikona.new()
	shop_pick.shape = "wreck"
	shop_pick.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_pick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_wreck.add_child(shop_pick)
	shop_wreck.pressed.connect(func() -> void: demolish_pressed.emit())
	_tip(shop_wreck, "Zbourat", "Lidé budovu rozeberou a část surovin se vrátí.")
	var shop_back := _icon_square(_craft_row, "back")
	shop_back.pressed.connect(func() -> void:
		set_recruit("")
		building_closed.emit()
		building_closed.emit())
	_lib_row = _row(Vector2(0, ROW_Y))
	_lib_row.visible = false
	_center(_lib_row, ROW_Y, 10)
	for what: String in EKO.RESEARCH:
		var button := _square(_lib_row)
		_put(button, "ico_" + what, Rect2(18, 8, 56, 52))
		var price: Array = []
		for kind: String in EKO.RESEARCH[what]["cost"]:
			price.append([EKO.RESEARCH[what]["cost"][kind], icons[kind]])
		var cost := _cost(button, price)
		var state := _label(button)
		state.position = Vector2(0, 60)
		state.size = Vector2(SIDE, 28)
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state.add_theme_font_size_override("font_size", 24)
		state.add_theme_color_override("font_color", Color(0.55, 1.0, 0.4))
		state.add_theme_color_override("font_outline_color", Color.BLACK)
		state.add_theme_constant_override("outline_size", 6)
		button.visible = false
		button.pressed.connect(func() -> void: research_pressed.emit(what))
		_tip(button, EKO.RESEARCH[what]["name"], {"fire": "Vylepší obranu. Nejdřív najdi dehet.", "poison": "Vylepší obranu. Nejdřív najdi jedovaté borůvky.", "sharp": "Vylepší obranu. Nejdřív najdi pískovec."}[what], "Výzkum trvá %d s" % int(EKO.RESEARCH[what]["time"]))
		_lib_buttons[what] = {"button": button, "cost": cost, "state": state}
	var lib_wreck := _square(_lib_row)
	var lib_pick := Ikona.new()
	lib_pick.shape = "wreck"
	lib_pick.set_anchors_preset(Control.PRESET_FULL_RECT)
	lib_pick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lib_wreck.add_child(lib_pick)
	lib_wreck.pressed.connect(func() -> void: demolish_pressed.emit())
	_tip(lib_wreck, "Zbourat", "Lidé budovu rozeberou a část surovin se vrátí.")
	var lib_back := _icon_square(_lib_row, "back")
	lib_back.pressed.connect(func() -> void:
		set_recruit("")
		building_closed.emit()
		building_closed.emit())
	_recruit_row = _row(Vector2(0, ROW_Y))
	_recruit_row.visible = false
	_center(_recruit_row, ROW_Y, 10)
	for art in ["worker", "gatherer"]:
		var button := _square(_recruit_row)
		_put(button, "man" if art == "worker" else "woman", Rect2(16, 7, 40, 57))
		var plus := _label(button)
		plus.text = "+"
		plus.position = Vector2(58, -2)
		plus.add_theme_font_size_override("font_size", 34)
		plus.add_theme_color_override("font_color", GOLD)
		_recruit_prices.append(_cost(button, [[0, "ico_food"]]).get_child(0))
		button.pressed.connect(func() -> void: recruit_pressed.emit(art))
		_tip(button, "Naverbovat muže" if art == "worker" else "Naverbovat ženu", "Zaplatíš jídlem a za chvíli přijde.")
		_recruit_buttons.append(button)
	_mine = _square(_recruit_row)
	_mine.visible = false
	_put(_mine, "mine", Rect2(12, 7, 68, 56))
	_cost(_mine, [[EKO.MINE_PRICE["wood"], "ico_wood"], [EKO.MINE_PRICE["stone"], "ico_stone"]])
	_mine.pressed.connect(func() -> void: mine_pressed.emit())
	_tip(_mine, "Důl", "Vylepšení kamenolomu. Chce výztuhy ze dřeva.", "%d dřeva a %d kamenů" % [EKO.MINE_PRICE["wood"], EKO.MINE_PRICE["stone"]])
	_queue = _square(_recruit_row)
	# Místo pro frontu je v řadě pořád, ať ostatní tlačítka při verbování neuskočí pod prstem.
	_hide_slot(_queue, true)
	_queue_pictures = HBoxContainer.new()
	_queue_pictures.set_anchors_preset(Control.PRESET_FULL_RECT)
	_queue_pictures.alignment = BoxContainer.ALIGNMENT_CENTER
	_queue_pictures.add_theme_constant_override("separation", 0)
	_queue_pictures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_queue.add_child(_queue_pictures)
	_queue.pressed.connect(func() -> void: recruit_cancelled.emit())
	_tip(_queue, "Fronta", "Kdo čeká na příchod. Ťuknutím posledního zrušíš.")
	_out = _square(_recruit_row)
	_out.visible = false
	_out_count = HBoxContainer.new()
	_out_count.set_anchors_preset(Control.PRESET_FULL_RECT)
	_out_count.alignment = BoxContainer.ALIGNMENT_CENTER
	_out_count.add_theme_constant_override("separation", -26)
	_out_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_out.add_child(_out_count)
	_out.pressed.connect(func() -> void: out_pressed.emit())
	_tip(_out, "Vyjít ven", "Lidé schovaní v domě vylezou.")
	_wreck = _square(_recruit_row)
	var pick := Ikona.new()
	pick.shape = "wreck"
	pick.set_anchors_preset(Control.PRESET_FULL_RECT)
	pick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wreck.add_child(pick)
	_wreck.pressed.connect(func() -> void: demolish_pressed.emit())
	_tip(_wreck, "Zbourat", "Lidé budovu rozeberou a část surovin se vrátí.")
	var back := _icon_square(_recruit_row, "back")
	back.pressed.connect(func() -> void:
		set_recruit("")
		building_closed.emit()
		building_closed.emit())
	_eko_hint = _hint_label()
	_eko_hint.position.x = 0
	_eko_hint.size.x = 1280
	_eko_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eko_hint.visible = false

	_gear = GearButton.new()
	_gear.position = Vector2(1200, 8)
	_gear.custom_minimum_size = Vector2(64, 56)
	_gear.focus_mode = Control.FOCUS_NONE
	_gear.pressed.connect(_open_settings)
	_paint(_gear, false)
	_stage.add_child(_gear)
	_pouch = _icon_square(_stage, "sell")
	_pouch.position = Vector2(1112, 8)
	_pouch.custom_minimum_size = Vector2(64, 56)
	_pouch.size = Vector2(64, 56)
	_pouch.add_theme_constant_override("icon_max_width", 46)
	_pouch.pressed.connect(func() -> void: sell_toggled.emit())
	_confirm = _button(_stage, "")
	_confirm.custom_minimum_size = Vector2(150, 64)
	_confirm.size = Vector2(150, 64)
	_confirm.visible = false
	_paint(_confirm, true)
	var sale := HBoxContainer.new()
	sale.set_anchors_preset(Control.PRESET_FULL_RECT)
	sale.alignment = BoxContainer.ALIGNMENT_CENTER
	sale.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm.add_child(sale)
	sale.add_child(_picture("ico_check", Vector2(36, 48)))
	var amount := _label(sale)
	amount.add_theme_font_size_override("font_size", 22)
	sale.add_child(_picture("ico_food", Vector2(20, 20)))
	_confirm.pressed.connect(func() -> void: sell_confirmed.emit())
	_line_row = _row(Vector2(16, 652))
	_line_row.custom_minimum_size.x = 1248
	_line_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_line_row.add_theme_constant_override("separation", 12)
	_line_row.visible = false
	_tip(_pouch, "Prodej", "Ťukni na jednotku a potvrď. Vrátí 70 % toho, co stála.")
	_tip(_evolve_lines, "Vývoj řady", "Vyvine všechny jednotky jedné řady, na bojišti i ve stavění.")

	# Osada: kolik je lidí a kolik z nich nic nedělá (vedle ozubeného kolečka).
	_people_box = HBoxContainer.new()
	_people_box.add_theme_constant_override("separation", 8)
	_people_box.position = Vector2(884, 8)
	_people_box.visible = false
	_stage.add_child(_people_box)
	var all := Button.new()
	_idle = Button.new()
	for button: Button in [all, _idle]:
		button.custom_minimum_size = Vector2(110, 56)
		button.focus_mode = Control.FOCUS_NONE
		_paint(button, false)
		_people_box.add_child(button)
		if button == all:
			_recruit_fill = Control.new()
			_recruit_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
			_recruit_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_recruit_fill.draw.connect(_draw_recruit)
			button.add_child(_recruit_fill)
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 2)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(row)
		row.add_child(_picture("man" if button == all else "ico_idle", Vector2(40, 46) if button == all else Vector2(54, 54)))
		var number := _label(row)
		number.add_theme_font_size_override("font_size", 24)
		if button == all:
			_people_count = number
		else:
			_idle_count = number
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Mapa hned vedle počtu lidí.
	var chart := Button.new()
	chart.custom_minimum_size = Vector2(70, 56)
	chart.focus_mode = Control.FOCUS_NONE
	_paint(chart, false)
	_people_box.add_child(chart)
	_people_box.move_child(chart, 0)
	var folded := _picture("ico_map", Vector2.ZERO)
	folded.position = Vector2(11, 4)
	folded.size = Vector2(48, 48)
	chart.add_child(folded)
	chart.pressed.connect(func() -> void: map_pressed.emit())
	_map = MapaOsady.new()
	_stage.add_child(_map)
	_idle.pressed.connect(func() -> void: idle_pressed.emit())
	_tip(all, "Lidé", "Kolik jich máš a kolik jich osada unese.")
	_tip(_idle, "Nečinní", "Kdo nic nedělá. Ťuknutím ho najdeš.")
	_tip(chart, "Mapa", "Celá osada. Klepnutím se tam přesuneš.")
	_tip(_gear, "Nastavení", "Zvuk, menu, novinky a hlášení chyby.")
	_tip(_pick_button, "Krumpáč", "Odstraní překážku, která zavazí ve stavění.")
	for pair: Array in [[_wood, "Dřevo", "Na stavění. Kácej stromy."], [_larder, "Jídlo", "Na verbování a do obrany."],
			[_branches, "Větve", "Na nářadí. Sbírej je ze země."], [_stone, "Kámen", "Na nářadí a stavby."],
			[_hides, "Kůže", "Z farem se zvířaty a z lovu. Na luk."], [_food, "Jídlo", "Za jídlo stavíš jednotky a pasti."]]:
		_tip((pair[0] as Label).get_parent(), pair[1], pair[2])

	_build_info()
	_bubble = Bublina.new()
	add_child(_bubble)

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
	box.add_theme_constant_override("separation", 16)
	var again := _button(box, "Hrát znovu")
	_paint(again, true)
	again.pressed.connect(func() -> void: restart_pressed.emit())
	var leave := _button(box, "Hlavní menu")
	_paint(leave, false)
	leave.pressed.connect(func() -> void: menu_pressed.emit())

	_victory = ColorRect.new()
	_victory.color = Color(0, 0, 0, 0.75)
	_victory.size = Vector2(1280, 720)
	_victory.visible = false
	add_child(_victory)
	var cheer := VBoxContainer.new()
	cheer.position = Vector2(390, 210)
	cheer.custom_minimum_size = Vector2(500, 0)
	cheer.add_theme_constant_override("separation", 20)
	_victory.add_child(cheer)
	_victory_title = _label(cheer)
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.add_theme_font_size_override("font_size", 56)
	_victory_title.add_theme_color_override("font_color", GOLD)
	_victory_text = _label(cheer)
	_victory_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var choose := _button(cheer, "Vybrat mapu")
	_paint(choose, true)
	choose.pressed.connect(func() -> void:
		_victory.visible = false
		open_maps())
	var on := _button(cheer, "Bránit dál")
	_paint(on, false)
	on.pressed.connect(func() -> void:
		_victory.visible = false
		resume_pressed.emit())

	_lost = ColorRect.new()
	_lost.color = Color(0, 0, 0, 0.8)
	_lost.size = Vector2(1280, 720)
	_lost.visible = false
	add_child(_lost)
	var rows := VBoxContainer.new()
	rows.position = Vector2(390, 210)
	rows.custom_minimum_size = Vector2(500, 0)
	rows.add_theme_constant_override("separation", 20)
	_lost.add_child(rows)
	var gone := _label(rows)
	gone.text = "Osada zanikla"
	gone.add_theme_font_size_override("font_size", 56)
	gone.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	gone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var why := _label(rows)
	why.text = "Nikdo nepřežil a na nového člověka nejsou suroviny."
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var anew := _button(rows, "Nová osada")
	anew.custom_minimum_size = Vector2(500, 90)
	_paint(anew, true)
	anew.pressed.connect(func() -> void: open_chooser(true, true))
	var quit_village := _button(rows, "Menu")
	_paint(quit_village, false)
	quit_village.pressed.connect(func() -> void: menu_pressed.emit())

	_tip_box = TIPY.new()
	add_child(_tip_box)
	_build_menu()
	_build_pause()
	_build_chooser()

	_panel = SettingsPanel.new()
	add_child(_panel)
	_panel.setup(updater)
	# Poznámky k verzím a hlášení chyby leží nad nastavením.
	add_child(report)
	_panel.report_pressed.connect(func(bug: bool) -> void: report.open(bug, _paint))
	_panel.closed.connect(func() -> void: settings_closed.emit())
	_panel.restart_pressed.connect(func() -> void: restart_pressed.emit())
	_panel.defence_restart.connect(func() -> void: defence_restart_chosen.emit())
	_panel.menu_pressed.connect(func() -> void: menu_pressed.emit())
	updater.changed.connect(func() -> void:
		_gear.highlight = updater.has_offer()
		_menu_settings.text = "Nastavení (nová verze)" if updater.has_offer() else "Nastavení")


## Zapnuté tlačítko (vybraná stavba, přesouvání) je celé zlaté, ať je to hned vidět.
func _paint_chosen(button: Button) -> void:
	for state in ["pressed", "hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.86, 0.6, 0.16)
		style.set_corner_radius_all(14)
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.set_border_width_all(4)
		style.border_color = Color(1.0, 0.95, 0.7)
		button.add_theme_stylebox_override(state, style)


func set_moving(on: bool) -> void:
	_move.button_pressed = on


func _paint(button: Button, main_one: bool) -> void:
	var fill := Color(0.72, 0.5, 0.16) if main_one else PANEL
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.set_corner_radius_all(14)
		style.content_margin_left = 10
		style.content_margin_right = 10
		var held: bool = state in ["pressed", "hover_pressed"]
		# Na dotykovém displeji by zvýraznění po ťuknutí zůstalo viset.
		if held or (state == "hover" and not OS.has_feature("mobile")):
			style.bg_color = fill.lightened(0.12)
		if main_one:
			style.border_width_bottom = 4
			style.border_color = fill.darkened(0.4)
		else:
			style.bg_color.a = 0.55 if state == "disabled" else 0.92
			style.set_border_width_all(3 if held else 2)
			style.border_color = GOLD if held else Color(CREAM, 0.1 if state == "disabled" else 0.22)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_disabled_color", Color(CREAM, 0.5))


## Tlačítko se pod prstem lehce zmáčkne.
func _squeeze(button: Button, down: bool) -> void:
	button.pivot_offset = button.size / 2.0
	var tween := button.create_tween()
	tween.tween_property(button, "scale", Vector2.ONE * (0.93 if down else 1.0), 0.06 if down else 0.12).set_trans(Tween.TRANS_SINE)


## Lišta nebo obrazovka se objeví plynule.
func _appear(what: CanvasItem) -> void:
	if what.is_inside_tree():
		what.modulate.a = 0.0
		what.create_tween().tween_property(what, "modulate:a", 1.0, 0.16)


## Tlačítko jen s ikonkou.
func _icon_button(parent: Node, icon: String, size: Vector2) -> Button:
	var button := _button(parent, "")
	button.custom_minimum_size = size
	button.icon = Art.named("ico_" + icon)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_constant_override("icon_max_width", 52)
	return button


## Tlačítko s obrázkem a cenou vedle něj.
func _picture_button(parent: Node, art: String, resource: String, size: Vector2) -> Button:
	var button := _button(parent, "")
	button.custom_minimum_size = size
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	row.add_child(_picture(art, Vector2(52, 56)))
	var cost := _label(row)
	cost.add_theme_font_size_override("font_size", 20)
	row.add_child(_picture("ico_" + resource, Vector2(20, 20)))
	return button


func _price_label(button: Button) -> Label:
	return button.get_child(0).get_child(1)


## Zapíše cenu na tlačítko: vejde se do něj, a když na ni není, je červená.
func _show_price(button: Button, value: int) -> void:
	_price_label(button).text = str(value)
	button.set_meta("price", value)
	_fit(button)
	_paint_price(button)


## Tlačítko je aspoň tak široké jako obrázek, cena a ikonka masa.
func _fit(button: Button) -> void:
	if not button.has_meta("least"):
		button.set_meta("least", button.custom_minimum_size.x)
	var row := button.get_child(0) as Control
	button.custom_minimum_size.x = maxf(button.get_meta("least"), row.get_combined_minimum_size().x + 14.0)


const POOR := Color(1.0, 0.36, 0.3)


func _poor(button: Button) -> bool:
	return not Settings.test_mode and button.has_meta("price") and _food_now < int(button.get_meta("price"))


func _paint_price(button: Button) -> void:
	var label: Label = button.get_meta("cost") if button.has_meta("cost") else _price_label(button)
	# Na zvoleném (žlutém) tlačítku je vidět jen tmavá červená.
	var red := Color(0.55, 0.05, 0.02) if button.toggle_mode and button.button_pressed else POOR
	label.add_theme_color_override("font_color", red if not button.disabled and _poor(button) else CREAM)


## Barevný rámeček tlačítka (průhledný = žádný).
func _frame(button: Button, color: Color) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style := button.get_theme_stylebox(state) as StyleBoxFlat
		style.border_color = color
		style.set_border_width_all(0 if color.a == 0.0 else 3)


func _set_upgrade_icon(shape: String) -> void:
	var icon := _upgrade.get_child(0).get_child(0) as Ikona
	if icon.shape != shape:
		icon.shape = shape
		icon.queue_redraw()


func set_lasso(on: bool) -> void:
	_lasso_button.modulate = Color(1.5, 1.35, 0.6) if on else Color.WHITE


## Čtvercové tlačítko, všechna dole jsou stejná.
func _square(parent: Node) -> Button:
	var button := _button(parent, "")
	button.custom_minimum_size = Vector2(SIDE, SIDE)
	_paint(button, false)
	return button


func _icon_square(parent: Node, icon: String) -> Button:
	var button := _square(parent)
	button.icon = Art.named("ico_" + icon)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_constant_override("icon_max_width", 56)
	return button


## Obrázek bez prázdných okrajů, ať jsou všechny na dlaždicích stejně velké.
func _trimmed(kind: String) -> Texture2D:
	if not _cropped.has(kind):
		_cropped[kind] = ImageTexture.create_from_image(Art.whole_image(kind))
	return _cropped[kind]


func _put(button: Control, kind: String, rect: Rect2) -> TextureRect:
	var picture := _picture(kind, Vector2.ZERO)
	picture.texture = _trimmed(kind)
	picture.position = rect.position
	picture.size = rect.size
	button.add_child(picture)
	return picture


## Řádek s cenou u spodního okraje dlaždice: číslo a ikonka suroviny.
func _cost(button: Control, parts: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.position = Vector2(0, SIDE - 28)
	row.size = Vector2(SIDE, 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	for part: Array in parts:
		var number := _label(row)
		number.text = str(part[0])
		number.add_theme_font_size_override("font_size", 20)
		number.add_theme_color_override("font_outline_color", Color.BLACK)
		number.add_theme_constant_override("outline_size", 5)
		row.add_child(_picture(part[1], Vector2(21, 21)))
	return row


## Štítek v rohu dlaždice: co stavba dělá.
func _badge(button: Control, mark: String, icons: Array) -> void:
	var plate := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.08, 0.96)
	style.set_corner_radius_all(17)
	style.set_border_width_all(2)
	style.border_color = GOLD
	plate.add_theme_stylebox_override("panel", style)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(plate)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(row)
	var wide := 10
	if mark != "":
		var text := _label(row)
		text.text = mark
		text.add_theme_font_size_override("font_size", 22)
		text.add_theme_color_override("font_color", GOLD)
		wide += 13 * mark.length()
	for icon: String in icons:
		var tall := icon in ["man", "woman"]
		var picture := _picture(icon, Vector2(15 if tall else 27, 28))
		picture.texture = _trimmed(icon)
		row.add_child(picture)
		wide += 15 if tall else 27
	plate.size = Vector2(maxi(wide, 36), 34)
	plate.position = Vector2(SIDE - plate.size.x + 3, -3)
	row.size = plate.size


## Dlaždice stavby: budova, v rohu co dělá, dole cena.
func _tile(parent: Node, kind: String) -> Button:
	var button := _square(parent)
	_put(button, kind, Rect2(6, 16, 66, 48))
	_badge(button, EFFECTS[kind][0], EFFECTS[kind][1])
	var price: Array = [[EKO.COSTS[kind], "ico_wood"]]
	if kind == "library":
		price.append([EKO.LIBRARY_STONE, "ico_stone"])
	_eko_prices[kind] = _cost(button, price).get_child(0)
	return button


func _picture(kind: String, size: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = Art.named(kind)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


func _wood_price(parent: Node, kind: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var cost := _label(row)
	cost.text = str(EKO.COSTS[kind])
	cost.add_theme_font_size_override("font_size", 22)
	row.add_child(_picture("ico_wood", Vector2(26, 26)))
	return row


# --- Podržení prstu ---

func _process(_delta: float) -> void:
	if _blink > 0 and Time.get_ticks_msec() >= _blink:
		_blink = 0
		_paint_prices()
	_watch_hold()
	# Náhled vývoje nebo velkého vylepšení po chvíli vrátí obyčejná čísla.
	if (_peek_evolve or _peek_all) and not _peeking and Time.get_ticks_msec() > _peek_until:
		_peek_evolve = false
		_peek_all = false
		if is_instance_valid(_shown):
			_show_power()
	_place_power()


func _tip(control: Control, title: String, about: String, price: String = "") -> void:
	_tips.append([control, [title, about, price]])


## Bublina pasti: meč = kolik života ubere, tlapa = o kolik zpomalí.
func _trap_bubble(data: TrapData, level: int) -> Array:
	var slows := data.slow > 0.0
	var value: float = data.slows[level - 1] if slows else data.share[level - 1]
	return [data.display_name, "Zpomalí, dokud v něm zvíře stojí." if slows else "Ubere ze zbývajícího života.", "",
		[[3 if slows else 0, Sila._trap_number(slows, value)]]]


## Podržení pasti na bojišti: co dělá na svém stupni.
func trap_tip(trap: Trap, around: Rect2) -> void:
	if not _covered():
		_bubble.open(_trap_bubble(trap.data, trap.level), around)


## Podržení jednotky na bojišti: její čísla teď.
func unit_tip(unit: Unit, around: Rect2) -> void:
	if not _covered():
		_bubble.open([unit.data.display_name, "", "", Sila.stats(unit)], around)


## Věc na mapě (budova, surovina): bublinu si vyžádá osada.
func tip_at(what: Array, around: Rect2) -> void:
	_bubble.open(what, around)


func _covered() -> bool:
	return menu_open() or pause_open() or _info.visible or _over.visible or _victory.visible or (_maps != null and _maps.visible)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			_hold = null
			_bubble.release()
			if _peeking:
				# Čísla jsou vidět jen po dobu, co prst drží tlačítko.
				_peeking = false
				_peek_until = Time.get_ticks_msec() + Bublina.STAY_MS
			return
		_bubble.close()
		if _covered():
			return
		for item: Array in _tips:
			var control: Control = item[0]
			if control.is_visible_in_tree() and control.modulate.a > 0.0 and control.get_global_rect().has_point(event.position):
				_hold = control
				_hold_what = item[1]
				_hold_at = event.position
				_hold_since = Time.get_ticks_msec()
				return
	elif event is InputEventMouseMotion and _hold != null and event.position.distance_to(_hold_at) > 24.0:
		_hold = null


func _watch_hold() -> void:
	if _hold == null or Time.get_ticks_msec() - _hold_since < Bublina.HOLD_MS:
		return
	if _hold.is_visible_in_tree() and not _covered():
		if _hold == _upgrade and _shown is Unit and is_instance_valid(_shown) and _shown.star_next() and not Settings.seen_star:
			explain_star(_shown)
		elif _hold in [_upgrade, _upgrade_all, _evolve] and _shown != null and is_instance_valid(_shown):
			# Místo bubliny se ukážou čísla jednotky.
			_peeking = true
			_peek_evolve = _hold == _evolve
			_peek_all = _hold == _upgrade_all
			_show_power()
		else:
			var what := _hold_what
			if what.size() > 3:
				if what[3] is UnitData:
					what = what.duplicate()
					what[3] = Sila.stats_of(what[3])
			_bubble.open(what, _hold.get_global_rect())
		# Po přečtení nesmí puštění prstu tlačítko zmáčknout.
		var button := _hold as BaseButton
		if button != null and not button.disabled:
			button.disabled = true
			button.disabled = false
	_hold = null


## Okno pod "i": co která budova dělá. Zavře se tlačítkem i ťuknutím vedle.
func _build_info() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.size = Vector2(1280, 720)
	shade.visible = false
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			shade.visible = false)
	add_child(shade)
	_info = shade
	var panel := ColorRect.new()
	panel.color = PANEL
	panel.position = Vector2(20, 12)
	panel.size = Vector2(1240, 696)
	shade.add_child(panel)
	var heading := _label(panel)
	heading.text = "Budovy"
	heading.position = Vector2(24, 16)
	heading.add_theme_color_override("font_color", GOLD)
	var close := _button(panel, "Zavřít")
	_paint(close, true)
	close.position = Vector2(1240 - 196, 10)
	close.size = Vector2(180, 56)
	close.pressed.connect(func() -> void: shade.visible = false)
	# Dva sloupce, ať se všechno vejde na jednu obrazovku.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(20, 82)
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	panel.add_child(grid)
	for item in BUILDINGS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.custom_minimum_size = Vector2(588, 142)
		grid.add_child(row)
		var picture := _picture(item[0], Vector2(70, 70))
		picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(picture)
		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", 0)
		row.add_child(text)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 12)
		text.add_child(head)
		var title := _label(head)
		title.text = EKO.NAMES[item[0]]
		title.add_theme_color_override("font_color", GOLD)
		_wood_price(head, item[0])
		var time := _label(head)
		var seconds: int = int(EKO.BUILD_TIMES[item[0]])
		time.text = "%d s" % seconds
		time.add_theme_font_size_override("font_size", 18)
		time.add_theme_color_override("font_color", Color(0.56, 0.62, 0.57))
		var about := _label(text)
		about.text = item[2]
		about.add_theme_font_size_override("font_size", 17)
		about.custom_minimum_size = Vector2(500, 0)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Obrazovka po shození hry. Pokračuje se jen tlačítkem, ne náhodným ťuknutím.
func _build_pause() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.size = Vector2(1280, 720)
	shade.visible = false
	add_child(shade)
	_pause = shade
	var box := VBoxContainer.new()
	box.position = Vector2(440, 220)
	box.custom_minimum_size = Vector2(400, 0)
	box.add_theme_constant_override("separation", 20)
	shade.add_child(box)
	var title := _label(box)
	title.text = "Pozastaveno"
	title.add_theme_font_size_override("font_size", 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var go := _button(box, "Pokračovat")
	go.custom_minimum_size = Vector2(400, 96)
	go.add_theme_font_size_override("font_size", 34)
	_paint(go, true)
	go.pressed.connect(func() -> void:
		shade.visible = false
		resume_pressed.emit())
	var menu := _button(box, "Menu")
	_paint(menu, false)
	menu.pressed.connect(func() -> void: menu_pressed.emit())


func show_pause() -> void:
	# Nad výhrou nebo prohrou se pauza neotvírá: byly by dvě nabídky přes sebe.
	if _victory.visible or _lost.visible or _over.visible:
		return
	_pause.visible = true
	_appear(_pause)


func pause_open() -> bool:
	return _pause.visible or (_maps != null and _maps.visible)


var _marking := false


func set_marking(on: bool) -> void:
	_marking = on
	_pick_button.modulate = Color(1.5, 1.35, 0.6) if on else Color.WHITE


## Výběr mapy: čtyři karty s nákresem.
func open_maps() -> void:
	if _marking:
		pick_toggled.emit(false)
	if _maps == null:
		_build_maps()
	_map_page = maxi(Mapy.ORDER.find(Settings.battle_map), 0) / MAP_PAGE
	_show_map_page()
	_maps.visible = true
	_maps.move_to_front()
	_appear(_maps)
	maps_opened.emit()


## Jedna mapa = velká karta, dvě vedle sebe, tři a čtyři ve dvou řadách.
func _map_rect(i: int, count: int) -> Rect2:
	if count == 1:
		return Rect2(110, 82, 1060, 486)
	if count == 2:
		return Rect2(30 + i * 620, 188, 600, 279)
	var x := 383.0 if count == 3 and i == 2 else 116.0 + (i % 2) * 534.0
	return Rect2(x, 80 + (i / 2) * 254, 514, 240)


## Ukáže stránku výběru; slide = ze které strany karty přijedou.
func _show_map_page(slide: int = 0) -> void:
	var shown: Array = Mapy.ORDER.filter(func(id: String) -> bool: return Mapy.unlocked(id) or id == Settings.battle_map)
	var cards: Array = shown.filter(func(id: String) -> bool: return Mapy.ORDER.find(id) / MAP_PAGE == _map_page)
	for id: String in _map_cards:
		_map_cards[id].visible = cards.has(id)
	for i in cards.size():
		var card: Button = _map_cards[cards[i]]
		var rect := _map_rect(i, cards.size())
		card.position = rect.position
		card.size = rect.size
		var picture: Control = card.get_child(0)
		picture.size = rect.size - Vector2(16, 16)
		var plate: Label = card.get_child(1)
		plate.add_theme_font_size_override("font_size", 32 if cards.size() == 1 else 24)
		plate.reset_size.call_deferred()
		var record: Label = _map_records[cards[i]]
		var best := int(Settings.records.get(cards[i], 0))
		record.visible = best > 0
		record.text = "Rekord: vlna %d" % best
		record.reset_size()
		record.position = rect.size - record.size - Vector2(18, 18)
		if slide != 0:
			card.position.x += slide * 260.0
			card.create_tween().tween_property(card, "position:x", rect.position.x, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_appear(card)
	_map_next.visible = shown.any(func(id: String) -> bool: return Mapy.ORDER.find(id) / MAP_PAGE > _map_page)
	_map_prev.visible = _map_page > 0
	# Jediná mapa na stránce je rovnou vybraná, ať stačí jedno ťuknutí na Hrát.
	_select_map(cards[0] if cards.size() == 1 else "", false)


func _turn_maps(step: int) -> void:
	_map_page += step
	_show_map_page(step)


## Vybraná karta zežloutne a po ťuknutí se dole ukáže, co na té mapě čeká.
func _select_map(id: String, describe: bool = true) -> void:
	_picked_map = id
	for other: String in _map_cards:
		_paint(_map_cards[other], other == id)
	_map_note.text = "Ťukni na mapu" if id == "" else str(Mapy.MAPS[id]["info"]) if describe else ""
	_map_play.visible = id != ""


func close_maps() -> void:
	Hlaseni.note("Výběr mapy zavřen")
	_maps.visible = false
	maps_closed.emit()


func _build_maps() -> void:
	_maps = ColorRect.new()
	(_maps as ColorRect).color = Color(0.05, 0.07, 0.05, 0.97)
	_maps.size = Vector2(1280, 720)
	_stage.add_child(_maps)
	var title := _label(_maps)
	title.text = "Kde budeš bránit"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", GOLD)
	title.position = Vector2(0, 14)
	title.size = Vector2(1280, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for id: String in Mapy.ORDER:
		var card := _button(_maps, "")
		# Náhled je fotka bojiště (art/mapy), okraj karty ukazuje výběr.
		var picture := TextureRect.new()
		picture.texture = load("res://art/mapy/%s.jpg" % id)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.position = Vector2(8, 8)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(picture)
		var plate := _label(card)
		plate.text = Mapy.MAPS[id]["name"]
		var back_plate := StyleBoxFlat.new()
		back_plate.bg_color = Color(0.06, 0.09, 0.06, 0.88)
		back_plate.set_corner_radius_all(12)
		back_plate.set_content_margin_all(6)
		back_plate.content_margin_left = 18
		back_plate.content_margin_right = 18
		plate.add_theme_stylebox_override("normal", back_plate)
		plate.position = Vector2(20, 20)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Rekord: kam až se hráč na té mapě dostal. Malý štítek v rohu.
		var record := _label(card)
		var slip := back_plate.duplicate() as StyleBoxFlat
		slip.bg_color = Color(0.06, 0.09, 0.06, 0.72)
		slip.content_margin_left = 10
		slip.content_margin_right = 10
		slip.content_margin_top = 2
		slip.content_margin_bottom = 2
		record.add_theme_stylebox_override("normal", slip)
		record.add_theme_font_size_override("font_size", 17)
		record.add_theme_color_override("font_color", GOLD)
		record.mouse_filter = Control.MOUSE_FILTER_IGNORE
		record.visible = false
		_map_records[id] = record
		card.pressed.connect(func() -> void: _select_map(id))
		_map_cards[id] = card
	_map_next = _page_arrow(1, Vector2(1190, 270))
	_map_prev = _page_arrow(-1, Vector2(18, 270))
	_map_note = _label(_maps)
	_map_note.custom_minimum_size = Vector2(620, 0)
	_map_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_note.add_theme_font_size_override("font_size", 22)
	_map_note.position = Vector2(330, 580)
	_map_note.size = Vector2(620, 126)
	_map_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var back := _button(_maps, "Zpět")
	back.position = Vector2(70, 632)
	back.size = Vector2(220, 68)
	_paint(back, false)
	back.pressed.connect(close_maps)
	_map_play = _button(_maps, "Hrát")
	_map_play.position = Vector2(990, 632)
	_map_play.size = Vector2(220, 68)
	_paint(_map_play, true)
	_map_play.pressed.connect(func() -> void:
		if _picked_map == Settings.battle_map:
			close_maps()
		else:
			map_chosen.emit(_picked_map))


## Šipka na další nebo předchozí stránku map.
func _page_arrow(step: int, at: Vector2) -> Button:
	var button := _button(_maps, "")
	button.position = at
	button.custom_minimum_size = Vector2(72, 110)
	button.size = Vector2(72, 110)
	_paint(button, true)
	var tip := Polygon2D.new()
	tip.polygon = PackedVector2Array([Vector2(-14 * step, -28), Vector2(18 * step, 0), Vector2(-14 * step, 28)])
	tip.color = CREAM
	tip.position = Vector2(36, 53)
	button.add_child(tip)
	button.pressed.connect(_turn_maps.bind(step))
	return button


## Úvodní menu. Leží pod nastavením, takže nastavení se otevírá nad ním.
## Vlevo tlačítka, vpravo animace, která je nepřekrývá.
func _build_menu() -> void:
	_menu = Control.new()
	_menu.size = Vector2(1280, 720)
	_menu.visible = false
	add_child(_menu)
	_menu.add_child(MENU_SHOW.new())
	_menu.add_child(TIPY.new(true))
	# Panel je přidaný po animaci, takže leží nad ní.
	var side := ColorRect.new()
	side.color = PANEL
	side.size = Vector2(440, 720)
	_menu.add_child(side)
	var edge := ColorRect.new()
	edge.color = GOLD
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
	title.text = "Věžař"
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_color", CREAM)
	title.position = Vector2(0, 172)
	title.size = Vector2(440, 96)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := VBoxContainer.new()
	box.position = Vector2(40, 278)
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 7)
	_menu.add_child(box)
	_defence = _button(box, "Obrana")
	_defence.pressed.connect(func() -> void: _enter(false))
	_village = _button(box, "Osada")
	_village.pressed.connect(func() -> void: _enter(true))
	_new_game = _button(box, "Nová hra")
	_new_game.pressed.connect(func() -> void:
		if _has_save:
			_show_fresh(true)
		else:
			open_chooser(true))
	var book := _button(box, "Encyklopedie")
	book.pressed.connect(func() -> void: _book.open(_paint))
	_menu_settings = _button(box, "Nastavení")
	_menu_settings.pressed.connect(_open_settings)
	var quit := _button(box, "Konec")
	quit.pressed.connect(func() -> void: get_tree().quit())
	for button in box.get_children().filter(func(n: Node) -> bool: return n is Button):
		button.custom_minimum_size = Vector2(360, 50)
		button.add_theme_font_size_override("font_size", 26)
		_paint(button, false)
	_menu_box = box
	_build_fresh()
	_book = Encyklopedie.new()
	var version := _label(_menu)
	version.text = "Verze %d" % Version.BUILD
	version.add_theme_font_size_override("font_size", 18)
	version.add_theme_color_override("font_color", Color(0.56, 0.62, 0.57))
	version.position = Vector2(40, 684)
	_menu.add_child(_book)


## Po "Nová hra": tři velké karty, co se má začít od začátku.
func _build_fresh() -> void:
	var back := ColorRect.new()
	back.color = Color(0.11, 0.13, 0.11)
	back.size = Vector2(1280, 720)
	back.visible = false
	_menu.add_child(back)
	_fresh_box = back
	var title := _label(back)
	title.text = "Nová hra"
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", GOLD)
	title.position = Vector2(0, 16)
	title.size = Vector2(1280, 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 3:
		var card := _button(back, "")
		card.position = Vector2(24 + i * 416, 100)
		card.size = Vector2(400, 500)
		card.pressed.connect(_pick_fresh.bind(i))
		var picture: Control = NOVA_KARTA.new()
		picture.kind = i
		picture.size = card.size
		card.add_child(picture)
		_fresh_cards.append(card)
	var cancel := _button(back, "Zpět")
	cancel.position = Vector2(24, 632)
	cancel.size = Vector2(220, 68)
	cancel.add_theme_font_size_override("font_size", 28)
	_paint(cancel, false)
	cancel.pressed.connect(func() -> void: _show_fresh(false))
	var start := _button(back, "Začít")
	start.position = Vector2(956, 624)
	start.size = Vector2(300, 80)
	start.add_theme_font_size_override("font_size", 30)
	_paint(start, true)
	start.pressed.connect(_start_fresh)
	_fresh_note = _label(back)
	_fresh_note.position = Vector2(260, 650)
	_fresh_note.size = Vector2(680, 36)
	_fresh_note.add_theme_font_size_override("font_size", 24)
	_fresh_note.add_theme_color_override("font_color", Color(1.0, 0.7, 0.55))
	_fresh_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _pick_fresh(which: int) -> void:
	_fresh_pick = which
	for i in _fresh_cards.size():
		var chosen := i == which
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.2, 0.24, 0.19)
		style.set_corner_radius_all(24)
		style.set_border_width_all(6 if chosen else 2)
		style.border_color = GOLD if chosen else Color(CREAM, 0.2)
		for state: String in ["normal", "hover", "pressed"]:
			_fresh_cards[i].add_theme_stylebox_override(state, style)
	_fresh_note.text = ["Smaže uloženou osadu i obranu", "Smaže jen obranu, osada zůstane", "Smaže jen osadu, obrana zůstane"][which]


func _start_fresh() -> void:
	match _fresh_pick:
		0:
			open_chooser(true)
		1:
			_show_fresh(false)
			new_defence_chosen.emit()
		2:
			open_chooser(true, true)


func _show_fresh(on: bool) -> void:
	_fresh_box.visible = on
	_menu_box.visible = not on
	if on:
		# Celá obrazovka, i přes číslo verze v menu.
		_fresh_box.move_to_front()
		_pick_fresh(0)


## Výběr, kolik lidí s lukem půjde na zvíře. Ťuknutí mimo zavře.
var _party: Control
var _party_buttons: Array[Button] = []
signal party_chosen(count: int)


func ask_party(current: int) -> void:
	if _party == null:
		_build_party()
	for i in _party_buttons.size():
		_paint(_party_buttons[i], i + 1 == current)
	_party.visible = true
	_party.move_to_front()
	_appear(_party)


func _build_party() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.size = Vector2(1280, 720)
	shade.visible = false
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			shade.visible = false)
	add_child(shade)
	_party = shade
	var back := ColorRect.new()
	back.color = PANEL
	back.position = Vector2(290, 270)
	back.size = Vector2(700, 180)
	shade.add_child(back)
	for i in 5:
		var button := _button(back, "")
		button.position = Vector2(20 + i * 134, 24)
		button.custom_minimum_size = Vector2(124, 132)
		button.size = Vector2(124, 132)
		_put(button, "ico_bow", Rect2(30, 10, 64, 64))
		var number := _label(button)
		number.text = str(i + 1)
		number.add_theme_font_size_override("font_size", 40)
		number.position = Vector2(0, 74)
		number.size = Vector2(124, 52)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.pressed.connect(func() -> void:
			shade.visible = false
			party_chosen.emit(i + 1))
		_party_buttons.append(button)


## saved = je co ztratit, over = hra skončila porážkou (zbývá jen nová).
func show_menu(saved: bool, over: bool = false) -> void:
	_has_save = saved
	_show_fresh(false)
	_chooser.visible = false
	_defence.visible = not over
	_village.visible = not over
	# Zlaté je to, co člověk nejspíš chce zmáčknout.
	_paint(_defence, true)
	_paint(_village, true)
	_paint(_new_game, over)
	_over.visible = false
	_victory.visible = false
	_pause.visible = false
	_lost.visible = false
	_book.visible = false
	report.visible = false
	_stage.visible = false
	_menu.visible = true
	_appear(_menu)


func _enter(to_village: bool) -> void:
	if not _has_save:
		if to_village:
			open_chooser(true)
		else:
			# Obrana se ptát nemá: začne hned, osada dostane les.
			new_game_chosen.emit("les", 1 + randi() % 1000000, _pick_level, false)
		return
	hide_menu()
	game_requested.emit(to_village)


# --- Výběr nové hry ---

func _build_chooser() -> void:
	var back := ColorRect.new()
	back.color = PANEL
	back.size = Vector2(1280, 720)
	back.visible = false
	add_child(back)
	_chooser = back
	var title := _label(back)
	_chooser_title = title
	title.text = "Nová hra – vyber krajinu"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", GOLD)
	title.position = Vector2(0, 10)
	title.size = Vector2(1280, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var kinds: Array = Krajiny.ORDER + [""]
	for i in kinds.size():
		var kind: String = kinds[i]
		var card := _button(back, "")
		card.position = Vector2(36 + (i % 4) * 306, 66 + (i / 4) * 200)
		card.size = Vector2(290, 188)
		card.pressed.connect(func() -> void:
			_pick_biome = kind
			_refresh_chooser())
		_cards[kind] = card
		var picture := TextureRect.new()
		picture.position = Vector2(25, 8)
		picture.size = Vector2(240, 144)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(picture)
		_previews[kind] = picture
		var name_ := _label(card)
		name_.text = "Náhodná" if kind == "" else "%s  %s" % [Krajiny.BIOMES[kind]["name"], "★".repeat(Krajiny.BIOMES[kind]["stars"])]
		name_.add_theme_font_size_override("font_size", 22)
		name_.position = Vector2(0, 154)
		name_.size = Vector2(290, 30)
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if kind == "":
			var question := _label(card)
			question.text = "?"
			question.add_theme_font_size_override("font_size", 96)
			question.add_theme_color_override("font_color", GOLD)
			question.position = Vector2(0, 8)
			question.size = Vector2(290, 144)
			question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_about = _label(back)
	_about.position = Vector2(0, 468)
	_about.size = Vector2(1280, 32)
	_about.add_theme_font_size_override("font_size", 22)
	_about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var levels := _row(Vector2(0, 0))
	levels.reparent(back, false)
	_center(levels, 510, 14)
	_level_row = levels
	for level: String in Zvirata.DIFFICULTY:
		var button := _button(levels, Zvirata.DIFFICULTY[level]["name"])
		button.custom_minimum_size = Vector2(210, 60)
		button.pressed.connect(func() -> void:
			_pick_level = level
			_refresh_chooser())
		_levels[level] = button
	_warning = _label(back)
	_warning.position = Vector2(0, 578)
	_warning.size = Vector2(1280, 30)
	_warning.add_theme_font_size_override("font_size", 20)
	_warning.add_theme_color_override("font_color", Color(1.0, 0.6, 0.45))
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var actions := _row(Vector2(0, 0))
	actions.reparent(back, false)
	_center(actions, 624, 18)
	var leave := _button(actions, "Zpět")
	_paint(leave, false)
	leave.pressed.connect(func() -> void: _chooser.visible = false)
	var other := _button(actions, "Jiná mapa")
	_paint(other, false)
	other.pressed.connect(func() -> void:
		_pick_seed = 1 + randi() % 1000000
		_draw_previews())
	var go := _button(actions, "Začít")
	go.custom_minimum_size = Vector2(280, 72)
	go.add_theme_font_size_override("font_size", 30)
	_paint(go, true)
	go.pressed.connect(func() -> void:
		_chooser.visible = false
		if _village_only:
			_lost.visible = false
			new_village_chosen.emit(_pick_biome, _pick_seed)
		else:
			new_game_chosen.emit(_pick_biome, _pick_seed, _pick_level, _pick_village))


func open_chooser(to_village: bool, village_only: bool = false) -> void:
	Hlaseni.note("Výběr krajiny, potom: %s" % ("osada" if to_village else "obrana"))
	_village_only = village_only
	_chooser_title.text = "Nová osada – vyber krajinu" if village_only else "Nová hra – vyber krajinu"
	_level_row.visible = not village_only
	_pick_village = to_village
	_pick_seed = 1 + randi() % 1000000
	_warning.text = "Boj a jednotky zůstanou, jak jsou" if village_only else "Začátek nové hry smaže tu uloženou" if _has_save else ""
	_draw_previews()
	_refresh_chooser()
	_chooser.visible = true
	_appear(_chooser)


func _draw_previews() -> void:
	for kind: String in Krajiny.ORDER:
		_previews[kind].texture = ImageTexture.create_from_image(Krajiny.preview(kind, _pick_seed, EKO.NEW_SIZE))


func _refresh_chooser() -> void:
	for kind: String in _cards:
		_paint(_cards[kind], false)
		if kind == _pick_biome:
			var style: StyleBoxFlat = _cards[kind].get_theme_stylebox("normal").duplicate()
			style.border_color = GOLD
			style.set_border_width_all(6)
			style.bg_color = PANEL.lightened(0.12)
			for state in ["normal", "hover", "pressed", "hover_pressed"]:
				_cards[kind].add_theme_stylebox_override(state, style)
	for level: String in _levels:
		_paint(_levels[level], level == _pick_level)
	var about := "Krajina se vylosuje" if _pick_biome == "" else str(Krajiny.BIOMES[_pick_biome]["info"])
	var note: String = {"lehka": "zvíře zabije zřídka", "stredni": "zvíře může zabít",
		"tezka": "zvíře většinou zabije", "smrtelna": "zvíře zabije vždy"}[_pick_level]
	_about.text = "Stan = tvůj tábor   •   %s   •   Osada %s: %s" % [about, Zvirata.DIFFICULTY[_pick_level]["name"], note]


func hide_menu() -> void:
	_menu.visible = false
	_stage.visible = true
	_appear(_stage)


func chooser_open() -> bool:
	return (_maps != null and _maps.visible) or (_chooser != null and _chooser.visible)


func menu_open() -> bool:
	return _menu.visible


## Tlačítko Zpět v telefonu: zavře nejdřív to, co je otevřené navrchu, ze hry jde do menu, z menu ven.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or _panel == null:
		return
	# Android 16 pošle jedno stisknutí dvakrát hned po sobě (chyba Godotu 4.7, č. 123454). Druhé by hru zavřelo.
	var now := Time.get_ticks_msec()
	var again := now - _back_at < 400
	_back_at = now
	if again:
		return
	if report.visible:
		report.visible = false
	elif _panel.visible:
		_panel.close()
	elif _chooser.visible:
		_chooser.visible = false
	elif _book.visible:
		_book.visible = false
	elif _maps != null and _maps.visible:
		close_maps()
	elif _victory.visible:
		_victory.visible = false
		resume_pressed.emit()
	elif _lost.visible:
		menu_pressed.emit()
	elif _menu.visible and _fresh_box.visible:
		_show_fresh(false)
	elif _menu.visible:
		get_tree().quit()
	elif _over.visible or _pause.visible:
		menu_pressed.emit()
	elif _info.visible:
		_info.visible = false
	elif _in_village and _category != "" and _eko_row.visible:
		_open_category("")
	elif _in_village and _placing:
		build_cancelled.emit()
	elif _in_village and (_recruit_open or _shop_open or _lib_open):
		set_recruit("")
		building_closed.emit()
	elif _in_village and _person != "":
		person_command.emit("back")
	elif not _in_village and lines_open():
		close_lines()
	elif not _in_village and _pouch.icon == Art.named("ico_close"):
		sell_toggled.emit()
	elif not _in_village and (_shown != null or _build_buttons.any(func(b: Button) -> bool: return b.button_pressed)):
		clear_build()
		build_selected.emit(null)
	else:
		menu_pressed.emit()


func set_hint(text: String) -> void:
	_hint.text = text


## Tlačítka pro vybranou jednotku nebo past, null = schovat.
func show_upgrade(unit: Node2D) -> void:
	# U vybrané jednotky je dole jen vylepšení, stavění se vrátí po ťuknutí vedle.
	if unit != _shown:
		_peek_all = false
		_peeking = false
		_peek_until = 0
	_shown = unit
	var soldier := unit is Unit
	_upgrade.visible = unit != null and unit.can_upgrade()
	_place_upgrade(unit is Unit and unit.can_upgrade() and (unit.stars > 0 or unit.star_next()))
	# Pasti se nepřesouvají.
	_move.visible = unit is Unit
	_refresh_evolve()
	for button in _build_buttons:
		button.visible = unit == null and not (_locked.has(button) and button.disabled)
	_spacer.visible = unit == null
	if unit == null:
		return
	if not soldier:
		if unit.can_upgrade():
			_show_price(_upgrade, unit.upgrade_price())
			_set_upgrade_icon("up")
		set_hint("%s, úroveň %d" % [unit.data.display_name, unit.level])
		return
	if unit.can_upgrade():
		_show_price(_upgrade, unit.upgrade_price())
		_set_upgrade_icon("star" if unit.star_next() else "up_silver" if unit.stars > 0 else "up")
	_show_price(_move, unit.move_price())
	# S hvězdou místo úrovně: kolik má hvězd a stříbrných šipek.
	if unit.stars == 0:
		set_hint("%s, úroveň %d" % [unit.data.display_name, unit.level])
		return
	var rank: String = ["1 hvězda", "2 hvězdy", "velká hvězda"][unit.stars - 1]
	if unit.level > 1:
		rank += ", 1 šipka" if unit.level == 2 else ", %d šipky" % (unit.level - 1)
	set_hint("%s, %s" % [unit.data.display_name, rank])


func set_selling(on: bool) -> void:
	_pouch.icon = Art.named("ico_close" if on else "ico_sell")
	_paint(_pouch, on)


func show_confirm(price: int, at: Vector2) -> void:
	_price_label(_confirm).text = "+%d" % price
	_confirm.visible = true
	# Nad jednotkou, u horního okraje pod ní.
	var y := at.y - 108.0 if at.y > 190.0 else at.y + 40.0
	_confirm.position = Vector2(clampf(at.x - _confirm.size.x / 2.0, 8.0, 1272.0 - _confirm.size.x), clampf(y, 72.0, 580.0))
	_appear(_confirm)


func hide_confirm() -> void:
	_confirm.visible = false


func lines_open() -> bool:
	return _line_row.visible


func close_lines() -> void:
	if not _line_row.visible:
		return
	_line_row.visible = false
	_evolve_lines.modulate = Color.WHITE
	_battle_row.visible = not _in_village


## Karty řad: co je teď, co z toho bude a za kolik. Na dvě ťuknutí.
func show_lines(lines: Array) -> void:
	for child in _line_row.get_children():
		_line_row.remove_child(child)
		child.queue_free()
	for line: Dictionary in lines:
		var card := _button(_line_row, "")
		# Pět řad se musí vejít vedle sebe, posouvat se tu nedá.
		card.custom_minimum_size = Vector2(232, 64)
		_paint(card, false)
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 3)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)
		var base: Resource = line["base"]
		row.add_child(_picture(line["now"].resource_path.get_file().get_basename(), Vector2(46, 52)))
		var arrow := Ikona.new()
		arrow.shape = "next"
		arrow.custom_minimum_size = Vector2(22, 52)
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(arrow)
		var next := _picture(line["next"].resource_path.get_file().get_basename(), Vector2(46, 52))
		row.add_child(next)
		var cost := _label(row)
		cost.add_theme_font_size_override("font_size", 20)
		cost.custom_minimum_size.x = 66
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if line["open"]:
			cost.text = str(line["price"])
			card.set_meta("price", line["price"])
			card.set_meta("cost", cost)
			card.button_down.connect(func() -> void: _touched = card)
			row.add_child(_picture("ico_food", Vector2(20, 20)))
			var armed := [false]
			card.pressed.connect(func() -> void:
				if not armed[0]:
					for other in _line_row.get_children():
						_paint(other, other == card)
					armed[0] = true
					set_hint("Ťukni znovu a vyvine se celá řada: %s" % line["next"].display_name)
				else:
					line_chosen.emit(base))
		else:
			cost.text = "vlna %d" % line["wave"]
			card.disabled = true
			next.modulate = Color(1, 1, 1, 0.45)
	_line_row.visible = true
	_paint_prices()
	_battle_row.visible = false
	_evolve_lines.modulate = Color(1.5, 1.35, 0.6)


## Stavební tlačítko po vývoji řady ukazuje novou jednotku.
func set_build(base: Resource, now: Resource, price: int) -> void:
	for button in _build_buttons:
		if button.get_meta("base") != base:
			continue
		button.set_meta("data", now)
		button.set_meta("price", price)
		(button.get_child(0).get_child(0) as TextureRect).texture = Art.named(now.resource_path.get_file().get_basename())
		if not button.disabled:
			_price_label(button).text = str(price)
			_fit(button)
		_paint_prices()
		for item: Array in _tips:
			if item[0] == button:
				item[1] = [now.display_name, "", "", now] if now is UnitData else _trap_bubble(now, 1)


## Stříbrná cesta (hvězda i její šipky) stojí úplně vpravo vedle přesunu. Obyčejné vylepšení
## (šipka nebo vývoj) je vždy úplně vlevo a velké vylepšení hned za ním.
func _place_upgrade(star: bool) -> void:
	var row := _upgrade.get_parent()
	if star:
		row.move_child(_star_gap, -1)
		row.move_child(_upgrade, -1)
	elif _upgrade.get_index() > _evolve.get_index():
		row.move_child(_upgrade, _evolve.get_index())
	_frame(_upgrade, Unit.SILVER if star else Color.TRANSPARENT)
	row.move_child(_move_gap, -1)
	row.move_child(_move, -1)
	_star_gap.visible = star
	# S hvězdou už mezera před ní odsunula obě tlačítka doprava.
	_move_gap.visible = _shown is Unit and not star


func offer_tip(id: String) -> void:
	_tip_box.offer(id)


func hide_tip() -> void:
	_tip_box.visible = false


## Jednou na začátku: co dělá hvězda. Hra mezitím stojí.
func explain_star(unit: Unit) -> void:
	var was := get_tree().paused
	get_tree().paused = true
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.65)
	shade.size = Vector2(1280, 720)
	shade.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(shade)
	star_info = shade
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = GOLD
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(290, 190)
	panel.custom_minimum_size = Vector2(700, 0)
	shade.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	var icon := Ikona.new()
	icon.shape = "star"
	icon.custom_minimum_size = Vector2(46, 46)
	head.add_child(icon)
	var title := _label(head)
	title.text = "Hvězda"
	title.add_theme_font_size_override("font_size", 34)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := _button(head, "✕")
	close.custom_minimum_size = Vector2(72, 64)
	var text := _label(box)
	text.text = "Jednotka zůstane stejná. Po hvězdě sbíráš stříbrné šipky a další hvězdu. Třetí je velká a poslední.\n\nS hvězdou už se nevyvine."
	if unit.data.projectile_speed <= 0.0:
		text.text += "\nHvězda přidá i rychlost útoku a trochu dosah."
	text.text += "\nSpeciální útok jí zůstane."
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 25)
	close.pressed.connect(func() -> void:
		Settings.seen_star = true
		Settings.save_all()
		star_info = null
		shade.queue_free()
		get_tree().paused = was)


## Čísla vybrané jednotky nebo pasti.
## Čísla se ukážou ve spodní liště vždy na stejném místě: vedle vývoje a velkého vylepšení.
const POWER_AT := 356.0
## Kde začíná tlačítko s hvězdou. Dlouhá čísla se radši trochu zmenší, než aby na něj vlezla.
const POWER_END := 964.0


func _place_power() -> void:
	if _power == null:
		return
	# Čísla jsou vidět jen při podržení vylepšení nebo vývoje a chvilku po puštění.
	_power.visible = _shown != null and is_instance_valid(_shown) and _battle_row.visible \
		and (_peeking or Time.get_ticks_msec() < _peek_until)
	if not _power.visible:
		return
	if _power.get_parent() != _stage:
		_power.reparent(_stage, false)
	# V testovacím režimu můžou být vlevo tři tlačítka, pak čísla ustoupí za ně.
	var left := POWER_AT
	for button: Button in [_upgrade, _evolve, _upgrade_all]:
		if button.visible and button.position.x < 600.0:
			left = maxf(left, _battle_row.position.x + button.position.x + button.size.x + 16.0)
	var small := minf(1.0, (POWER_END - left) / maxf(_power.size.x, 1.0))
	_power.scale = Vector2(small, small)
	_power.position = Vector2(left, _battle_row.position.y + (_battle_row.size.y - 64.0 * small) / 2.0)


func _show_power() -> void:
	# Po podržení tří šipek se ukazuje konečný výsledek velkého vylepšení.
	if _peek_all:
		var plan: Dictionary = _shown.plan(_food_now, _wave_number)
		if not plan["moves"].is_empty():
			_power.show_plan(_shown, plan)
			return
	if _shown is Unit:
		_power.show_unit(_shown, _peek_evolve)
	else:
		_power.show_trap(_shown)


func _refresh_evolve() -> void:
	var soldier := _shown is Unit
	if _shown != null and not is_instance_valid(_shown):
		_shown = null
		soldier = false
	if _shown != null:
		_show_power()
	# Tři šipky jen tehdy, když zvládnou aspoň dva kroky (jeden udělá obyčejné tlačítko za stejnou cenu).
	var moves := 0
	var price := 0
	if _shown != null:
		var plan: Dictionary = _shown.plan(_food_now, _wave_number)
		moves = plan["moves"].size()
		price = plan["price"]
	_upgrade_all.visible = moves >= 2 and (_wave_number >= 6 or Settings.test_mode)
	if _upgrade_all.visible:
		_upgrade_all.disabled = false
		_price_label(_upgrade_all).text = "%d×  %d" % [moves, price]
		_fit(_upgrade_all)
	# Vývoj se nabídne, až když je jednotka vylepšená naplno.
	var next: Resource = _shown.data.evolves_to if _shown != null else null
	var ready := false
	if _shown is Unit:
		# S hvězdou už se jednotka nevyvíjí, nechává si svůj útok.
		ready = _shown.level >= _shown.data.max_level and _shown.stars == 0
	elif _shown != null:
		ready = not _shown.can_upgrade()
	_evolve.visible = next != null and (ready or Settings.test_mode)
	if not _evolve.visible:
		return
	var open: bool = _shown.can_evolve(_wave_number)
	_evolve.disabled = not open
	(_evolve.get_child(0).get_child(0) as TextureRect).texture = Art.of(next)
	if open:
		_show_price(_evolve, _shown.data.evolve_cost)
	else:
		_price_label(_evolve).text = "vlna %d" % _shown.data.evolve_wave
		_evolve.remove_meta("price")
		_fit(_evolve)
	# U zamčeného vývoje ikonka masa nedává smysl.
	(_evolve.get_child(0).get_child(2) as Control).visible = open


## Tlačítko akce: obrázek a cena, bez textu.
func _act_button(parent: Node, shape: String) -> Button:
	var button := _button(parent, "")
	button.custom_minimum_size = Vector2(140, 64)
	button.visible = false
	_paint(button, false)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	if shape == "":
		row.add_child(_picture("man", Vector2(52, 56)))
	else:
		var icon := Ikona.new()
		icon.shape = shape
		icon.custom_minimum_size = Vector2(52, 56)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var cost := _label(row)
	cost.add_theme_font_size_override("font_size", 20)
	row.add_child(_picture("ico_food", Vector2(20, 20)))
	button.button_down.connect(func() -> void: _touched = button)
	return button


func show_eko(on: bool) -> void:
	_in_village = on
	if not on and is_instance_valid(_loss):
		_loss.queue_free()
	# Rozběhnutá "+N" z druhé obrazovky sem nepatří.
	for gain_row: Array in _gains.values():
		if is_instance_valid(gain_row[0]):
			gain_row[0].queue_free()
	_gains.clear()
	if on:
		close_lines()
		hide_confirm()
	for node in [_food.get_parent(), _wave, _next, _pick_button, _pouch, _battle_row, _hint] + _bars:
		node.visible = not on
	_tray.visible = on
	_people_box.visible = on
	_map.close()
	_wood.get_parent().visible = on
	_larder.get_parent().visible = on
	_branches.get_parent().visible = on
	_stone.get_parent().visible = on
	_hides.get_parent().visible = on and _hides.text.to_int() > 0
	_recruit_open = false
	_shop_open = false
	_lib_open = false
	_info.visible = false
	_eko_hint.visible = on
	_bottom()
	for card: Variant in _cards_shown:
		if is_instance_valid(card):
			card.visible = _in_village
	if _in_village and not _waiting_cards.is_empty():
		var waiting := _waiting_cards.duplicate()
		_waiting_cards.clear()
		_show_unlocked(waiting)


## Spodní lišta osady: ukazuje vždy jen to, co se právě dá dělat.
## Nově odemčená budova vyskočí se září a její kategorie zabliká.
func set_unlocked(kinds: Array, fresh: Array) -> void:
	_open_kinds = kinds
	_open_category(_category)
	# V obraně by karta zakryla bojiště, ukáže se až v osadě.
	if not _in_village:
		_waiting_cards.append_array(fresh)
		return
	_show_unlocked(fresh)


func _show_unlocked(fresh: Array) -> void:
	if fresh.is_empty():
		return
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.12, 0.11, 0.94)
	style.set_corner_radius_all(16)
	style.set_border_width_all(4)
	style.border_color = GOLD
	style.set_content_margin_all(14)
	style.shadow_color = Color(1.0, 0.8, 0.2, 0.55)
	style.shadow_size = 18
	card.add_theme_stylebox_override("panel", style)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(card)
	_cards_shown.append(card)
	var box := VBoxContainer.new()
	card.add_child(box)
	var title := _label(box)
	title.text = "Nová budova!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", GOLD)
	var pictures := HBoxContainer.new()
	pictures.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(pictures)
	for kind: String in fresh:
		var one := VBoxContainer.new()
		pictures.add_child(one)
		one.add_child(_picture(kind, Vector2(130, 100)))
		var text := _label(one)
		text.text = EKO.NAMES[kind]
		text.add_theme_font_size_override("font_size", 20)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.reset_size()
	card.position = Vector2(640, 250) - card.size / 2.0
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2(0.2, 0.2)
	var tween := card.create_tween().set_ignore_time_scale(true)
	tween.tween_property(card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.2)
	tween.tween_property(card, "modulate:a", 0.0, 0.5)
	tween.tween_callback(card.queue_free)
	for n in _category_tiles.size():
		if CATEGORIES[n][2].any(func(k: String) -> bool: return k in fresh):
			var tile := _category_tiles[n]
			var blink := tile.create_tween().set_loops(5).set_ignore_time_scale(true)
			blink.tween_property(tile, "modulate", Color(2.0, 1.7, 0.7), 0.3)
			blink.tween_property(tile, "modulate", Color.WHITE, 0.3)


## "" = výběr kategorie, jinak budovy z ní.
func _open_category(title: String) -> void:
	_category = title
	var inside: Array = []
	for item: Array in CATEGORIES:
		if item[0] == title:
			inside = item[2]
	# Kategorie, ve které ještě nic není, se neukazuje.
	for i in _category_tiles.size():
		_category_tiles[i].visible = title == "" and CATEGORIES[i][2].any(func(k: String) -> bool: return k in _open_kinds)
	for kind: String in _eko_buttons:
		_eko_buttons[kind].visible = kind in inside and kind in _open_kinds
	for choice in _farm_choices:
		choice.visible = title == "Farma"
	_category_back.visible = title != ""
	_appear(_eko_row)


func _bottom() -> void:
	var now: HBoxContainer = null
	if _in_village:
		now = _place_row if _placing else _craft_row if _shop_open else _lib_row if _lib_open else _recruit_row if _recruit_open else _person_row if _person != "" else _eko_row
		# Nápověda leží těsně nad lištou.
		_eko_hint.position.y = ROW_Y - (112 if _shop_open and _queued > 0 else 48)
	_craft_queue.visible = _in_village and _shop_open and not _placing and _queued > 0
	for row: HBoxContainer in [_place_row, _craft_row, _lib_row, _recruit_row, _person_row, _eko_row]:
		if row == now and not row.visible:
			_appear(row)
		row.visible = row == now
	_info_button.visible = now != null and now == _eko_row
	_lasso_button.visible = now != null and (now == _eko_row or now == _person_row)


## Při rozmisťování stavby jsou dole jen Postavit a Zrušit.
func show_placing(active: bool, fits: bool) -> void:
	_placing = active
	_place_ok.disabled = not fits
	_bottom()


## Kdo je označený: "", "man" nebo "woman".
func show_person(kind: String) -> void:
	var parts := kind.split(":")
	if parts[0] != _person:
		_person_open = ""
	_person = parts[0]
	_person_parts = parts
	_open_person(_person_open)
	_bottom()


## "" = dvě volby, "craft" = co vyrobit, "send" = kam poslat.
func _open_person(what: String) -> void:
	var can_craft := "mallet" in _person_parts
	_person_open = "" if what == "craft" and not can_craft else what
	_person_groups["craft"].visible = _person_open == "" and can_craft
	_person_groups["send"].visible = _person_open == ""
	var man := _person == "man" or "man" in _person_parts
	var woman := _person == "woman" or "woman" in _person_parts
	var shown := {"mallet": "mallet" in _person_parts, "chop": man, "farm": woman,
		"build": true, "explore": true, "collect": true, "stop": true}
	for key: String in _person_buttons:
		var level := "craft" if key in CRAFT_BUTTONS else "" if key == "build" else "send"
		_person_buttons[key].visible = shown[key] and _person_open == level
	_person_back.visible = _person_open != ""
	_person_cancel.visible = _person_open == ""
	_appear(_person_row)


## Barevné tlačítko: hnědé se vyrábí, modré se posílá.
func _tint(button: Button, fill: Color, edge: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = fill.lightened(0.15) if state.ends_with("pressed") else fill
		style.set_corner_radius_all(14)
		style.set_border_width_all(3)
		style.border_color = edge
		button.add_theme_stylebox_override(state, style)


## Počítadlo suroviny: ikonka a číslo.
func _counter(parent: Node, kind: String) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)
	var icon := TextureRect.new()
	icon.texture = Art.named("ico_" + kind)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(40, 56)
	box.add_child(icon)
	var number := _label(box)
	number.add_theme_color_override("font_outline_color", Color.BLACK)
	number.add_theme_constant_override("outline_size", 8)
	return number


## Text tlačítka s ikonkou suroviny za cenou.
func _price(button: Button, text: String, kind: String, width: int = 30) -> void:
	button.text = text
	button.icon = Art.named("ico_" + kind)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.add_theme_constant_override("icon_max_width", width)


## Malé zelené "+N" pod počítadlem nahoře. Co přijde rychle po sobě, se sečte, ať se čísla nepřekrývají.
func gain(kind: String, amount: int) -> void:
	var counter: Label = {"food": _larder if _in_village else _food, "wood": _wood, "branch": _branches, "stone": _stone, "hide": _hides}[kind]
	if not counter.is_visible_in_tree() or amount <= 0:
		return
	var now := Time.get_ticks_msec()
	if _gains.has(kind):
		var last: Array = _gains[kind]
		if is_instance_valid(last[0]):
			# V boji se nesčítá: pod masem je stejné číslo jako u padlého zvířete.
			if now - last[2] < 700 and not (kind == "food" and not _in_village):
				amount += last[1]
			last[0].queue_free()
	var label := _label(_stage)
	_gains[kind] = [label, amount, now]
	label.text = "+%d" % amount
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.4))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.position = counter.global_position + Vector2(0, 48)
	label.scale = Vector2.ONE * 1.35
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.18)
	tween.parallel().tween_property(label, "position:y", label.position.y - 10.0, 1.4)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.0).set_delay(0.6)
	tween.chain().tween_callback(label.queue_free)


func set_eko(wood: int) -> void:
	_wood.text = str(wood)
	# Na co není dřevo, má červenou cenu (ťuknout jde, napíše, kolik chybí).
	for kind: String in _eko_buttons:
		var price: Label = _eko_prices[kind]
		price.add_theme_color_override("font_color", Color.WHITE if wood >= EKO.COSTS[kind] else Color(1.0, 0.5, 0.4))
	for price: Label in _farm_prices:
		price.add_theme_color_override("font_color", Color.WHITE if wood >= EKO.COSTS["farm"] else Color(1.0, 0.5, 0.4))


func set_larder(count: int) -> void:
	_larder.text = "∞" if Settings.test_mode else str(count)


func set_stone(count: int) -> void:
	_stone.text = str(count)


func set_hides(count: int) -> void:
	_hides.text = str(count)
	_hides.get_parent().visible = _in_village and count > 0


## Kolik čeho leží na skládku a co se vyrábí.
func set_carver(stock: Dictionary, queue: Array) -> void:
	for tool: String in _tool_buttons:
		_tool_buttons[tool].text = str(stock[tool]) if stock.get(tool, 0) > 0 else ""
	for child in _craft_queue.get_children():
		_craft_queue.remove_child(child)
		child.queue_free()
	_queued = queue.size()
	_carve_bar = null
	for i in queue.size():
		var slot := _button(_craft_queue, "")
		slot.custom_minimum_size = Vector2(58, 58)
		_paint(slot, false)
		if i == 0:
			_carve_bar = ColorRect.new()
			_carve_bar.color = Color(1.0, 0.63, 0.2, 0.45)
			_carve_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_carve_bar.position = Vector2(3, 55)
			_carve_bar.size = Vector2(52, 0)
			slot.add_child(_carve_bar)
		_put(slot, "ico_" + queue[i], Rect2(9, 7, 40, 44))
		var cross := _label(slot)
		cross.text = "×"
		cross.position = Vector2(42, -5)
		cross.add_theme_font_size_override("font_size", 20)
		slot.pressed.connect(func() -> void: tool_cancelled.emit(i))
	_bottom()


## Rozdělaný výrobek se v prvním okénku fronty plní odspodu.
func set_carving(part: float) -> void:
	if _carve_bar != null and is_instance_valid(_carve_bar):
		_carve_bar.position.y = 55.0 - 52.0 * part
		_carve_bar.size.y = 52.0 * part


## Dva prsty nad otevřenou mapou přibližují mapu, ne osadu. false = mapa není otevřená.
func zoom_map(factor: float, at: Vector2) -> bool:
	if not _map.visible:
		return false
	_map.zoom_by(factor, at)
	return true


func open_map(village: Node2D) -> void:
	_map.open(village)


func set_branches(count: int) -> void:
	_branches.text = str(count)


## Výzkum je vidět, až se najde jeho surovina. ✓ = hotovo, číslo = zbývající sekundy.
func set_library(found: Dictionary, done: Dictionary, current: Dictionary) -> void:
	for what: String in _lib_buttons:
		var entry: Dictionary = _lib_buttons[what]
		var running: bool = current.get("what", "") == what
		entry["button"].visible = found.has(EKO.RESEARCH[what]["need"]) or done.has(what)
		entry["cost"].visible = not running and not done.has(what)
		entry["state"].text = "✓" if done.has(what) else "%d s" % ceili(current["left"]) if running else ""


## Tlačítka verbování místo stavění, "" = zpět na stavění.
func set_recruit(kind: String) -> void:
	_shop_open = kind == "carver" and _in_village
	_recruit_open = kind != "" and kind != "carver" and kind != "library" and _in_village
	_lib_open = kind == "library" and _in_village
	_mine.visible = kind == "quarry"
	# Stan se nebourá.
	_wreck.visible = kind != "tent"
	for button in _recruit_buttons:
		button.visible = EKO.RECRUIT.has(kind)
	if EKO.RECRUIT.has(kind):
		var cost: int = EKO.RECRUIT[kind]["cost"]
		for price in _recruit_prices:
			price.text = str(cost)
	_bottom()


## Domeček s lidmi uvnitř: tlačítko se šipkou je pustí ven.
func set_inside(count: int) -> void:
	for child in _out_count.get_children():
		_out_count.remove_child(child)
		child.queue_free()
	for i in count:
		_out_count.add_child(_picture("man", Vector2(46, 62)))
	var arrow := _label(_out_count)
	arrow.text = "↑"
	arrow.add_theme_font_size_override("font_size", 36)
	arrow.add_theme_color_override("font_color", Color(0.55, 1.0, 0.4))
	_out.visible = count > 0


## Fronta verbování: obrázky čekajících a křížek. Ťuknutím se poslední zruší a jídlo vrátí.
func set_queue(arts: Array) -> void:
	for child in _queue_pictures.get_children():
		_queue_pictures.remove_child(child)
		child.queue_free()
	if _queue.has_node("cross"):
		var old := _queue.get_node("cross")
		_queue.remove_child(old)
		old.queue_free()
	_hide_slot(_queue, arts.is_empty())
	if arts.is_empty():
		return
	# Kdo je na řadě, kolik jich čeká a křížek na zrušení posledního.
	var who := _picture("man" if arts[0] == "worker" else "woman", Vector2(36, 66))
	who.texture = _trimmed("man" if arts[0] == "worker" else "woman")
	_queue_pictures.add_child(who)
	var count := _label(_queue_pictures)
	count.text = " %d" % arts.size()
	count.add_theme_font_size_override("font_size", 30)
	var cross := _picture("ico_cancel", Vector2.ZERO)
	cross.position = Vector2(SIDE - 30, 4)
	cross.size = Vector2(26, 26)
	_queue.add_child(cross)
	cross.name = "cross"


## Schované tlačítko, které si drží místo.
func _hide_slot(button: Button, hidden: bool) -> void:
	button.modulate.a = 0.0 if hidden else 1.0
	button.disabled = hidden
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE if hidden else Control.MOUSE_FILTER_STOP


func set_recruiting(part: float) -> void:
	_recruit_part = part
	_recruit_fill.queue_redraw()


func _draw_recruit() -> void:
	if _recruit_part <= 0.0:
		return
	var box := _recruit_fill.size - Vector2(4, 4)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.63, 0.2, 0.34)
	style.set_corner_radius_all(12)
	var width := box.x * _recruit_part
	if width < box.x - 12.0:
		style.corner_radius_top_right = 0
		style.corner_radius_bottom_right = 0
	_recruit_fill.draw_style_box(style, Rect2(Vector2(2, 2), Vector2(maxf(width, 12.0), box.y)))


## Velký nápis uprostřed nahoře, pomalu se objeví a zase zmizí.
## Někdo zahynul: 3,5 s bliká vykřičník, klepnutím se pohled přesune na to místo.
func loss_mark(at: Vector2, village: Node2D) -> void:
	if is_instance_valid(_loss):
		_loss.queue_free()
	var mark := Button.new()
	_loss = mark
	mark.focus_mode = Control.FOCUS_NONE
	mark.position = Vector2(590, 96)
	mark.size = Vector2(100, 100)
	for state in ["normal", "hover", "pressed", "focus"]:
		mark.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mark.draw.connect(func() -> void:
		var middle := Vector2(50, 50)
		var dark := Color(0.14, 0.07, 0.05)
		var cream := Color(1.0, 0.93, 0.8)
		mark.draw_circle(middle, 44.0, dark)
		mark.draw_circle(middle, 39.0, Color(0.82, 0.2, 0.14))
		mark.draw_colored_polygon(PackedVector2Array([Vector2(41, 22), Vector2(59, 22), Vector2(54, 58), Vector2(46, 58)]), cream)
		mark.draw_circle(Vector2(50, 71), 7.5, cream))
	_stage.add_child(mark)
	mark.pressed.connect(func() -> void:
		village.map_go(at)
		mark.queue_free())
	var blink := mark.create_tween().set_loops(7).set_ignore_time_scale(true)
	blink.tween_property(mark, "modulate:a", 0.25, 0.25)
	blink.tween_property(mark, "modulate:a", 1.0, 0.25)
	blink.finished.connect(mark.queue_free)


func announce(text: String) -> void:
	var label := _label(_stage)
	label.text = text
	label.position = Vector2(0, 130)
	label.size = Vector2(1280, 60)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.04))
	label.add_theme_constant_override("outline_size", 10)
	label.modulate.a = 0.0
	var tween := label.create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 1.2)
	tween.tween_interval(3.0)
	tween.tween_property(label, "modulate:a", 0.0, 1.8)
	tween.tween_callback(label.queue_free)


func set_people(total: int, idle: int, most: int) -> void:
	_people_count.text = "%d/%d" % [total, most]
	_idle_count.text = str(idle)
	_idle.modulate.a = 1.0 if idle > 0 else 0.45


func set_eko_hint(text: String) -> void:
	_eko_hint.text = text


## Zruší vybranou stavbu (odmáčkne tlačítka).
func clear_build() -> void:
	for button in _build_buttons:
		button.button_pressed = false
	_paint_prices()


## Na tohle není dost masa: cena i počítadlo se zavrtí, chrastí kosti.
func no_food(button: Button = null) -> void:
	Zvuk.play("bones", -4.0)
	if button == null:
		for build in _build_buttons:
			if build.button_pressed and build.is_visible_in_tree():
				button = build
		if button == null and is_instance_valid(_touched):
			button = _touched
	for part: Control in [_food.get_parent(), button]:
		if part == null or not part.is_visible_in_tree():
			continue
		part.pivot_offset = part.size / 2.0
		part.rotation = 0.0
		var tween := part.create_tween()
		for turn: float in [0.07, -0.07, 0.04, -0.04, 0.0]:
			tween.tween_property(part, "rotation", turn, 0.07)
	if _food.get_parent().is_visible_in_tree():
		# Počítadlo na chvíli zrůžoví.
		_blink = Time.get_ticks_msec() + 900
		_paint_prices()


## Ceny, na které není maso, jsou červené.
func _paint_prices() -> void:
	for button in _build_buttons:
		_paint_price(button)
	for button: Button in [_upgrade, _move, _evolve]:
		if button != null and button.has_meta("price"):
			_paint_price(button)
	if _line_row != null:
		for card in _line_row.get_children():
			if card is Button and card.has_meta("price"):
				_paint_price(card)
	# Dokud je vybraná stavba, na kterou není, svítí červeně i počítadlo.
	var wanting := Time.get_ticks_msec() < _blink or _build_buttons.any(func(b: Button) -> bool:
		return b.button_pressed and _poor(b))
	_food.add_theme_color_override("font_color", POOR if wanting else CREAM)


func set_food(value: int) -> void:
	# Maso přibylo: varovné zrůžovění hned zmizí.
	if value > _food_now:
		_blink = 0
	_food_now = value
	if _shown != null and is_instance_valid(_shown) and _shown is Unit:
		_refresh_evolve()
	_food.text = "∞" if Settings.test_mode else str(value)
	_paint_prices()


## Údaj nahoře na chvilku poskočí a zabarví se.
func _flash(label: Label, color: Color) -> void:
	if not label.is_visible_in_tree():
		return
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2.ONE * 1.22
	label.modulate = color
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate", Color.WHITE, 0.6)


const NocZnak := preload("res://scripts/noc_znak.gd")
var _night_sign: Control
var _night_big: Control
var _night_word: Label
var _night_kind := ""
var _night_show := 0.0


## Znak noci vpravo od tlačítek nahoře; při změně se na chvíli ukáže velký s názvem.
func set_night(kind: String, left: float) -> void:
	if _night_sign == null:
		if kind == "":
			return
		_night_sign = NocZnak.new()
		_night_sign.position = Vector2(1040, 8)
		_night_sign.size = Vector2(56, 56)
		_night_big = NocZnak.new()
		_night_big.position = Vector2(560, 210)
		_night_big.size = Vector2(160, 160)
		_night_word = _label(_stage)
		_night_word.position = Vector2(440, 376)
		_night_word.size = Vector2(400, 60)
		_night_word.add_theme_font_size_override("font_size", 44)
		_night_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for part: Control in [_night_sign, _night_big]:
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(_night_sign)
		_stage.add_child(_night_big)
		# Hned nad horní lištu, ať menu a výběr mapy zůstanou navrch.
		var bar: Node = _wave
		while bar.get_parent() != _stage:
			bar = bar.get_parent()
		var at := bar.get_index() + 1
		for part: Control in [_night_sign, _night_big, _night_word]:
			_stage.move_child(part, at)
			at += 1
	if kind != _night_kind:
		_night_kind = kind
		_night_show = 2.4 if kind != "" else 0.0
		_night_word.text = "Úplněk" if kind == "moon" else "Tma"
	_night_show = maxf(_night_show - get_process_delta_time(), 0.0)
	_night_sign.call("show_kind", kind, left)
	_night_big.call("show_kind", kind if _night_show > 0.0 else "", 0.0)
	_night_word.visible = _night_show > 0.0
	var grow := clampf((2.4 - _night_show) / 0.5, 0.0, 1.0)
	_night_big.pivot_offset = _night_big.size / 2.0
	_night_big.scale = Vector2.ONE * lerpf(0.4, 1.0, grow)
	_night_big.modulate.a = minf(_night_show / 0.6, 1.0)
	_night_word.modulate.a = _night_big.modulate.a


func set_wave(number: int, countdown: float, full: bool) -> void:
	# Kolik vln zbývá, hráč neví.
	_wave.text = "Vlna: %d" % number
	if number != _wave_number:
		_flash(_wave, GOLD)
		_wave_number = number
		_refresh_evolve()
	_refresh_locks(number)
	_next.disabled = full or Time.get_ticks_msec() < _next_until
	_next.text = "Další vlna (%d s)" % ceili(countdown) if countdown >= 0.0 else "Další vlna" if number > 0 else "Spustit 1. vlnu"


func _refresh_locks(wave: int) -> void:
	for button: Button in _locked:
		var data: UnitData = _locked[button]
		var shut := wave < data.unlock_wave and not Settings.test_mode
		if button.disabled == shut:
			continue
		button.disabled = shut
		# Co ještě není odemčené, vůbec není vidět.
		button.visible = not shut and _shown == null
		_price_label(button).text = "vlna %d" % data.unlock_wave if shut else str(button.get_meta("price"))
		_paint_prices()


var _boss_box: Control
var _boss_left := 1.0


## Pruh životů finálního bosse nahoře (ratio < 0 = není tu).
func set_boss(title: String, ratio: float) -> void:
	if ratio < 0.0 or _in_village:
		if _boss_box != null:
			_boss_box.visible = false
		return
	if _boss_box == null:
		_boss_box = Control.new()
		_boss_box.position = Vector2(340, 84)
		_boss_box.size = Vector2(600, 56)
		_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(_boss_box)
		# Hned nad lištami, ať ho nabídky a výběr map překryjí.
		_stage.move_child(_boss_box, _tray.get_index())
		_boss_box.draw.connect(func() -> void:
			# O 15 % menší, střed zůstává na místě.
			_boss_box.draw_set_transform(Vector2(45, 4.5), 0.0, Vector2(0.85, 0.85))
			_boss_box.draw_rect(Rect2(0, 30, 600, 24), Color(0.95, 0.85, 0.6))
			_boss_box.draw_rect(Rect2(3, 33, 594, 18), Color(0.14, 0.03, 0.08))
			_boss_box.draw_rect(Rect2(3, 33, 594.0 * _boss_left, 18), Color(0.72, 0.12, 0.3))
			# Rysky: po každé třetině zařve.
			for i in [1, 2]:
				_boss_box.draw_rect(Rect2(2 + 198 * i, 33, 3, 18), Color(0.95, 0.85, 0.6)))
		var name_ := _label(_boss_box)
		name_.name = "Jmeno"
		name_.size = Vector2(600, 28)
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_.add_theme_font_size_override("font_size", 26)
		name_.add_theme_color_override("font_outline_color", Color.BLACK)
		name_.add_theme_constant_override("outline_size", 8)
	_boss_box.visible = true
	(_boss_box.get_node("Jmeno") as Label).text = title.to_upper()
	if not is_equal_approx(_boss_left, ratio):
		_boss_left = clampf(ratio, 0.0, 1.0)
		_boss_box.queue_redraw()


var _boss_test: Button


func show_boss_test(on: bool) -> void:
	if _boss_test == null:
		if not on:
			return
		_boss_test = _icon_square(_stage, "pickaxe")
		_boss_test.icon = Art.named("vrana_prokleta_0")
		_boss_test.position = Vector2(1024, 8)
		_boss_test.custom_minimum_size = Vector2(72, 56)
		_boss_test.add_theme_constant_override("icon_max_width", 48)
		_boss_test.pressed.connect(func() -> void: boss_test_pressed.emit())
		_stage.move_child(_boss_test, _tray.get_index())
	_boss_test.visible = on and not _in_village


## Rudý okraj obrazovky, dokud boss zuří.
func rage(time: float) -> void:
	var veil := TextureRect.new()
	var shade := GradientTexture2D.new()
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.55, 1.0])
	colors.colors = PackedColorArray([Color(0.85, 0.05, 0.0, 0.0), Color(0.85, 0.05, 0.0, 0.62)])
	shade.gradient = colors
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1.08, 0.5)
	shade.width = 320
	shade.height = 180
	veil.texture = shade
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.size = Vector2(1280, 720)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(veil)
	_stage.move_child(veil, 0)
	veil.modulate.a = 0.0
	var tween := veil.create_tween()
	tween.tween_property(veil, "modulate:a", 1.0, 0.25)
	tween.tween_interval(maxf(time - 0.7, 0.1))
	tween.tween_property(veil, "modulate:a", 0.0, 0.45)
	tween.tween_callback(veil.queue_free)


## Ohlášení bosse: obrazovka potemní a přes ni velké jméno.
func boss_intro(title: String) -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.08, 0.0, 0.1, 0.62)
	veil.size = Vector2(1280, 720)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(veil)
	for line: Array in [["FINÁLNÍ BOSS", 40, 262.0, Color(0.95, 0.85, 0.6)], [title.to_upper(), 84, 310.0, Color(0.95, 0.25, 0.35)]]:
		var label := _label(veil)
		label.text = line[0]
		label.position = Vector2(0, line[2])
		label.size = Vector2(1280, 100)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", line[1])
		label.add_theme_color_override("font_color", line[3])
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 16)
	veil.modulate.a = 0.0
	var tween := veil.create_tween().set_ignore_time_scale(true)
	tween.tween_property(veil, "modulate:a", 1.0, 0.3)
	tween.tween_interval(2.0)
	tween.tween_property(veil, "modulate:a", 0.0, 0.6)
	tween.tween_callback(veil.queue_free)


func show_lost() -> void:
	_lost.visible = true
	_appear(_lost)


func lost_shown() -> bool:
	return _lost.visible or _chooser.visible


## fresh = jméno mapy, která se právě otevřela ("" = žádná).
func show_victory(map_name: String, fresh: String) -> void:
	_victory_title.text = "Vyhráno!"
	_victory_text.text = "%s je ubráněné." % map_name if fresh == "" else "%s je ubráněné.\nOtevřela se mapa %s." % [map_name, fresh]
	_pause.visible = false
	_victory.visible = true
	_victory.move_to_front()
	_appear(_victory)


func show_game_over(wave: int) -> void:
	_over_text.text = "Tábor padl\nDošel(a) jsi do vlny %d" % wave
	_over.visible = true
	_appear(_over)


func _open_settings() -> void:
	_panel.open(_menu.visible, _in_village)
	settings_opened.emit()


func _on_build_pressed(button: Button, data: Resource) -> void:
	for other in _build_buttons:
		if other != button:
			other.button_pressed = false
	build_selected.emit(data if button.button_pressed else null)
	_paint_prices()
	if button.button_pressed and not Settings.test_mode and _food_now < int(button.get_meta("price")):
		no_food(button)


## Nápověda leží nad spodní lištou, ať se do ní vejdou všechna tlačítka.
func _hint_label() -> Label:
	var label := _label(_stage)
	label.position = Vector2(16, 604)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	return label


## Řada tlačítek uprostřed obrazovky; prázdné místo vedle propouští ťuknutí do mapy.
func _center(row: HBoxContainer, y: float, gap: int) -> void:
	row.position = Vector2(0, y)
	row.size.x = 1280
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", gap)


func _row(pos: Vector2) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.position = pos
	row.add_theme_constant_override("separation", 32)
	# Mezery mezi tlačítky nesmí sebrat ťuknutí do mapy (puštění prstu by tam zmizelo).
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(row)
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
	button.button_down.connect(_squeeze.bind(button, true))
	button.button_up.connect(_squeeze.bind(button, false))
	button.pressed.connect(func() -> void: Zvuk.play("tap"))
	parent.add_child(button)
	return button
