extends ColorRect
## Encyklopedie: ukazuje jen to, s čím se už hráč potkal (Settings.known).

const Art := preload("res://scripts/art.gd")
const Schopnost := preload("res://scripts/schopnost.gd")
const Eko := preload("res://scripts/eko.gd")
const Zvirata := preload("res://scripts/zvirata.gd")
const CONFIG := preload("res://data/game.tres")
const GOLD := Color(0.92, 0.75, 0.39)
const CREAM := Color(0.953, 0.933, 0.894)

const TABS := [["u", "Jednotky"], ["t", "Pasti"], ["e", "Nepřátelé"], ["b", "Osada"], ["z", "Zvířata"]]
const BUILDING_INFO := {
	"tent": "Začátek osady. Žena sem nosí plody.",
	"sawmill": "Nosí se sem dřevo. Kácení je rychlejší.",
	"farm": "Sad, pšenice, kukuřice nebo slepice pro ženu. K prasatům a kravám jen muž, občas z nich je kůže.",
	"house": "Verbování lidí za jídlo. Nosí se sem dřevo.",
	"townhall": "Levnější a rychlejší verbování.",
	"lodge": "Lesník sází a ošetřuje stromy.",
	"quarry": "Kameník opracovává kámen, který muži nosí ze skal. Jde vylepšit na důl.",
	"mine": "Až 3 horníci kopou kámen. Každých 25 kamenů chce 5 dřeva na výztuhy.",
	"carver": "Řezbář vyrábí sekyru, motyku, kladivo a luk. Sekyry a motyky vyrobí vždy dvě. Luk potřebuje kůži od prasat nebo krav.",
}
## Co zvíře umí navíc (klíč je začátek jména souboru).
const ENEMY_INFO := {
	"parasaurolophus": "Zatroubí a zvířata kolem poběží rychleji.",
	"dilophosaurus": "Plive jed, zasažená jednotka 2,5 s nebojuje.",
	"zombie": "Za úplňku leze z hrobu. Když hrob rozbiješ krumpáčem, nevyleze.",
	"zombivlk": "Když ho dorazíš, opadá z něj maso a vydrží ještě jednu ránu.",
	"vdova": "Vodí s sebou malé černé pavouky.",
	"snek": "Pomalý a tvrdý, jednotky mu uberou o pětinu méně.",
	"netopyr": "Chodí hlavně ze začátku, později ho střídá upírský.",
	"smrtak": "Velmi vzácný. Zvedá padlé, za ty už jídlo není.",
	"smrtihlav": "Boss. Přiletí každou desátou vlnu od patnácté.",
	"had": "Boss. Plazí se každou desátou vlnu od dvacáté.",
	"boar": "Zraněný vyrazí sprintem, bahno ho zastaví.",
	"hyena": "Zraněná vyrazí sprintem, bahno ji zastaví.",
	"nosorozec": "Finální boss Soutěsky. Kdykoli má před sebou stěnu, rozzuří se, vrazí do ní a na 2,5 s omráčí jednotky za ní.",
	"hippo": "Tlustá kůže: jednotky mu uberou o třetinu méně, pasti stejně jako jiným. V brodu se potopí: střely ho netrefí.",
	"krokodyl": "V brodu se potopí: střely ho netrefí, dosáhne na něj jen boj zblízka a pasti.",
	"vydra": "V brodu běží o čtvrtinu rychleji, než běží po suchu.",
	"tapir": "Bahno ho nezpomalí.",
	"ropucha": "Občas skočí o 4 pole dopředu, v zatáčce šikmo přes roh. Ve vzduchu ji netrefí pasti ani boj zblízka.",
	"pakun": "Když jsou spolu aspoň tři, běží rychleji.",
	"obri_orel": "Velmi vzácný: za hru přiletí jednou nebo dvakrát.",
	"aligator": "Finální boss Brodu. Číhá v tůňce u vstupu.",
	"sob": "Přibíhá s družinou a žene ji dopředu. Kdo projde bahnem, už nezrychlí.",
	"turtle_": "Pomalá a tvrdá. Když praskne krunýř, běží mnohem rychleji.",
}
const TRAP_INFO := {"stake": "Jde dvakrát vylepšit. Ubere díl ze zbývajícího života, dohromady nejvýš polovinu.", "stakes": "Vyvinutý kůl: tři hroty, ubere mnohem víc. S nimi pasti vezmou zvířeti až 70 % života.", "mud": "Jde dvakrát vylepšit, čím tmavší, tím víc zpomaluje."}

var _list: VBoxContainer
var _scroll: ScrollContainer
var _tabs: Array[Button] = []
var _tab: String = "u"
var _paint_more: Callable
## Jednotky se čtou po řadách: nahoře se vybere, od koho řada začíná.
const LINES := ["club", "stone", "net", "gastraphetes"]
const TRAP_ORDER := ["stake", "stakes", "mud"]
var _line: String = "club"
var _picks: HBoxContainer
var _chips: Array[Button] = []
## Kůly jsou schované pod kůlem, dokud si je hráč nerozbalí.
var _stakes_open: bool = false
## Posouvání prstem si hlídá encyklopedie sama (na telefonu samo nechodilo).
var _drag_from: float = -1.0
var _drag_scroll: int = 0
var _dragged: bool = false
const UnitScript := preload("res://scripts/unit.gd")
## Rozbalené srovnání vylepšení (vždy jen jedno).
var _info: PanelContainer
var _info_key: String = ""


func _init() -> void:
	color = Color(0.11, 0.129, 0.118)
	size = Vector2(1280, 720)
	visible = false


func open(paint: Callable) -> void:
	if _list == null:
		_build(paint)
	visible = true
	_show(_tab, paint)


func _build(paint: Callable) -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(20, 14)
	row.size = Vector2(1240, 64)
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for item: Array in TABS:
		var button := _button(row, item[1])
		button.custom_minimum_size = Vector2(190, 64)
		var key: String = item[0]
		button.pressed.connect(func() -> void: _show(key, paint))
		_tabs.append(button)
	var close := _button(row, "Zpět")
	close.custom_minimum_size = Vector2(190, 64)
	close.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	paint.call(close, true)
	close.pressed.connect(func() -> void: visible = false)
	_picks = HBoxContainer.new()
	_picks.position = Vector2(20, 90)
	_picks.size = Vector2(1240, 88)
	_picks.add_theme_constant_override("separation", 12)
	add_child(_picks)
	for root: String in LINES:
		var data: UnitData = load("res://data/units/%s.tres" % root)
		var chip := _button(_picks, data.display_name)
		chip.custom_minimum_size = Vector2(0, 88)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.icon = Art.named(root)
		chip.expand_icon = true
		chip.add_theme_constant_override("icon_max_width", 76)
		chip.set_meta("line", root)
		chip.pressed.connect(func() -> void:
			_line = root
			_show("u", paint))
		_chips.append(chip)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(20, 92)
	_scroll.size = Vector2(1240, 614)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_list)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		_drag_from = -1.0
		return
	if event is InputEventScreenTouch:
		var inside: bool = event.pressed and event.index == 0 and _scroll.get_global_rect().has_point(event.position)
		_drag_from = event.position.y if inside else -1.0
		if event.pressed:
			_dragged = false
		_drag_scroll = _scroll.scroll_vertical
	elif event is InputEventScreenDrag and event.index == 0 and _drag_from >= 0.0:
		_scroll.scroll_vertical = _drag_scroll + int(_drag_from - event.position.y)
		if absf(_drag_from - event.position.y) > 14.0:
			_dragged = true


func _button(parent: Node, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 24)
	parent.add_child(button)
	return button


func _show(tab: String, paint: Callable) -> void:
	_tab = tab
	_paint_more = paint
	for i in _tabs.size():
		paint.call(_tabs[i], TABS[i][0] == tab)
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0
	var known: Array = Settings.known.filter(func(k: String) -> bool: return k.begins_with(tab + ":"))
	var total := 0
	# Řada, ze které hráč ještě nic neviděl, se nenabízí.
	_picks.visible = tab == "u"
	for chip in _chips:
		var root: String = chip.get_meta("line")
		chip.visible = "u:" + root in Settings.known
		paint.call(chip, root == _line)
	_scroll.position.y = 188.0 if tab == "u" else 92.0
	_scroll.size.y = 706.0 - _scroll.position.y
	match tab:
		"u":
			total = _line_rows()
		"t":
			total = _data_rows("res://data/traps/", known)
		"e":
			total = _data_rows("res://data/enemies/", known)
		"b":
			total = BUILDING_INFO.size()
			for kind: String in BUILDING_INFO:
				if "b:" + kind in known:
					_entry(kind, Eko.NAMES[kind], BUILDING_INFO[kind] + (" Cena %d dřeva a %d kamene." % [Eko.MINE_PRICE["wood"], Eko.MINE_PRICE["stone"]] if kind == "mine" else " Cena %d dřeva." % Eko.COSTS[kind] if Eko.COSTS[kind] > 0 else ""))
		"z":
			total = Zvirata.SPECIES.size()
			for kind: String in Zvirata.SPECIES:
				if "z:" + kind in known:
					var info: Dictionary = Zvirata.SPECIES[kind]
					var mode: String = {"flee": "Plaché, před člověkem utíká.", "attack": "Útočí, když člověka zahlédne.", "defend": "Zblízka se brání."}[info["mode"]]
					var tough := "Slabé, stačí opatrný lovec." if info["need"] <= 1 else "Silné, nechoď na něj sama ani sám." if info["need"] <= 3 else "Velmi nebezpečné, chce celou loveckou tlupu."
					_entry("an_%s_0" % kind, info["name"], "%s %s Maso: %d." % [mode, tough, info["meat"]])
	var foot := Label.new()
	foot.text = "Objeveno %d z %d" % [_list.get_child_count() + (1 if tab == "t" and not _stakes_open and "t:stakes" in known and "t:stake" in known else 0), total]
	foot.add_theme_font_size_override("font_size", 22)
	foot.add_theme_color_override("font_color", GOLD)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(foot)


## Vybraná řada od začátku až po poslední evoluci. Vrací, kolik má stupňů.
func _line_rows() -> int:
	var data: UnitData = load("res://data/units/%s.tres" % _line)
	var total := 0
	while data != null:
		total += 1
		var key := data.resource_path.get_file().get_basename()
		if "u:" + key in Settings.known:
			_upgrade_buttons(_entry(key, data.display_name, _unit_text(data)), data, key)
		data = data.evolves_to
	return total


## Tlačítka pod jednotkou; po ťuknutí se vpravo ukáže, co vylepšení udělá.
func _upgrade_buttons(words: VBoxContainer, data: UnitData, key: String) -> void:
	(words.get_child(1) as Label).custom_minimum_size = Vector2(520, 0)
	var row := words.get_parent() as HBoxContainer
	var side := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.04)
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	side.add_theme_stylebox_override("panel", style)
	side.custom_minimum_size = Vector2(440, 0)
	side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.visible = false
	row.add_child(side)
	var flow := HFlowContainer.new()
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 8)
	words.add_child(flow)
	var size := data.max_level
	# [nápis, z jaké jednotky a stupně, na jakou a na jaký, cena]
	var steps: Array = []
	if size > 1:
		var names := ["Šipky", "Hvězda", "Stříbrné šipky", "2. hvězda"]
		var marks := [0, size - 1, size, 2 * size - 1, 2 * size]
		for i in 4:
			var price := 0
			for n in range(marks[i], marks[i + 1]):
				price += UnitScript.price_of(data, n)
			steps.append([names[i], data, marks[i], data, marks[i + 1], price])
	var next := data.evolves_to as UnitData
	if next != null and "u:" + next.resource_path.get_file().get_basename() in Settings.known:
		steps.append(["Vývoj: " + next.display_name, data, size - 1, next, 0, data.evolve_cost])
	for step: Array in steps:
		var button := _button(flow, step[0])
		button.custom_minimum_size = Vector2(150, 56)
		button.add_theme_font_size_override("font_size", 21)
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		_paint_more.call(button, false)
		button.pressed.connect(func() -> void: _compare(side, button, key + ":" + str(step[0]), step))


func _compare(side: PanelContainer, button: Button, key: String, step: Array) -> void:
	if _dragged:
		return
	var same := _info_key == key and _info == side
	if is_instance_valid(_info):
		_info.visible = false
		for other in _info.get_meta("buttons", []):
			if is_instance_valid(other):
				_paint_more.call(other, false)
	_info = null
	_info_key = ""
	if same:
		return
	_info = side
	_info_key = key
	side.set_meta("buttons", [button])
	_paint_more.call(button, true)
	for child in side.get_children():
		side.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	side.add_child(box)
	_line_label(box, step[0], 26, GOLD)
	_line_label(box, "%d jídla" % step[5], 20, CREAM)
	var from := _numbers(step[1], step[2])
	var to := _numbers(step[3], step[4])
	var names := ["Zranění", "Útoky/s", "Dosah"]
	for i in 3:
		var shown: Array = [from[i], to[i]].map(func(v: float) -> String:
			return str(roundi(v)) if i == 0 else ("%.2f" % v).trim_suffix("0").replace(".", ","))
		_line_label(box, "%s   %s → %s" % [names[i], shown[0], shown[1]], 21, CREAM)
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(400, 14)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var full: float = maxf(from[i], to[i]) / 0.85
		var old: float = from[i] / full
		var new: float = to[i] / full
		bar.draw.connect(func() -> void:
			var w := bar.size.x
			bar.draw_rect(Rect2(0, 0, w, 12), Color(1, 1, 1, 0.12))
			bar.draw_rect(Rect2(0, 0, w * maxf(old, new), 12), Color(0.47, 0.75, 0.35) if new >= old else Color(0.8, 0.35, 0.28))
			bar.draw_rect(Rect2(0, 0, w * minf(old, new), 12), GOLD))
		box.add_child(bar)
	side.visible = true


func _line_label(box: VBoxContainer, text: String, font: int, tint: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font)
	label.add_theme_color_override("font_color", tint)
	box.add_child(label)


## [zranění, útoky za sekundu, dosah] po daném počtu vylepšení.
func _numbers(data: UnitData, count: int) -> Array:
	var level: int = count % data.max_level + 1
	var stars: int = count / data.max_level
	return [data.damage * UnitScript.power_of(data, count), UnitScript.haste_of(data, level, stars) / data.cooldown, UnitScript.reach_of(data, level, stars)]


## Jednotky, pasti a nepřátelé z datových souborů. Vrací, kolik jich je celkem.
func _data_rows(folder: String, known: Array) -> int:
	var files: Array = []
	for file: String in ResourceLoader.list_directory(folder):
		if file.ends_with(".tres"):
			files.append(file)
	var items: Array = []
	for file: String in files:
		var key := _tab + ":" + file.get_basename()
		# Kdo už nikde nechodí (home "-"), se neukazuje.
		if key in known and not (_tab == "e" and load(folder + file).home == "-"):
			items.append([file.get_basename(), load(folder + file)])
	if _tab == "t":
		items.sort_custom(func(a: Array, b: Array) -> bool: return TRAP_ORDER.find(a[0]) < TRAP_ORDER.find(b[0]))
	else:
		items.sort_custom(func(a: Array, b: Array) -> bool: return _order(a[1]) < _order(b[1]))
	for item: Array in items:
		var data: Resource = item[1]
		if item[0] == "stakes" and not _stakes_open and "t:stake" in Settings.known:
			continue
		if data is UnitData:
			_entry(item[0], data.display_name, _unit_text(data))
		elif data is TrapData:
			var text := "Cena %d. " % data.cost
			if not data.share.is_empty():
				text += "Ubere %d až %d %% života při vstupu. " % [roundi(data.share.front() * 100), roundi(data.share.back() * 100)]
			if data.slow > 0:
				text += "Zpomalí o %d až %d %%, dokud je zvíře v bahně. " % [roundi(data.slows.front() * 100), roundi(data.slows.back() * 100)]
			var words := _entry(item[0], data.display_name, text + TRAP_INFO.get(item[0], ""))
			if item[0] == "stake" and "t:stakes" in Settings.known:
				var more := _button(words, "Kůly  ▲" if _stakes_open else "Vývoj: Kůly  ▼")
				more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				more.custom_minimum_size = Vector2(260, 56)
				more.mouse_filter = Control.MOUSE_FILTER_PASS
				_paint_more.call(more, false)
				more.pressed.connect(func() -> void:
					_stakes_open = not _stakes_open
					_show.call_deferred("t", _paint_more))
		elif data is EnemyData:
			var when := "Od %d. vlny." % data.first_wave
			if data.home != "":
				when = "Mapa: %s." % data.home
			for key: String in ENEMY_INFO:
				if item[0].begins_with(key):
					when += " " + ENEMY_INFO[key]
			if item[0] == "vrana_prokleta":
				when = "Finální boss Údolí. Přivolává malé vrány a řevem ohluší jednotky. Když doletí ke stanu, je konec."
			elif item[0] == "vranka":
				when = "Přivolává ji Prokletá vrána."
			if data.flying:
				when += " Letí: dosáhnou na něj jen střelci, pasti ho nezastaví."
			_entry(item[0] + "_0", data.display_name, "Životy %d, rychlost %.1f, poškodí základnu o %d, odměna %d jídla. %s" % [data.max_hp, data.speed, data.base_damage, data.reward, when])
	if _tab != "e":
		return files.size()
	return files.filter(func(file: String) -> bool: return load(folder + file).home != "-").size()


func _order(data: Resource) -> float:
	return data.first_wave if data is EnemyData else data.cost + (data.evolve_cost if data is UnitData else 0)


func _unit_text(data: UnitData) -> String:
	var stats: Array = ["Zranění %d" % data.damage, "Dosah %s" % ("%.1f" % data.attack_range).trim_suffix(".0").replace(".", ","),
		"Útok %s/s" % ("%.1f" % (1.0 / data.cooldown)).trim_suffix(".0").replace(".", ",")]
	if data.cost > 0:
		stats.push_front("Cena %d" % data.cost)
	var text := "  ·  ".join(stats)
	if data.splash > 0:
		text += "\nZraní i zvířata okolo."
	if data.pierce > 0:
		text += "\nStřela proletí víc zvířat."
	if data.volley_min > 1 or not data.volley_chances.is_empty():
		text += "\nStřílí víc střel najednou."
	if data.skill != "":
		text += "\n" + Schopnost.short(data)
	if data.special_chance > 0:
		text += "\n%s (%d %%): %d %% útoku%s." % [data.special_name.trim_suffix("!"), roundi(data.special_chance * 100), roundi(data.special_damage * 100),
			", zpomalí" if data.special_slow > 0 else ""]
	var next := _next(data.evolves_to, "u", data).strip_edges()
	return text if next == "" else text + "\n" + next


func _next(next: Resource, tab: String, from: UnitData = null) -> String:
	if next == null:
		return ""
	var name_: String = next.display_name if tab + ":" + next.resource_path.get_file().get_basename() in Settings.known else "???"
	if from != null:
		return " Vývoj: %s (od %d. vlny, %d jídla)." % [name_, from.evolve_wave, from.evolve_cost]
	return " Vývoj: %s." % name_


func _entry(art: String, title: String, text: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.05)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var picture := TextureRect.new()
	picture.texture = Art.named(art)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(110, 110)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 28)
	head.add_theme_color_override("font_color", GOLD)
	words.add_child(head)
	var body := Label.new()
	body.text = text
	body.add_theme_font_size_override("font_size", 21)
	body.add_theme_color_override("font_color", CREAM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(1000, 0)
	words.add_child(body)
	return words
