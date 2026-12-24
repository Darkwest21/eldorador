extends SceneTree
## Průchod celou hrou skutečným ťukáním na displej: menu, nastavení, obrana, osada, uložení, pauza, konec hry.
## godot --path . --fixed-fps 30 -s test/pruchod.gd [-- složka na obrázky]

var main: Node
var fails := 0
var count := 0
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else ""
	for file in ["hra.json", "nastaveni.cfg"]:
		DirAccess.remove_absolute("user://" + file)
	await process_frame
	change_scene_to_file("res://scenes/main.tscn")
	await frames(5)
	main = current_scene
	await menu_and_settings()
	await defence()
	await village()
	await app_life()
	await test_mode()
	await game_over()
	print("\n%d kontrol, chyb: %d" % [count, fails])
	quit(1 if fails > 0 else 0)


# --- pomocníci ---

func check(name: String, ok: bool, detail: Variant = "") -> void:
	count += 1
	if not ok:
		fails += 1
		print("CHYBA  %s   %s" % [name, detail])


func frames(n: int) -> void:
	for i in n:
		await process_frame


func seconds(time: float) -> void:
	await frames(int(time * 30.0))


## Bod v rozhraní (1280×720) -> bod v okně, jako by na něj ťukl prst.
func to_window(at: Vector2) -> Vector2:
	return root.get_final_transform() * at


func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = to_window(at)
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame


func tap(at: Vector2) -> void:
	await touch(at, true)
	await touch(at, false)
	await process_frame


func swipe(from: Vector2, to: Vector2) -> void:
	await touch(from, true)
	var last := from
	for i in range(1, 9):
		var now := from.lerp(to, i / 8.0)
		var event := InputEventScreenDrag.new()
		event.index = 0
		event.position = to_window(now)
		event.relative = to_window(now) - to_window(last)
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		last = now
		await process_frame
	await touch(to, false)
	await process_frame


## Dva prsty kolem místa: roztáhnout z jedné vzdálenosti na druhou.
func pinch(at: Vector2, from: float, to: float) -> void:
	var points := func(span: float) -> Array: return [at - Vector2(span / 2.0, 0), at + Vector2(span / 2.0, 0)]
	for i in 2:
		var down := InputEventScreenTouch.new()
		down.index = i
		down.position = to_window(points.call(from)[i])
		down.pressed = true
		Input.parse_input_event(down)
		Input.flush_buffered_events()
		await process_frame
	var last: Array = points.call(from)
	for step in range(1, 9):
		var now: Array = points.call(lerpf(from, to, step / 8.0))
		for i in 2:
			var event := InputEventScreenDrag.new()
			event.index = i
			event.position = to_window(now[i])
			event.relative = to_window(now[i]) - to_window(last[i])
			Input.parse_input_event(event)
			Input.flush_buffered_events()
		last = now
		await process_frame
	for i in 2:
		var up := InputEventScreenTouch.new()
		up.index = i
		up.position = to_window(last[i])
		up.pressed = false
		Input.parse_input_event(up)
		Input.flush_buffered_events()
		await process_frame


func tap_on(control: Control) -> void:
	check("tlačítko %s je vidět" % control.name, control.is_visible_in_tree())
	await tap(control.get_global_rect().get_center())


func button(text: String) -> Button:
	for node in main.find_children("*", "Button", true, false):
		if node.text.begins_with(text) and node.is_visible_in_tree():
			return node
	check("tlačítko „%s“ existuje" % text, false)
	return null


func press(text: String) -> void:
	var node := button(text)
	if node != null:
		await tap(node.get_global_rect().get_center())


func back_key() -> void:
	# Dvě stisknutí hned po sobě hra bere jako jedno (hlídá to skutečný čas, ne snímky).
	OS.delay_msec(420)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(2)


func tile(x: int, y: int) -> Vector2:
	return main.map.global_position + Vector2(x * 64 + 32, y * 64 + 32)


func shot(name: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])


## Všechno, na co jde ťuknout, musí být na obrazovce a nesmí se překrývat.
func layout(name: String) -> void:
	await frames(2)
	var shown: Array[Control] = []
	for node in main.find_children("*", "BaseButton", true, false):
		if node.is_visible_in_tree() and _reachable(node):
			shown.append(node)
	for i in shown.size():
		var rect := shown[i].get_global_rect()
		check("%s: tlačítko je celé na obrazovce" % name, Rect2(0, 0, 1280, 720).grow(0.5).encloses(rect), "%s %s" % [_title(shown[i]), rect])
		for j in range(i + 1, shown.size()):
			check("%s: tlačítka se nepřekrývají" % name, not rect.grow(-1).intersects(shown[j].get_global_rect()), "%s × %s" % [_title(shown[i]), _title(shown[j])])
	for node in main.find_children("*", "Label", true, false):
		if node.is_visible_in_tree() and node.text != "" and _reachable(node):
			var rect: Rect2 = node.get_global_rect()
			check("%s: text je celý na obrazovce" % name, rect.position.x >= -1 and rect.end.x <= 1281 and rect.end.y <= 722, "„%s“ %s" % [node.text, rect])


func _title(node: Control) -> String:
	return node.text if "text" in node and node.text != "" else str(node.get_path()).right(40)


## Není nad ním jiná obrazovka (menu, nastavení, pauza)?
func _reachable(node: Control) -> bool:
	var top: Node = null
	for screen in [main.hud._info, main.hud._over, main.hud._menu, main.hud._pause, main.hud._panel]:
		if screen.visible:
			top = screen
	return top == null or top.is_ancestor_of(node)


## Na pořadí řádků nezáleží.
func sorted(value: Variant) -> String:
	if not value is Array:
		return JSON.stringify(value)
	var rows: Array = value.map(func(row: Variant) -> String: return JSON.stringify(row))
	rows.sort()
	return "\n".join(rows)


# --- kapitoly ---

func menu_and_settings() -> void:
	check("hra začíná v menu a stojí", main.hud.menu_open() and paused)
	check("bez rozehrané hry není Nová hra", not main.hud._new_game.visible)
	await layout("menu")
	await shot("01_menu")
	await press("Nastavení")
	check("nastavení je otevřené", main.hud._panel.visible)
	check("v menu nastavení nenabízí věci ze hry", not main.hud._panel._game_row.visible)
	await layout("nastavení z menu")
	await shot("02_nastaveni")
	var lowest := 0.0
	for node in main.hud._panel.find_children("*", "Control", true, false):
		if node.is_visible_in_tree() and (node is Button or node is Label) and node.get_parent() != main.hud._panel._check_button.get_parent():
			lowest = maxf(lowest, node.get_global_rect().position.y)
	check("aktualizace jsou úplně dole", main.hud._panel._check_button.get_global_rect().position.y >= lowest - 2.0, "%s < %s" % [main.hud._panel._check_button.get_global_rect(), lowest])
	check("je vidět jedno celé číslo verze", main.hud._panel.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Verze %d" % Version.BUILD), Version.NAME)
	await press("3×")
	await press("Zpět")
	check("po nastavení zůstane menu a hra stojí", main.hud.menu_open() and paused)
	check("rychlost 3× platí", Engine.time_scale == 3.0)
	await press("Nastavení")
	await press("1×")
	await back_key()
	check("Zpět v telefonu zavře nastavení", not main.hud._panel.visible and main.hud.menu_open())


func defence() -> void:
	await press("Obrana")
	check("Obrana spustí boj", not main.hud.menu_open() and not paused and main.map.visible and not main.eko.visible)
	await layout("obrana")
	var food: int = main.economy.food
	# Přiblížení dvěma prsty: nic se přitom nepostaví ani nevybere.
	await tap_on(main.hud._build_buttons[1])
	await pinch(Vector2(500, 360), 120.0, 360.0)
	check("bojiště jde přiblížit", main.map.scale.x > 1.5 and main.map.scale.x <= 2.0, main.map.scale.x)
	check("přibližování nic nepostaví", main.units.is_empty() and main.preview.data == null)
	var before: Vector2 = main.map.position
	await swipe(Vector2(700, 360), Vector2(500, 300))
	check("přiblížené bojiště jde posunout", main.map.position != before and main.units.is_empty(), main.map.position)
	await swipe(Vector2(100, 360), Vector2(1200, 700))
	check("za okraj bojiště vidět není", main.map.position.x <= 0.0 and main.map.position.y <= 0.0 and main.map.position.x >= 1280.0 * (1.0 - main.map.scale.x) - 0.5)
	await pinch(Vector2(640, 360), 500.0, 60.0)
	check("oddálí se zpátky na celé bojiště", is_equal_approx(main.map.scale.x, 1.0) and main.map.position == Vector2.ZERO, [main.map.scale.x, main.map.position])
	check("výběr jednotky", main.selected != null and main.selected.display_name == "Kámen")
	await tap(tile(7, 4))
	check("první ťuknutí jen ukáže dosah", main.units.is_empty() and main.preview.data != null)
	await shot("03_dosah")
	await tap(tile(7, 4))
	check("druhé ťuknutí postaví a zaplatí", main.units.size() == 1 and food - main.economy.food in range(58, 61), food - main.economy.food)
	await tap(tile(3, 3))
	await tap(tile(3, 3))
	check("do údolí jednotka nejde", main.units.size() == 1)
	main.economy.add(3000)
	await tap_on(main.hud._build_buttons[1])
	await tap(tile(7, 4))
	check("ťuknutí na jednotku nabídne jen vylepšení", main.hud._upgrade.visible and main.hud._build_buttons.all(func(b: Button) -> bool: return not b.visible))
	await layout("vybraná jednotka")
	await press("Vylepšit")
	check("vylepšení zvýší úroveň", main.units.values()[0].level == 2)
	await press("Vylepšit")
	check("nejvyšší úroveň je 3", main.units.values()[0].level == 3 and main.hud._upgrade.disabled)
	await shot("04_vylepseni")
	await tap(tile(12, 8))
	check("ťuknutí vedle vrátí stavění", not main.hud._upgrade.visible and main.hud._build_buttons.all(func(b: Button) -> bool: return b.visible))
	var bolt: Button = main.hud._build_buttons[3]
	check("samostříl je do 8. vlny zamčený", bolt.disabled and main.hud._price_label(bolt).text == "vlna 8")
	await shot("04b_zamceny")
	var data: UnitData = main.hud._locked[bolt]
	data.unlock_wave = 0
	await seconds(0.3)
	check("po odemčení má cenu", not bolt.disabled and main.hud._price_label(bolt).text == str(data.cost))
	for i in 4:
		await tap_on(main.hud._build_buttons[i])
		await tap(tile([4, 8, 9, 6][i], [5, 4, 3, 8][i]))
		await tap(tile([4, 8, 9, 6][i], [5, 4, 3, 8][i]))
	check("postavené jsou všechny čtyři druhy", main.units.size() == 5, main.units.size())
	for i in [4, 5]:
		await tap_on(main.hud._build_buttons[i])
		await tap(tile(4, 2 + i - 4))
	check("pasti stojí v údolí", main.traps.size() == 2, main.traps.size())
	await tap(tile(4, 2))
	check("past jde vybrat a vyvinout", main.hud._evolve.visible)
	await tap(tile(12, 8))
	# Vlna: jídlo za přeskočené čekání.
	food = main.economy.food
	var wait: float = main.waves.countdown
	await tap_on(main.hud._next)
	var bonus: int = int(wait * main.CONFIG.food_per_second)
	check("za přeskočené čekání je jídlo", main.economy.food - food >= bonus and main.economy.food - food <= bonus + 3, "%s za %s s" % [main.economy.food - food, wait])
	check("vlna začala", main.waves.wave == 1 and main.waves.is_spawning())
	await seconds(3)
	check("zvířata chodí", main.waves.wave == 1 and Enemy.all.size() > 0)
	await seconds(4)
	await shot("05_boj")
	food = main.economy.food
	await seconds(30)
	check("za zvířata je jídlo", main.economy.food > food)
	# Zpět v telefonu a návrat.
	await back_key()
	check("Zpět v telefonu ze hry otevře menu", main.hud.menu_open() and paused)
	check("s rozehranou hrou je i Nová hra", main.hud._new_game.visible)
	await layout("menu s rozehranou hrou")


func village() -> void:
	var eko: Node = main.eko
	var where: Array = Enemy.all.map(func(e: Enemy) -> Vector2: return e.position)
	await press("Osada")
	check("Osada se otevře", eko.visible and not main.map.visible and not paused)
	await layout("osada")
	await shot("06_osada")
	await seconds(1)
	check("bojiště mezitím stojí", where == Enemy.all.map(func(e: Enemy) -> Vector2: return e.position))
	check("začíná se jedním mužem a 2 dřevy", eko.people.size() == 1 and eko.wood == 2)
	# Informace.
	await press("i")
	check("i otevře popis staveb", main.hud._info.visible)
	await layout("popis staveb")
	await shot("07_popis")
	await press("Zavřít")
	check("popis jde zavřít", not main.hud._info.visible)
	# Drahá stavba.
	await tap_on(main.hud._eko_buttons["house"])
	check("bez dřeva domeček nejde", eko.placing == "")
	# Pila: náhled, posunutí prstem, potvrzení.
	await tap_on(main.hud._eko_buttons["sawmill"])
	check("náhled pily se ukáže", eko.placing == "sawmill" and eko.ghost.x >= 0)
	await layout("umísťování")
	await shot("08_nahled")
	var ghost: Vector2i = eko.ghost
	var from: Vector2 = eko.position + eko.center(ghost) + Vector2(0, -30)
	await swipe(from, from + Vector2(-192, 64))
	check("náhled jde posunout prstem", eko.ghost == ghost + Vector2i(-3, 1), "%s -> %s" % [ghost, eko.ghost])
	await tap(eko.position + eko.center(ghost))
	check("ťuknutím náhled skočí jinam", eko.ghost == ghost, eko.ghost)
	var place: Vector2i = eko.ghost
	await tap_on(main.hud._place_ok)
	check("fajfka položí základy přesně tam a zaplatí", eko.sites.has(place) and eko.wood == 0)
	await seconds(3)
	check("nikdo nejde stavět sám od sebe", eko.sites[place]["progress"] == 0.0 and eko.people[0].state == "idle")
	# Muž a kladivo.
	await tap(eko.position + eko.people[0].pos + Vector2(0, -30))
	check("muž jde označit", eko.selected == eko.people[0] and main.hud._person_row.visible)
	check("muž nemá sbírání, má kácení", not main.hud._person_buttons["farm"].visible and main.hud._person_buttons["chop"].visible)
	await layout("rozkazy")
	await shot("09_rozkazy")
	await tap_on(main.hud._person_buttons["build"])
	check("s kladivem jde stavět", eko.people[0].state == "to_site")
	await seconds(2)
	await shot("10_prevlekani")
	await seconds(16)
	await shot("11_stavba")
	check("stavba roste pomalu", eko.sites.has(place) and eko.sites[place]["progress"] > 0.2 and eko.sites[place]["progress"] < 0.8, eko.sites.get(place))
	await seconds(22)
	check("pila stojí", eko.buildings.get(place, "") == "sawmill")
	# Kácení. Po zadaném úkolu se muž odznačil, musí se vybrat znovu.
	check("po zadání úkolu se výběr zruší sám", eko.selected == null and not main.hud._person_row.visible)
	eko._scroll_to(eko.VIEW / 2.0 - eko.people[0].pos)
	await frames(2)
	await tap(eko.position + eko.people[0].pos + Vector2(0, -30))
	await tap(eko.position + eko.people[0].pos + Vector2(0, -30))
	check("druhé ťuknutí na člověka výběr zruší", eko.selected == null)
	await tap(eko.position + eko.people[0].pos + Vector2(0, -30))
	await tap_on(main.hud._person_buttons["chop"])
	var seen: Dictionary = {}
	for i in 60 * 30:
		seen[eko.people[0].state] = true
		await process_frame
		if eko.people[0].state in ["sawing", "carry", "unload"] and not seen.has("shot_" + eko.people[0].state):
			seen["shot_" + eko.people[0].state] = true
			await frames(25)
			await shot("12_" + eko.people[0].state)
		if eko.wood >= 10:
			break
	check("pokácel, rozřezal, nosil a složil", seen.has_all(["to_tree", "chop", "to_saw", "sawing", "lift", "carry", "unload"]), seen.keys())
	for i in 30 * 60:
		await process_frame
		if eko.wood >= 10:
			break
	check("dřevo přibývá po dvou", eko.wood >= 10 and eko.wood % 2 == 0, eko.wood)
	eko.selected = eko.people[0]
	await frames(3)
	await tap_on(main.hud._person_buttons["back"])
	check("křížek zruší výběr a vrátí stavby", eko.selected == null and main.hud._eko_row.visible)
	# Domeček -> žena.
	await build(eko, "house")
	check("z prvního domečku přijde žena", eko.people.filter(func(p: Variant) -> bool: return eko._is_woman(p)).size() == 1)
	eko.wood += 60
	await build(eko, "farm")
	check("žena jde na pole sama", eko.people.any(func(p: Variant) -> bool: return eko._is_woman(p) and p.farm.x >= 0))
	# Osada jde oddálit a přiblížit.
	var looked: Vector2 = eko.position
	await pinch(Vector2(640, 360), 500.0, 100.0)
	check("osada jde oddálit", is_equal_approx(eko.scale.x, 0.5), eko.scale.x)
	check("oddálená osada kryje celou obrazovku", eko.position.x <= 0.0 and eko.position.x + eko.SIZE.x * 64 * eko.scale.x >= 1279.5, eko.position)
	await frames(3)
	await shot("13a_oddaleno")
	await pinch(Vector2(640, 360), 100.0, 700.0)
	check("osada jde přiblížit", eko.scale.x > 1.6 and eko.scale.x <= 1.8, eko.scale.x)
	check("přibližování nic neoznačí ani nepostaví", eko.selected == null and eko.placing == "")
	await frames(3)
	await shot("13b_priblizeno")
	var man: Variant = eko.people.filter(func(p: Variant) -> bool: return p.art == "worker")[0]
	eko._scroll_to(eko.VIEW / 2.0 - man.pos * eko.scale.x)
	await frames(2)
	await tap(eko.position + (man.pos + Vector2(0, -30)) * eko.scale.x)
	check("i přiblížený člověk jde označit", eko.selected != null)
	eko.selected = null
	await pinch(Vector2(640, 360), 700.0, 700.0 / eko.scale.x)
	check("zpátky na běžné přiblížení", absf(eko.scale.x - 1.0) < 0.05, eko.scale.x)
	eko.scale = Vector2.ONE
	eko._scroll_to(looked)
	var food: int = eko.larder
	var battle: int = main.economy.food
	var crop: String = eko.fields.values()[0]["crop"]
	var changed := false
	for i in 30 * 50:
		await process_frame
		if eko.fields.values()[0]["crop"] != crop:
			changed = true
			break
	check("po čtyřech sklizních roste něco jiného", changed)
	check("pole dává jídlo osadě", eko.larder >= food + 12, eko.larder - food)
	check("osada nemění jídlo v boji", main.economy.food == battle, main.economy.food - battle)
	await shot("13_pole")
	await build(eko, "house")
	check("z druhého domečku už žena nepřijde", eko.people.filter(func(p: Variant) -> bool: return eko._is_woman(p)).size() == 1)
	# Verbování.
	var house: Vector2i = eko.buildings.find_key("house")
	eko._scroll_to(eko.VIEW / 2.0 - eko.center(house))
	await frames(2)
	await tap(eko.position + eko.center(house) + Vector2(0, -20))
	check("v domečku jde verbovat", main.hud._recruit_row.visible)
	await layout("verbování")
	await shot("14_verbovani")
	eko.larder = maxi(eko.larder, 20)
	food = eko.larder
	var crowd: int = eko.people.size()
	await tap_on(main.hud._recruit_buttons[0])
	check("muž z domečku stojí 10 jídla", food - eko.larder >= 7 and food - eko.larder <= 10, food - eko.larder)
	await seconds(43)
	check("nepřijde dřív než za 45 s", eko.people.size() == crowd)
	await seconds(4)
	check("za 45 s přijde muž", eko.people.size() == crowd + 1 and not eko._is_woman(eko.people[-1]))
	await tap_on(main.hud._recruit_buttons[0].get_parent().get_child(2))
	await build(eko, "townhall")
	var folk: int = eko.people.size()
	await build(eko, "lodge")
	check("hájovna sama nikoho nepřivede", eko.people.size() == folk and not eko.people.any(func(p: Variant) -> bool: return p.art == "forester"))
	var lodge: Vector2i = eko.buildings.find_key("lodge")
	var chosen: Variant = eko.people.filter(func(p: Variant) -> bool: return not eko._is_woman(p))[-1]
	eko.selected = chosen
	eko.tap_at(eko.center(lodge) + Vector2(0, -20))
	check("muž jde do hájovny", chosen.state == "to_lodge" and eko.selected == null, chosen.state)
	for i in 30:
		if chosen.art == "forester":
			break
		await seconds(1)
	check("z poslaného muže je lesník", chosen.art == "forester" and chosen.home == lodge)
	await seconds(40)
	check("lesník sází", eko._saplings.size() > 0)
	await shot("15_velka_osada")


## Postaví budovu přes tlačítka: umístit, označit muže, kladivo, počkat.
func build(eko: Node, kind: String) -> void:
	if eko.selected != null:
		await tap_on(main.hud._person_buttons["back"])
	await tap_on(main.hud._eko_buttons[kind])
	check("%s jde umístit" % kind, eko.placing == kind and eko._room_for(eko.ghost), "%s %s dřeva" % [eko.ghost, eko.wood])
	var at: Vector2i = eko.ghost
	var screen: Vector2 = eko.position + eko.center(at)
	check("%s: náhled je vidět na obrazovce" % kind, Rect2(60, 100, 1160, 500).has_point(screen), screen)
	await tap_on(main.hud._place_ok)
	var man: Variant = eko.people.filter(func(p: Variant) -> bool: return p.art == "worker")[0]
	eko._scroll_to(eko.VIEW / 2.0 - man.pos)
	await frames(2)
	# Pod prstem může stát někdo jiný, proto se postaví stranou.
	if eko.selected != man:
		eko.selected = man
	await frames(2)
	await tap_on(main.hud._person_buttons["build"])
	for i in 30 * 200:
		await process_frame
		if eko.buildings.has(at):
			break
	check("%s stojí" % kind, eko.buildings.get(at, "") == kind)
	eko.selected = null
	await frames(3)


func app_life() -> void:
	# Shození hry a návrat.
	main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(2)
	check("po shození hra stojí", paused and main.hud.pause_open())
	main.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await frames(5)
	check("po návratu čeká na Pokračovat", paused and main.hud.pause_open())
	await layout("pauza")
	await shot("16_pauza")
	await press("Pokračovat")
	check("Pokračovat hru pustí", not paused and not main.hud.pause_open())
	# Zavření a nové spuštění: všechno je zpátky.
	main._save()
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://hra.json"))
	paused = false
	reload_current_scene()
	await frames(6)
	main = current_scene
	check("po spuštění je menu", main.hud.menu_open() and paused)
	main._save()
	var after: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://hra.json"))
	for key in ["food", "lives", "placed", "waves"]:
		check("po spuštění sedí: " + key, JSON.stringify(before[key]) == JSON.stringify(after[key]), "%s\n   %s" % [JSON.stringify(before[key]), JSON.stringify(after[key])])
	check("po spuštění sedí počet zvířat", before["enemies"].size() == after["enemies"].size())
	for key in before["eko"]:
		check("po spuštění sedí osada: " + key, sorted(before["eko"][key]) == sorted(after["eko"][key]))


func test_mode() -> void:
	var saved := FileAccess.get_file_as_string("user://hra.json")
	await press("Osada")
	await tap_on(main.hud._gear)
	check("kolečko hru zastaví", paused and main.hud._panel.visible)
	await layout("nastavení ze hry")
	saved = FileAccess.get_file_as_string("user://hra.json")
	await press("Testovací režim")
	await press("Zpět do hry")
	await frames(6)
	main = current_scene
	check("testovací režim běží", main._testing and not paused and main.economy.food > 9000)
	check("testovací režim zůstane v osadě", main.eko.visible)
	main.economy.add(-500)
	main._save()
	check("testovací hra nepřepíše opravdovou", FileAccess.get_file_as_string("user://hra.json") == saved)
	await shot("17_test")
	await tap_on(main.hud._gear)
	await press("Testovací režim")
	await press("Zpět do hry")
	await frames(6)
	main = current_scene
	check("po vypnutí je zpátky opravdová hra", not main._testing and main.economy.food < 9000)


func game_over() -> void:
	if not main.hud.menu_open():
		await back_key()
	await press("Obrana")
	main.lives = 1
	main.units.values().map(func(u: Unit) -> void: u.process_mode = Node.PROCESS_MODE_DISABLED)
	Engine.time_scale = 3.0
	main.waves.start_next_wave()
	for i in 30 * 40:
		await process_frame
		if main.game_over:
			break
	check("bez obrany hra skončí", main.game_over and paused and main.hud._over.visible)
	check("po prohře se uložená hra smaže", not FileAccess.file_exists("user://hra.json"))
	await layout("konec hry")
	await shot("18_konec")
	await press("Hlavní menu")
	check("po prohře je v menu jen Nová hra", main.hud.menu_open() and main.hud._new_game.visible and not main.hud._defence.visible)
	await press("Nová hra")
	await frames(6)
	main = current_scene
	check("nová hra začne načisto", not paused and main.waves.wave == 0 and main.lives == 20 and main.units.is_empty() and main.eko.people.size() == 1)
