extends SceneTree
## Zkouška hry: stavění myší i prstem, dosah, nastavení, vlny, konec hry.

var main: Node
var frame := 0
var fails := 0
var done := false


func _initialize() -> void:
	DirAccess.remove_absolute("user://nastaveni.cfg")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main


func check(name: String, ok: bool) -> void:
	print(("OK    " if ok else "CHYBA ") + name)
	fails += 0 if ok else 1


func click(pos: Vector2, device: int = 0) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = pos
		event.global_position = pos
		event.device = device
		root.push_input(event, true)


func tile(x: int, y: int) -> Vector2:
	return Vector2(x * 64 + 32, 72 + y * 64 + 32)


func press(text: String) -> void:
	for node in main.find_children("*", "Button", true, false):
		if node.text.begins_with(text) and node.is_visible_in_tree():
			click(node.get_global_rect().get_center())
			return
	check("tlačítko " + text, false)


## Zvláštní útoky se zkouší se stoprocentní šancí na kopii dat.
func _special_checks() -> void:
	var wolf: EnemyData = load("res://data/enemies/wolf.tres")
	var path := PackedVector2Array([Vector2(300, 300), Vector2(900, 300)])
	var pair: Array = []
	for i in 2:
		var enemy: Enemy = load("res://scenes/enemy.tscn").instantiate()
		enemy.setup(wolf, path, 20.0)
		enemy.add_to_group("enemies")
		main.entities.add_child(enemy)
		pair.append(enemy)
	for file in ["club", "stone"]:
		var data: UnitData = load("res://data/units/%s.tres" % file).duplicate()
		data.special_chance = 1.0
		var unit: Unit = load("res://scenes/unit.tscn").instantiate()
		unit.setup(data)
		unit.position = Vector2(300, 260)
		main.entities.add_child(unit)
		unit._process(0.0)
		if file == "club":
			check("kyj: rána zasáhne oba dvojnásobnou silou",
				pair.all(func(e: Enemy) -> bool: return is_equal_approx(e.max_hp - e.hp, data.damage * 2.0)))
		else:
			for node in main.entities.get_children():
				if node is Projectile:
					node._process(10.0)
			check("kámen: hovno zpomalí cíl", pair.any(func(e: Enemy) -> bool: return e.is_slowed()))
		unit.queue_free()
	for enemy in pair:
		enemy.remove_from_group("enemies")
		enemy.queue_free()


## Když vlna začne sama po odpočtu, žádné jídlo navíc nepatří.
func _auto_wave_check() -> void:
	var waves: WaveManager = load("res://scripts/wave_manager.gd").new()
	main.add_child(waves)
	waves.setup(load("res://data/game.tres"))
	var bonus: Array[float] = []
	waves.skipped.connect(func(seconds: float) -> void: bonus.append(seconds))
	waves._process(100.0)
	check("samotný start vlny jídlo nepřidá", waves.wave == 1 and bonus.is_empty())
	waves.queue_free()


func shot(name: String) -> void:
	root.get_texture().get_image().save_png("/tmp/shot_%s.png" % name)


func _process(_delta: float) -> bool:
	frame += 1
	match frame:
		3:
			check("hra začíná v menu a stojí", main.hud.menu_open() and paused)
			shot("menu")
			press("Nastavení")
			check("nastavení z menu nemá věci ze hry",
				main.hud._panel.visible and not main.hud._panel._game_row.visible)
		4:
			press("Zpět")
			check("po zavření zůstane menu", main.hud.menu_open() and paused)
			press("Nová hra")
			check("nová hra spustí hraní", not main.hud.menu_open() and not paused)
		5:
			main.economy.add(500)
			press("Kámen")
			click(tile(7, 4), -1)
			check("první ťuknutí jen ukáže dosah",
				main.units.is_empty() and main.preview.data != null)
		8:
			shot("dosah")
			click(tile(7, 4), -1)
			check("druhé ťuknutí postaví", main.units.size() == 1 and main.preview.data == null)
			click(tile(3, 3), -1)
			click(tile(3, 3), -1)
			check("do údolí jednotka nejde", main.units.size() == 1 and not main.preview.valid)
			click(tile(7, 4), -1)
			check("ťuknutí na jednotku ukáže dosah", main.preview.inspected != null)
		10:
			check("u vybrané jednotky nejsou stavby",
				main.hud._upgrade.visible and main.hud._build_buttons.all(func(b: Button) -> bool: return not b.visible))
			shot("jen_vylepseni")
			click(tile(10, 0), -1)
			check("ťuknutí vedle vrátí stavby",
				not main.hud._upgrade.visible and main.hud._build_buttons.all(func(b: Button) -> bool: return b.visible))
		11:
			press("Kyj")
			click(tile(4, 4))
			check("myší se staví hned", main.units.size() == 2)
			press("Ostrý")
			click(tile(2, 2), -1)
			check("past jedním ťuknutím", main.traps.size() == 1)
		13:
			click(tile(7, 4), -1)
		15:
			var stone: Unit = main.picked
			check("ťuknutí na jednotku nabídne vylepšení", main.hud._upgrade.visible and stone.level == 1)
			main.set_meta("food", main.economy.food)
			press("Vylepšit")
		17:
			var stone: Unit = main.picked
			check("vylepšení zvýší sílu a dosah a stojí jídlo",
				stone.level == 2 and stone.damage() > stone.data.damage
				and stone.attack_range() > stone.data.attack_range
				and main.economy.food == int(main.get_meta("food")) - 50)
			shot("vylepseni")
			press("Vylepšit")
		19:
			var stone: Unit = main.picked
			check("nejvyšší úroveň už vylepšit nejde", stone.level == 3 and main.hud._upgrade.disabled)
			click(tile(10, 0), -1)
			check("ťuknutí jinam tlačítko schová", not main.hud._upgrade.visible)
		22:
			_special_checks()
			click(main.hud._gear.get_global_rect().get_center())
			check("kolečko otevře nastavení a zastaví hru", paused and main.hud._panel.visible)
		26:
			shot("nastaveni")
			press("3×")
			press("Zpět")
			check("rychlost 3× a hra běží", Engine.time_scale == 3.0 and not paused)
			var food: int = main.economy.food
			var saved: float = main.waves.countdown
			press("Další vlna")
			check("přeskočení čekání přidá jídlo",
				saved > 0.0 and main.economy.food - food == roundi(saved * 0.5))
		60:
			shot("hra")
			_auto_wave_check()
		70:
			main.hud.menu_pressed.emit()
			check("z rozehrané hry jde menu s Pokračovat", main.hud.menu_open() and paused and main.hud._continue.visible)
			shot("menu_pokracovat")
		72:
			press("Pokračovat")
			check("Pokračovat vrátí do hry", not main.hud.menu_open() and not paused)
	if not done and (main.game_over or frame > 6000):
		done = true
		check("konec hry, vlna %d" % main.waves.wave, main.game_over and paused)
		print("chyb: ", fails)
		quit(1 if fails else 0)
	return false
