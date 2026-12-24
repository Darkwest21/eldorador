extends SceneTree
## Bot hraje obranu a ukáže, jak těžké jsou vlny. Vždy koupí to, co za jídlo přidá nejvíc síly.
## godot --headless --fixed-fps 20 --path . -s test/vyvazeni.gd -- [her] [jídlo navíc za sekundu] [vln] [jídlo na začátku]
##   [příjem za s] [růst životů] [pozdní růst]  (bez nich platí nastavení hry)

var main: Node
var _start: int


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 3
	var extra := float(args[1]) if args.size() > 1 else 0.0
	var waves := int(args[2]) if args.size() > 2 else 16
	var config: GameConfig = load("res://data/game.tres")
	if args.size() > 4:
		config.food_per_second = float(args[4])
	if args.size() > 5:
		config.hp_growth_per_wave = float(args[5])
	if args.size() > 6:
		config.hp_late_growth = float(args[6])
	_start = int(args[3]) if args.size() > 3 else config.start_food
	await process_frame
	for i in games:
		await play(i + 1, extra, waves)
	quit()


func play(number: int, extra: float, waves: int) -> void:
	seed(number)
	paused = false
	DirAccess.remove_absolute("user://hra.json")
	Settings.skip_menu = true
	Settings.auto_wave = true
	Settings.speed = 1
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	main = current_scene
	main.economy._per_second += extra
	main.economy.food = _start
	var lives: Array = []
	var wave := 0
	var frame := 0
	while not main.game_over and main.waves.wave <= waves:
		await process_frame
		frame += 1
		if frame % 10 == 0:
			buy()
		if main.waves.wave != wave:
			if wave > 0:
				lives.append(main.lives)
			wave = main.waves.wave
	print("hra %d, začátek %d jídla, navíc %.1f/s: vlna %d%s, životy po vlnách %s, jednotek %d" % [
		number, _start, extra, main.waves.wave, " PROHRA" if main.game_over else "", lives, main.units.size()])


## Síla za jídlo: zranění za sekundu krát kolik cesty jednotka pokryje.
func worth(data: UnitData, level: int, cell: Vector2i) -> float:
	var damage := data.damage * (1.0 + data.damage_per_level * (level - 1))
	var reach := data.attack_range + data.range_per_level * (level - 1)
	var covered := 0
	for tile in main.map.path_tiles:
		if Vector2(tile).distance_to(Vector2(cell)) <= reach:
			covered += 1
	var hits := 1.0 + minf(data.pierce * 0.4, 1.5) + data.splash * 1.2
	return damage / data.cooldown * hits * maxi(data.volley_min, 1) * minf(covered, 24.0)


func buy() -> void:
	# Na začátku nešetří na drahé věci, staví hned (jako člověk).
	var limit: int = main.economy.food if main.waves.wave < 5 else 99999
	var best := 0.0
	var action: Callable
	var price := 0
	for cell in main.units:
		var unit: Unit = main.units[cell]
		var now := worth(unit.data, unit.level, cell)
		if unit.can_upgrade():
			var gain := (worth(unit.data, unit.level + 1, cell) - now) / unit.upgrade_price()
			if gain > best and unit.upgrade_price() <= limit:
				best = gain
				price = unit.upgrade_price()
				action = func() -> void:
					main._pick(unit)
					main._upgrade_picked()
		if unit.can_evolve(main.waves.wave):
			var gain := (worth(unit.data.evolves_to, unit.level, cell) - now) / maxf(unit.data.evolve_cost, 1.0)
			if gain > best and unit.data.evolve_cost <= limit:
				best = gain
				price = unit.data.evolve_cost
				action = func() -> void:
					main._pick(unit)
					main._evolve_picked()
	for data: UnitData in main.CONFIG.units:
		for i in 12:
			var cell := Vector2i(randi() % GameMap.COLS, randi() % GameMap.ROWS)
			if not main.map.can_place_unit(cell):
				continue
			var gain := worth(data, 1, cell) / data.cost
			if gain > best and data.cost <= limit:
				best = gain
				price = data.cost
				action = func() -> void:
					main.selected = data
					main._try_build(cell)
					main.selected = null
	if best > 0.0 and main.economy.food >= price:
		action.call()
		main._pick(null)
