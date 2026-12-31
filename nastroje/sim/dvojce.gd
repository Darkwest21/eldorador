extends SceneTree
## Přehraje ve skutečné hře bitvu ze simulátoru: stejná mapa, stejné tahy ve stejný snímek a stejná kostka.
## Vypíše stejný zápis jako "sim dvojce", takže jdou porovnat řádek po řádku.
## godot --headless --fixed-fps 20 --path KOPIE -s dvojce.gd -- tahy.txt vystup.txt [dalsi dvojice...]
const Settings := preload("res://scripts/settings.gd")
const Kostka := preload("res://kostka.gd")
var main: Node
var out: FileAccess
var frame := 0
var known := {}
var detail := OS.get_environment("DETAIL").split("-", false)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	await process_frame
	for i in range(0, args.size() - 1, 2):
		await play(args[i], args[i + 1])
	quit()


func play(from: String, to: String) -> void:
	var lines := FileAccess.get_file_as_string(from).split("\n", false)
	var head := lines[0].split("\t")
	var id := head[1]
	out = FileAccess.open(to, FileAccess.WRITE)
	paused = false
	for f in ["user://nastaveni.cfg", "user://hra.save", "user://hra.json"]:
		DirAccess.remove_absolute(f)
	Settings.skip_menu = true
	Settings.battle_map = id
	Settings.seen_star = true
	Settings.speed = 1
	Settings.volume_game = 0
	Settings.volume_music = 0
	change_scene_to_file("res://scenes/main.tscn")
	for i in 6:
		await process_frame
	main = current_scene
	main.map.load_map(id, int(head[2]))
	Kostka.number = int(head[3])
	Kostka.counts = {}
	main._use_map()
	# První snímky po načtení mají jinou délku.
	for i in 8:
		paused = false
		await process_frame
	paused = false
	main.map._geyser_in = main.map.GEYSER_EVERY
	frame = 0
	known = {}
	var at := 1
	var wave := 0
	var again := false
	# Kolikátou vlnou skončit, když se hraje i po dohrání mapy (0 = výhrou).
	var until := int(head[4])
	while not main.game_over and frame < 80000:
		while at < lines.size() and int(lines[at].get_slice("\t", 0)) <= frame:
			do(lines[at].split("\t"))
			at += 1
		if until == 0 and main._won:
			break
		if until > 0 and main.waves.wave >= until and Enemy.all.is_empty() and not main.waves.is_spawning():
			break
		if not again:
			note()
		if main.waves.wave != wave:
			wave = main.waves.wave
			out.store_line("W\t%d\t%d\t%d\t%d" % [frame, wave, main.economy.food, main.lives])
		await process_frame
		# Výherní okno hru na snímek zastaví: nic se v něm nepohne, takže se nepočítá.
		again = paused and until > 0 and not main.game_over and main.lives > 0
		paused = false
		if not again:
			frame += 1
	note()
	out.store_line("K\t%d\t%d\t%d\t%d" % [frame, main.waves.wave, main.lives, 1 if main._won else 0])
	out.close()
	print("DVOJCE ", from.get_file(), " vlna ", main.waves.wave, " zivoty ", main.lives, " vyhra ", main._won)


## Nová zvířata, a každých 20 snímků součet životů a ušlé cesty.
func note() -> void:
	for enemy: Enemy in Enemy.all:
		if not known.has(enemy.get_instance_id()):
			known[enemy.get_instance_id()] = known.size() + 1
			var kind := enemy.data.resource_path.get_file().get_basename()
			out.store_line("S\t%d\t%s\t%.2f\t%.1f" % [frame, kind, enemy.max_hp, enemy.position.y])
			enemy.died.connect(func(e: Enemy) -> void: out.store_line("D\t%d\t%s\t%.0f" % [frame, e.data.resource_path.get_file().get_basename(), e.travelled]))
			enemy.reached_base.connect(func(e: Enemy) -> void: out.store_line("R\t%d\t%s\t%.0f" % [frame, kind, e.travelled]))
	if detail.size() == 2 and frame >= int(detail[0]) and frame <= int(detail[1]):
		for enemy: Enemy in Enemy.all:
			out.store_line("E\t%d\t%d\t%s\t%.3f\t%.3f\t%.3f\t%.4f\t%.3f\t%.4f\t%.4f\t%.4f" % [frame, known[enemy.get_instance_id()], enemy.data.resource_path.get_file().get_basename(), enemy.position.x, enemy.position.y, enemy.travelled, enemy.hp, enemy._angle, maxf(enemy._poison.x, 0.0), maxf(enemy._burn.x, 0.0), maxf(enemy._slow_left, 0.0)])
		for cell: Vector2i in main.units:
			var unit: Unit = main.units[cell]
			out.store_line("U\t%d\t%d\t%s\t%.4f\t%.3f\t%.4f\t%d" % [frame, cell.y * 20 + cell.x, unit.data.resource_path.get_file().get_basename(), unit._cooldown, unit._angle, unit._look_in,
				known.get(unit._seen.get_instance_id(), 0) if is_instance_valid(unit._seen) and unit._seen.alive else 0])
	if frame % 20 == 0:
		var hp := 0.0
		var gone := 0.0
		for enemy: Enemy in Enemy.all:
			hp += enemy.hp
			gone += enemy.travelled
		out.store_line("H\t%d\t%d\t%.1f\t%.1f\t%d" % [frame, Enemy.all.size(), hp, gone, main.economy.food])


func do(act: PackedStringArray) -> void:
	var cell := Vector2i(int(act[3]), int(act[4]))
	match act[1]:
		"unit", "trap":
			main.selected = load("res://data/%ss/%s.tres" % [act[1], act[2]])
			main._try_build(cell)
			main.selected = null
			var made: Node = main.units.get(cell, main.traps.get(cell))
			if made == null:
				out.store_line("X\t%d\tnejde postavit %s %s maso %d" % [frame, act[2], cell, main.economy.food])
			elif made is Unit:
				made._look_in = Kostka.f(1, cell.y * 20 + cell.x) * Unit.LOOK_EVERY
		"up":
			var unit: Node = main.units.get(cell, main.traps.get(cell))
			if not main.economy.spend(unit.upgrade_price()):
				out.store_line("X\t%d\tnejde vylepsit %s maso %d" % [frame, cell, main.economy.food])
			unit.upgrade()
		"ev":
			var unit: Node = main.units.get(cell, main.traps.get(cell))
			if not main.economy.spend(unit.data.evolve_cost):
				out.store_line("X\t%d\tnejde vyvinout %s maso %d" % [frame, cell, main.economy.food])
			unit.evolve()
		"move":
			var from := Vector2i(int(act[2]) % 20, int(act[2]) / 20)
			main.picked = main.units[from]
			main._move_to(cell)
			main.picked = null
		"sell":
			main.selling = true
			main._sell_armed = main.units.get(cell, main.traps.get(cell))
			main._sell_armed_unit()
			main.selling = false
		"send":
			main.waves.start_next_wave()
