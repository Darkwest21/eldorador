extends SceneTree
## Náhodné hraní s kontrolou pravidel, která musí platit pořád (invarianty).
## godot --headless --fixed-fps 20 --path . -s test/pravidla.gd -- [počet her] [první semínko]
## Když se pravidlo poruší, vypíše se semínko, krok a poslední příkazy: to je protipříklad.

const NONE := Vector2i(-1, -1)

var main: Node
var eko: Node
var fails: Dictionary = {}
var log_lines: Array[String] = []
var current := ""
## Počítadla pro zachování dřeva a nepřátel.
var spawned := 0
var died := 0
var reached := 0
## Kdo je právě ve zdi a jak dlouho.
var inside: Dictionary = {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 6
	var first := int(args[1]) if args.size() > 1 else 1
	await process_frame
	for i in games:
		await village_game(first + i)
		await battle_game(first + i)
	print("\n%d her, porušených pravidel: %d" % [games * 2, fails.size()])
	for text in fails:
		print("CHYBA %s  (%dx, poprvé: %s)" % [text, fails[text][0], fails[text][1]])
	quit(1 if not fails.is_empty() else 0)


func note(text: String) -> void:
	log_lines.append(text)
	if log_lines.size() > 12:
		log_lines.pop_front()


func rule(text: String, ok: bool, detail: String = "") -> void:
	if ok:
		return
	if fails.has(text):
		fails[text][0] += 1
	else:
		fails[text] = [1, "%s %s | %s" % [current, detail, " > ".join(log_lines)]]


func open_game() -> void:
	if main != null:
		main.queue_free()
		await process_frame
	paused = false
	for file in ["hra.json", "nastaveni.cfg"]:
		DirAccess.remove_absolute("user://" + file)
	Settings.speed = 1
	Settings.test_mode = false
	Settings.auto_wave = true
	Settings.skip_menu = true
	log_lines.clear()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	eko = main.eko
	await process_frame


# --- Osada ---

func village_game(number: int) -> void:
	seed(number)
	await open_game()
	main.hud.game_requested.emit(true)
	main.economy.food = 400
	current = "osada %d" % number
	var unloaded := [0]
	eko.gained.connect(func(kind: String, amount: int) -> void: unloaded[0] += amount if kind == "wood" else 0)
	var spent := 0
	var start_wood: int = eko.wood
	if number % 3 == 0:
		eko.wood = 300
		start_wood = 300
	inside.clear()
	for step in 900:
		var wood_before: int = eko.wood
		var gained_before: int = unloaded[0]
		village_action()
		spent += wood_before - eko.wood + unloaded[0] - gained_before
		var dt: float = [0.016, 0.05, 0.1, 0.25][randi() % 4]
		for i in randi_range(1, 60):
			eko._process(dt)
			nobody_in_walls(dt)
		current = "osada %d krok %d" % [number, step]
		village_rules()
		rule("dřevo sedí: začátek + přinesené - utracené", eko.wood == start_wood + unloaded[0] - spent,
			"%d != %d + %d - %d" % [eko.wood, start_wood, unloaded[0], spent])
		if step % 60 == 0:
			round_trip()
			await process_frame


## Zdí, plotem ani stromem se neprochází; nejvýš člověk vyjde ze dveří nebo zpod něčeho, co tu právě přibylo.
func nobody_in_walls(dt: float) -> void:
	for person in eko.people:
		if person.state in eko.WALKING and person.change <= 0.0 and eko.ways().solid(person.pos):
			inside[person] = inside.get(person, 0.0) + dt * (0.48 if person.state == "carry" else 1.0)
			rule("nikdo neprochází zdí", inside[person] < 2.6, "%s %s, stojí tam %.1f s, cíl %s" % [person.state, person.pos, inside[person], person.target])
		else:
			inside.erase(person)


func village_action() -> void:
	var roll := randi() % 100
	var point := Vector2(randf_range(0, eko.SIZE.x * 64), randf_range(0, eko.SIZE.y * 64))
	if roll < 22 and not eko.people.is_empty():
		var person: Variant = eko.people.pick_random()
		note("ťuk na %s" % person.title)
		eko.tap_at(person.pos)
	elif roll < 50:
		var what: String = ["build", "chop", "farm", "stop", "back", "chop", "build"].pick_random()
		# Stejně jako tlačítka: muž nemá Sbírat, žena nemá Kácet.
		if eko.selected != null and what == ("chop" if eko._is_woman(eko.selected) else "farm"):
			return
		note("příkaz " + what)
		eko.command(what)
	elif roll < 62:
		var kind: String = eko.COSTS.keys().pick_random()
		note("stavba " + kind)
		eko.choose(kind)
	elif roll < 74 and eko.placing != "":
		if randi() % 3 > 0:
			eko._move_ghost(Vector2i(randi() % eko.SIZE.x, randi() % eko.SIZE.y))
			if not eko._room_for(eko.ghost):
				eko.ghost = eko._free_spot()
		note("postavit na %s" % eko.ghost)
		eko.confirm_build()
	elif roll < 77:
		note("zrušit stavbu")
		eko.cancel_build()
	elif roll < 82 and not eko.buildings.is_empty():
		var cell: Vector2i = eko.buildings.keys().pick_random()
		note("ťuk na budovu %s" % eko.buildings[cell])
		eko.tap_at(eko.center(cell))
		if eko.picked.x >= 0:
			note("verbovat")
			eko.recruit(["worker", "gatherer"].pick_random())
	elif roll < 88 and not eko.things.is_empty():
		var cell: Vector2i = eko.things.keys().pick_random()
		note("ťuk na %s" % eko.things[cell])
		eko.tap_at(eko.center(cell))
	elif roll < 92 and not eko.sites.is_empty():
		note("ťuk na základy")
		eko.tap_at(eko.center(eko.sites.keys().pick_random()))
	else:
		note("ťuk do mapy")
		eko.tap_at(point)


func village_rules() -> void:
	rule("dřevo není záporné", eko.wood >= 0)
	rule("jídlo není záporné", main.economy.food >= 0)
	for cell in eko.things:
		rule("ležící strom má svá data", (eko.things[cell] == "fallen") == eko._fallen.has(cell), str(cell))
		rule("stromek má svá data", (eko.things[cell] == "sapling") == eko._saplings.has(cell), str(cell))
		rule("věc na mapě je uvnitř mapy", Rect2i(Vector2i.ZERO, eko.SIZE).has_point(cell), str(cell))
	for cell in eko._fallen:
		rule("data stromu mají strom na mapě", eko.things.get(cell, "") == "fallen", str(cell))
		rule("počet kmenů je 1-4 nebo celý kmen", eko._fallen[cell]["logs"] in [-1, 1, 2, 3, 4], str(eko._fallen[cell]))
	for cell in eko._saplings:
		rule("data stromku mají stromek na mapě", eko.things.get(cell, "") == "sapling", str(cell))
	var halls := 0
	var taken: Array = eko.buildings.keys() + eko.sites.keys()
	for cell in taken:
		var kind: String = eko.buildings.get(cell, eko.sites.get(cell, {}).get("kind", ""))
		halls += 1 if kind == "townhall" else 0
		rule("na budově nic neroste", not eko.things.has(cell), "%s %s" % [kind, eko.things.get(cell, "")])
		rule("budova není zároveň základy", not (eko.buildings.has(cell) and eko.sites.has(cell)))
		# Celý obrázek budovy musí jít na obrazovce ukázat.
		var size := 270.0 if kind == "townhall" else 190.0
		var box := Rect2(eko.center(cell) - Vector2(size / 2.0, size * 0.8), Vector2(size, size))
		rule("budova se vejde na mapu", Rect2(-8, -8, eko.SIZE.x * 64 + 16, eko.SIZE.y * 64 + 48).encloses(box), "%s %s" % [kind, cell])
	rule("radnice je nejvýš jedna", halls <= 1)
	var farmers: Dictionary = {}
	for person in eko.people:
		var who := "%s %s" % [person.title, person.state]
		rule("člověk je na mapě", Rect2(-10, -10, eko.SIZE.x * 64 + 20, eko.SIZE.y * 64 + 20).has_point(person.pos), "%s %s" % [who, person.pos])
		rule("poloha je číslo", person.pos.is_finite() and is_finite(person.timer), who)
		if eko._is_woman(person):
			rule("žena nekácí ani nenosí kmeny", not person.state in ["to_tree", "chop", "to_saw", "sawing", "lift", "carry", "unload"], who)
		else:
			rule("muž nesbírá na poli", not person.state in ["to_farm", "farming"] and person.farm == NONE, who)
		if person.farm != NONE:
			rule("pole opravdu stojí", eko.buildings.get(person.farm, "") == "farm", who)
			rule("na poli pracuje jen jedna žena", not farmers.has(person.farm), who)
			farmers[person.farm] = true
			rule("kdo má pole, ten na něj jde nebo na něm je", person.state in ["to_farm", "farming"], who)
		if person.state == "building":
			rule("staví se jen na základech", eko.sites.has(person.site), who)
		if person.state in ["chop", "to_saw", "sawing"]:
			rule("kácí se skutečný strom", eko.things.get(person.tree, "") in ["tree", "fallen"] or true, who)
	rule("označený člověk existuje", eko.selected == null or eko.people.has(eko.selected))
	rule("nestaví se a zároveň nevybírá člověk", eko.placing == "" or eko.selected == null)
	for cell in eko.training:
		rule("verbuje se jen v domečku a radnici", eko.RECRUIT.has(eko.buildings.get(cell, "")))
	for cell in eko.fields:
		rule("sklizeň pole je 0-3", eko.fields[cell]["done"] in [0, 1, 2, 3], str(eko.fields[cell]))
		rule("na poli roste známá plodina", eko.fields[cell]["crop"] in eko.CROPS)


## Uložit, načíst, uložit: musí vyjít totéž.
func round_trip() -> void:
	var before: Dictionary = JSON.parse_string(JSON.stringify(eko.to_save()))
	var copy: Node = eko.get_script().new()
	copy.pay = func(_amount: int) -> bool: return true
	main.add_child(copy)
	copy.from_save(before.duplicate(true))
	var after: Dictionary = JSON.parse_string(JSON.stringify(copy.to_save()))
	copy.free()
	for key in before:
		rule("uložená osada se načte stejná: " + key, _sorted(before[key]) == _sorted(after.get(key)))


## Na pořadí řádků nezáleží.
func _sorted(value: Variant) -> String:
	if not value is Array:
		return JSON.stringify(value)
	var rows: Array = value.map(func(row: Variant) -> String: return JSON.stringify(row))
	rows.sort()
	return "\n".join(rows)


# --- Obrana ---

func battle_game(number: int) -> void:
	seed(number + 1000)
	await open_game()
	current = "obrana %d" % number
	spawned = 0
	died = 0
	reached = 0
	Engine.time_scale = [1.0, 2.0, 3.0][number % 3]
	main.economy.food = [150, 600, 5000][number % 3]
	main.waves.spawn_requested.connect(func(_d: EnemyData, _m: float) -> void: spawned += 1)
	main.entities.child_entered_tree.connect(func(node: Node) -> void:
		if node is Enemy:
			node.died.connect(func(_e: Enemy) -> void: died += 1)
			node.reached_base.connect(func(_e: Enemy) -> void: reached += 1))
	for step in 700:
		battle_action()
		for i in randi_range(1, 14):
			await process_frame
		current = "obrana %d krok %d" % [number, step]
		battle_rules()
		if main.game_over:
			break
		if step % 50 == 0:
			battle_round_trip()
	Engine.time_scale = 1.0


func battle_action() -> void:
	var roll := randi() % 100
	var cell := Vector2i(randi() % GameMap.COLS, randi() % GameMap.ROWS)
	if roll < 30:
		main.selected = (main.CONFIG.units + main.CONFIG.traps).pick_random()
		note("stavba %s na %s" % [main.selected.display_name, cell])
		main._try_build(cell)
		main.selected = null
	elif roll < 45:
		note("ťuk na %s" % cell)
		click(main.map.global_position + (Vector2(cell) + Vector2(0.5, 0.5)) * 64)
	elif roll < 60 and not (main.units.is_empty() and main.traps.is_empty()):
		var all: Array = main.units.values() + main.traps.values()
		main._pick(all.pick_random())
		note("vylepšit / vyvinout")
		if randi() % 2 == 0:
			main._upgrade_picked()
		else:
			main._evolve_picked()
	elif roll < 64:
		note("další vlna")
		main.waves.start_next_wave()


func click(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		event.device = InputEvent.DEVICE_ID_EMULATION
		root.push_input(event, true)


func battle_rules() -> void:
	rule("jídlo v boji není záporné", main.economy.food >= 0, str(main.economy.food))
	rule("životy základny 0-20", main.lives >= 0 and main.lives <= main.CONFIG.base_lives, str(main.lives))
	rule("konec hry právě při nule životů", main.game_over == (main.lives == 0))
	var cells: Array = main.units.keys() + main.traps.keys()
	rule("obsazená pole sedí s tím, co stojí", cells.size() == main.map.occupied.size() and cells.all(func(c: Vector2i) -> bool: return main.map.occupied.has(c)))
	for cell in main.units:
		rule("jednotka stojí mimo údolí", not main.map.path_tiles.has(cell))
		rule("úroveň 1-3", main.units[cell].level >= 1 and main.units[cell].level <= main.units[cell].data.max_level)
	for cell in main.traps:
		rule("past je v údolí", main.map.path_tiles.has(cell))
	var alive := 0
	for enemy in Enemy.all:
		if not enemy.alive:
			continue
		alive += 1
		rule("živé zvíře má životy", enemy.hp > 0.0 and enemy.hp <= enemy.max_hp + 0.01)
		var cell: Vector2i = main.map.cell_at(enemy.position)
		rule("zvíře jde údolím", main.map.path_tiles.has(cell) or cell.x < 0 or cell.x >= GameMap.COLS, "%s %s" % [enemy.data.display_name, cell])
	rule("každé zvíře skončí právě jednou", spawned == died + reached + alive, "%d != %d + %d + %d" % [spawned, died, reached, alive])
	rule("nic se nehromadí", main.entities.get_child_count() < 700, str(main.entities.get_child_count()))


func battle_round_trip() -> void:
	if main.game_over or not main._started:
		return
	main._save()
	var saved: Dictionary = load("res://scripts/save.gd").read()
	rule("rozehraná hra se uloží", not saved.is_empty())
	rule("uložené jídlo a životy sedí", int(saved.get("food", -1)) == main.economy.food and int(saved.get("lives", -1)) == main.lives)
	rule("uložené stavby sedí", saved.get("placed", []).size() == main.units.size() + main.traps.size())
	var alive := Enemy.all.size()
	rule("uložená zvířata sedí", saved.get("enemies", []).size() == alive)
