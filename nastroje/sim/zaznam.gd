extends SceneTree
## Hraje skutečnou hru (stejné taktiky jako simulátor) a zapisuje každý tah, aby šel v simulátoru přehrát.
## godot --headless --fixed-fps 20 --path PROJEKT -s nastroje/sim/zaznam.gd -- mapa taktika her výstup [první_číslo]
## styl: nove = jen nové základní jednotky, male = 6 jednotek a pak jen vylepšuje, nej = co dá nejvíc za maso
var main: Node
var style := "nej"
var line_done := 0
var out: FileAccess
var frame := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	style = args[1]
	out = FileAccess.open(args[3], FileAccess.WRITE)
	var first := int(args[4]) if args.size() > 4 else 1
	await process_frame
	for i in int(args[2]):
		await play(args[0], first + i)
	quit()

func play(id: String, number: int) -> void:
	seed(number)
	paused = false
	for f in ["user://nastaveni.cfg", "user://hra.save", "user://hra.json"]:
		DirAccess.remove_absolute(f)
	var S = load("res://scripts/settings.gd")
	S.skip_menu = true
	S.battle_map = id
	S.won = ["udoli", "soutez", "brod", "pravek"]
	S.seen_star = true
	S.speed = 1
	S.volume_game = 0
	change_scene_to_file("res://scenes/main.tscn")
	for i in 6:
		await process_frame
	main = current_scene
	if main.map.info.get("name") != load("res://scripts/mapy.gd").MAPS[id]["name"]:
		main.map.load_map(id, number)
	line_done = 0
	frame = 0
	write_map(id)
	for i in 6:
		if not buy():
			break
	main.waves.start_next_wave()
	var goal: int = load("res://scripts/mapy.gd").MAPS[id]["goal"]
	var log := []
	var wave := 1
	while not main.game_over and main.waves.wave <= goal and frame < 60000:
		await process_frame
		if paused:
			paused = false
		frame += 1
		if frame % (100 if style == "lenoch" else 10) == 0:
			for k in 6:
				if not buy():
					break
		if main.waves.wave != wave:
			log.append(main.lives)
			wave = main.waves.wave
	var kinds := {}
	for u in main.units.values():
		var k: String = "%s%d%s" % [u.data.display_name, u.level, "*".repeat(u.stars)]
		kinds[k] = kinds.get(k, 0) + 1
	var won: bool = main._won or (not main.game_over and main.waves.wave > goal)
	out.store_line("end\t%d\t%d\t%s" % [main.waves.wave, 1 if won else 0, ",".join(log.map(func(v: int) -> String: return str(v)))])
	out.flush()
	print("VYSLEDEK %s %s #%d vlna %d/%d %s životy %s | %s maso %d" % [id, style, number, main.waves.wave, goal, "PROHRA" if main.game_over else "ok", log, kinds, main.economy.food])

func act(what: String, a: String, cell: Vector2i) -> void:
	out.store_line("act\t%d\t%d\t%s\t%s\t%d\t%d" % [frame, main.waves.wave, what, a, cell.x, cell.y])

func cell_of(node: Node) -> Vector2i:
	for dict: Dictionary in [main.units, main.traps]:
		for cell: Vector2i in dict:
			if dict[cell] == node:
				return cell
	return Vector2i(-1, -1)

func cells_text(list: Array) -> String:
	return " ".join(list.map(func(c: Vector2i) -> String: return "%d,%d" % [c.x, c.y]))

func write_map(id: String) -> void:
	var M: GDScript = load("res://scripts/mapy.gd")
	var map: Node = main.map
	out.store_line("game\t%s\t%s" % [style, id])
	for route: String in map.info["routes"]:
		var points := " ".join((map.info["routes"][route] as Array).map(func(p: Array) -> String: return "%s,%s" % [p[0], p[1]]))
		out.store_line("route\t%s\t%s" % [route, points])
	var free := []
	var trapable := []
	for y in 9:
		for x in 20:
			if map.can_place_unit(Vector2i(x, y)):
				free.append(Vector2i(x, y))
			if map.can_place_trap(Vector2i(x, y)):
				trapable.append(Vector2i(x, y))
	out.store_line("cells\tfree\t" + cells_text(free))
	out.store_line("cells\ttrap\t" + cells_text(trapable))
	out.store_line("cells\tpath\t" + cells_text(map.path_tiles.keys()))
	for key in ["ford", "tar", "tunnel"]:
		out.store_line("cells\t%s\t%s" % [key, cells_text(M.cells(map.info, key).keys())])
	out.store_line("cells\tgrave\t" + cells_text(map.obstacles.keys().filter(func(c: Vector2i) -> bool: return str(map.obstacles[c]).begins_with("hrob"))))

func reach_tiles(cell: Vector2i, reach: float) -> float:
	var n := 0
	for tile in main.map.path_tiles:
		if Vector2(tile).distance_to(Vector2(cell)) <= reach:
			n += 1
	return minf(n, 22.0)

func worth(d: UnitData, count: int, cell: Vector2i) -> float:
	var salvo := float(d.volley_min)
	for i in d.volley_chances.size():
		salvo += i * d.volley_chances[i]
	var hits := 1.0 + minf(d.pierce * 0.3, 1.0) + d.splash * 0.5
	return d.damage * Unit.power_of(d, count) / d.cooldown * hits * (salvo * 0.6 if salvo > 1.0 else 1.0) * reach_tiles(cell, d.attack_range)

const PLAIN := {"kyj": "club", "kamen": "stone"}
var U := load("res://scripts/unit.gd")

func unit_data(n: String) -> Resource:
	return load("res://data/units/%s.tres" % n)

func score_cell(c: Vector2i, reach: float) -> float:
	return reach_tiles(c, reach) + randf() * 0.1

func good_cell(reach: float, tries := 14) -> Vector2i:
	var best := Vector2i(-1, -1)
	var v := -1.0
	for i in tries:
		var c := Vector2i(randi() % 20, randi() % 9)
		if main.map.can_place_unit(c) and score_cell(c, reach) > v:
			v = score_cell(c, reach)
			best = c
	return best

## Začátečník: prostě někam vedle cesty.
func any_cell() -> Vector2i:
	for i in 200:
		var c := Vector2i(randi() % 20, randi() % 9)
		if main.map.can_place_unit(c) and reach_tiles(c, 1.5) > 0:
			return c
	return Vector2i(-1, -1)

func make(n: String, random_place := false) -> bool:
	var d := unit_data(n)
	if main.economy.food < d.cost:
		return false
	var c := any_cell() if random_place else good_cell(d.attack_range, 30)
	if c.x < 0:
		return false
	u_new(d, c)
	return true

func count() -> int:
	return main.units.size()

## Nejlevnější šipka (bez hvězd), případně i vývoj jednotky.
func improve(evolve := true, pick_random := false) -> bool:
	var food: int = main.economy.food
	var list: Array = main.units.values()
	if pick_random:
		list.shuffle()
	for u in list:
		if evolve and u.can_evolve(main.waves.wave):
			if food >= u.data.evolve_cost:
				u_ev(u)
				return true
			return false
		if u.can_upgrade() and not u.star_next() and food >= u.upgrade_price():
			u_up(u)
			return true
	return false

func star() -> bool:
	for u in main.units.values():
		if u.can_upgrade() and u.star_next() and main.economy.food >= u.upgrade_price():
			u_up(u)
			return true
	return false

func trap(n: String, limit: int) -> bool:
	var d: Resource = load("res://data/traps/%s.tres" % n)
	if main.traps.size() >= limit or main.economy.food < d.cost:
		return false
	var tiles: Array = main.map.path_tiles.keys() if main.map.path_tiles is Dictionary else main.map.path_tiles.duplicate()
	tiles.shuffle()
	for t in tiles:
		if main.map.can_place_trap(Vector2i(t)):
			main.selected = d
			act("trap", n, Vector2i(t))
			main._try_build(Vector2i(t))
			main.selected = null
			return true
	return false

func line() -> bool:
	for l: Dictionary in main._lines():
		if l["open"] and l["base"] is UnitData and main.economy.food >= l["price"]:
			act("line", l["base"].resource_path.get_file().get_basename(), Vector2i(-1, -1))
			main._evolve_line(l["base"])
			return true
	return false

func saving_line() -> bool:
	for l: Dictionary in main._lines():
		if l["open"] and l["base"] is UnitData and count() >= 8:
			return true
	return false

func buy() -> bool:
	match style:
		"male":
			return clever()
		"vetsinou_zblizka":
			if count() < 8:
				return make("stone" if count() % 3 == 2 else "club")
			return improve() or make("stone" if count() % 3 == 2 else "club")
		"zblizka":
			if count() < 8:
				return make("club")
			return improve() or make("club")
		"strelci":
			if count() < 8:
				return make("stone")
			return improve() or make("stone")
		"jen_kyj":
			return make("club")
		"jen_kamen":
			return make("stone")
		"pul_napul", "lenoch":
			return make("club" if count() % 2 == 0 else "stone")
		"malo_kyju":
			if count() < 4:
				return make("club")
			return improve() or star()
		"sest_kamenu":
			if count() < 6:
				return make("stone")
			return improve() or star()
		"vyvazene":
			if count() < 8:
				return make("club" if count() % 2 == 0 else "stone")
			return improve() or make("club" if count() % 3 == 0 else "stone")
		"nahodne", "nahodne2":
			var r := randi() % 3
			if r == 0 or count() < 3:
				return make(["club", "stone"][randi() % 2], true)
			return improve(true, true)
		"sirka_pak_sipky":
			if count() < 14:
				return make("club" if count() % 2 == 0 else "stone")
			return improve()
		"kyj_na_sekery":
			if count() < 5:
				return make("club")
			return improve() or (main.waves.wave > 6 and make("club"))
		"kamen_na_praky":
			if count() < 7:
				return make("stone")
			return improve() or make("stone")
		"pasti":
			if main.traps.size() < 6 and count() >= 3:
				if trap("stake" if main.traps.size() % 2 == 0 else "mud", 6):
					return true
			if count() < 8:
				return make("club" if count() % 2 == 0 else "stone")
			return improve() or make("stone")
		"cela_rada":
			if line():
				return true
			if count() < 10:
				return make("club" if count() % 2 == 0 else "stone")
			return improve(false) or (count() < 16 and make("stone"))
		"hvezdy":
			if count() < 6:
				return make("club" if count() % 2 == 0 else "stone")
			return star() or improve(false) or make("stone")
		"mistr":
			# Dobrá taktika: pár pastí a k tomu vždy to, co dá nejvíc za maso.
			if main.traps.size() < 8 and count() >= 6 + main.traps.size() * 2:
				return trap("stake" if main.traps.size() % 2 == 0 else "mud", 8)
			for u in main.traps.values():
				if u.can_upgrade() and main.economy.food >= u.upgrade_price() * 3:
					act("uptrap", "", cell_of(u))
					main.economy.spend(u.upgrade_price())
					u.upgrade()
					return true
			return clever()
		"nej", "nove":
			return clever()
	return false

func clever() -> bool:
	var best := 0.0
	var action: Callable
	var price := 0
	var food: int = main.economy.food
	var wave: int = main.waves.wave
	if style != "nove":
		for cell: Vector2i in main.units:
			var u: Unit = main.units[cell]
			var now := worth(u.data, u.steps(), cell)
			var cost := 0
			# balík: šipky a vývoj; koupí se jeho první krok
			if u.stars == 0 and u.data.evolves_to != null and wave >= u.data.evolve_wave:
				for i in range(u.level - 1, u.data.max_level - 1):
					cost += Unit.price_of(u.data, i)
				cost += u.data.evolve_cost
				var g := (worth(u.data.evolves_to, 0, cell) - now) / cost
				if g > best:
					best = g
					if u.level < u.data.max_level:
						price = u.upgrade_price()
						action = u_up.bind(u)
					else:
						price = u.data.evolve_cost
						action = u_ev.bind(u)
			if u.can_upgrade() and (not u.star_next() or u.data.evolves_to == null):
				var g2 := (worth(u.data, u.steps() + 1, cell) - now) / u.upgrade_price()
				if g2 > best:
					best = g2
					price = u.upgrade_price()
					action = u_up.bind(u)
	if style != "male" or main.units.size() < 6:
		for d: UnitData in main.CONFIG.units:
			if wave < d.unlock_wave:
				continue
			for i in 10:
				var cell := Vector2i(randi() % 20, randi() % 9)
				if not main.map.can_place_unit(cell):
					continue
				var g := worth(d, 0, cell) / d.cost
				# Bez vzdušné obrany to nejde: drží aspoň třetinu střelců.
				if d.projectile_speed > 0.0 and shooters() * 3 < main.units.size():
					g *= 3.0
				if g > best:
					best = g
					price = d.cost
					action = u_new.bind(d, cell)
	if best > 0.0 and food >= price:
		action.call()
		return true
	return false

func shooters() -> int:
	var n := 0
	for u in main.units.values():
		if u.data.projectile_speed > 0.0:
			n += 1
	return n

func u_up(u: Unit) -> void:
	act("up", "", cell_of(u))
	main.economy.spend(u.upgrade_price())
	u.upgrade()

func u_ev(u: Unit) -> void:
	act("ev", "", cell_of(u))
	main.economy.spend(u.data.evolve_cost)
	u.evolve()

func u_new(d: UnitData, cell: Vector2i) -> void:
	act("unit", d.resource_path.get_file().get_basename(), cell)
	main.selected = d
	main._try_build(cell)
	main.selected = null
