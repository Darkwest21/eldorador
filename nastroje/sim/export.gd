extends SceneTree
## Vyveze ze hry všechno, co rychlý simulátor potřebuje: čísla se nikde neopisují.
## godot --headless --path PROJEKT -s nastroje/sim/export.gd -- VYSTUP [seedů_na_mapu]

var out: FileAccess

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = FileAccess.open(args[0], FileAccess.WRITE)
	var seeds := int(args[1]) if args.size() > 1 else 200
	var U: GDScript = load("res://scripts/unit.gd")
	var W: GDScript = load("res://scripts/wave_manager.gd")
	var Z: GDScript = load("res://scripts/zvirata.gd")
	var M: GDScript = load("res://scripts/mapy.gd")
	var Vojak: GDScript = load("res://scripts/vojak.gd")
	var S: GDScript = load("res://scripts/schopnost.gd")
	var config: Resource = load("res://data/game.tres")
	var main_consts: Dictionary = load("res://scripts/main.gd").get_script_constant_map()

	for key in ["start_food", "food_per_second", "base_lives", "wave_pause"]:
		line("config", [key, config.get(key)])
	line("config", ["extra_waves", W.EXTRA])
	line("config", ["gap", W.GAP])
	line("config", ["escort_gap", W.ESCORT_GAP])
	line("config", ["more", W.MORE])
	line("config", ["first_size", W.FIRST_SIZE])
	line("config", ["size_step", W.SIZE_STEP])
	line("config", ["star_share", U.STAR_SHARE])
	line("config", ["star_split", U.STAR_SPLIT])
	line("config", ["beyond_power", U.BEYOND_POWER])
	line("config", ["beyond_price", U.BEYOND_PRICE])
	line("config", ["arrow_share", U.ARROW_SHARE])
	line("config", ["melee_haste", U.MELEE_HASTE])
	line("config", ["star_reach", U.STAR_REACH])
	for key in ["WHIRL_TIME", "WHIRL_HITS", "WHIRL_DAMAGE", "THRUST_TILES", "BACKSTAB", "TWIN", "KNOCK_TILES", "KNOCK_REST", "FRENZY_KILLS",
			"FRENZY_RATE", "FRENZY_TIME", "BLAST_TARGET", "BLAST_AROUND", "BLAST_TILES", "CARCASS_TIME", "CARCASS_SLOW", "CARCASS_POISON",
			"BOULDER_DAMAGE", "BOULDER_TIME", "CANISTER_TILES", "CANISTER_ANGLE"]:
		line("config", [key.to_lower(), S.get_script_constant_map()[key]])
	# Časy a vzdálenosti schopností, ať je má simulátor ze stejného místa.
	for pair: Array in [["enemy", "res://scripts/enemy.gd"], ["unit", "res://scripts/unit.gd"], ["pile", "res://scripts/lezici.gd"],
			["shot", "res://scripts/kartac.gd"], ["night", "res://scripts/noc.gd"], ["spit", "res://scripts/efekt_plivanec.gd"], ["trap", "res://scripts/trap.gd"]]:
		var consts: Dictionary = load(pair[1]).get_script_constant_map()
		for key: String in consts:
			if consts[key] is float or consts[key] is int:
				line("config", [pair[0] + "_" + key.to_lower(), consts[key]])
	for name: String in W.RETIRE:
		line("retire", [name, W.RETIRE[name]])

	for file in DirAccess.get_files_at("res://data/units"):
		var d: Resource = load("res://data/units/" + file.trim_suffix(".remap"))
		var fields := resource_fields(d)
		fields.append(["loads", Vojak.look(d).loaded != null])
		record("unit", d, fields)
	for file in DirAccess.get_files_at("res://data/traps"):
		var d: Resource = load("res://data/traps/" + file.trim_suffix(".remap"))
		record("trap", d, resource_fields(d))
	for file in DirAccess.get_files_at("res://data/enemies"):
		var d: Resource = load("res://data/enemies/" + file.trim_suffix(".remap"))
		record("enemy", d, resource_fields(d))
	line("order", ["units"] + config.units.map(name_of))
	line("order", ["traps"] + config.traps.map(name_of))
	line("order", ["enemies"] + config.enemies.map(name_of))

	# Kontrolní tabulka: simulátor si vzorce spočítá sám a musí mu vyjít totéž.
	for first: Resource in config.units:
		var d: Resource = first
		while d != null:
			for count in 13:
				var level: int = count % d.max_level + 1
				var stars: int = count / d.max_level
				line("check", [name_of(d), count, d.damage * U.power_of(d, count), U.price_of(d, count) if count < 12 else 0,
					U.reach_of(d, level, stars), U.haste_of(d, level, stars), U.build_price(d)])
			d = d.evolves_to

	for id: String in M.ORDER:
		for seed_ in range(1, seeds + 1):
			map_out(id, seed_, M)
	out.close()
	print("EXPORT hotovo")
	quit()


func name_of(d: Variant) -> String:
	return (d as Resource).resource_path.get_file().get_basename() if d is Resource else "-"


func resource_fields(d: Resource) -> Array:
	var fields := []
	for p: Dictionary in d.get_script().get_script_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var v: Variant = d.get(p["name"])
		if v is Resource:
			v = name_of(v)
		elif v == null:
			v = "-"
		if v is Color:
			continue
		fields.append([p["name"], v])
	return fields


func record(kind: String, d: Resource, fields: Array) -> void:
	for f: Array in fields:
		line(kind, [name_of(d), f[0], f[1]])


func text(v: Variant) -> String:
	if v is Array or v is PackedFloat32Array or v is PackedInt32Array:
		return ",".join(Array(v).map(text))
	if v is Vector2:
		return "%f,%f" % [v.x, v.y]
	if v is bool:
		return "1" if v else "0"
	if v is float:
		return "%.12g" % v if false else String.num(v, 10)
	return str(v)


func line(kind: String, values: Array) -> void:
	out.store_line(kind + "\t" + "\t".join(values.map(text)))


func cells(list: Array) -> String:
	return " ".join(list.map(func(c: Vector2i) -> String: return "%d,%d" % [c.x, c.y]))


func map_out(id: String, seed_: int, M: GDScript) -> void:
	var map: Node2D = load("res://scripts/map.gd").new()
	map.load_map(id, seed_)
	var info: Dictionary = map.info
	line("map", [id, seed_, info["goal"],
		info.get("only", false), info.get("night", false), info.get("camp")[0], info.get("camp")[1]])
	for name: String in info.get("waves", {}):
		line("mwave", [name, info["waves"][name]])
	if info.get("boss", "") != "":
		line("mboss", [info["boss"]])
	line("mforce", info["force"])
	line("mfood", info["food"])
	line("mtime", info["time"])
	line("mbeat", info["beat"])
	line("mboss_hp", [info.get("boss_hp", 0), info.get("chief", info.get("boss", "-"))])
	if info.has("lair"):
		line("mlair", [info["lair"][2], info["lair"][0], info["lair"][1]])
	for name: String in info.get("rare", {}):
		line("mrare", [name, info["rare"][name][0], info["rare"][name][1]])
	for name: String in info.get("seldom", {}):
		var rule: Array = info["seldom"][name]
		line("mseldom", [name, rule[0], rule[1], rule[2], rule[3]])
	for route: String in info["routes"]:
		var points := " ".join((info["routes"][route] as Array).map(func(p: Array) -> String: return "%s,%s" % [p[0], p[1]]))
		line("route", [route, points])
	var free := []
	var trap := []
	for y in 9:
		for x in 20:
			var c := Vector2i(x, y)
			if map.can_place_unit(c):
				free.append(c)
			if map.can_place_trap(c):
				trap.append(c)
	line("cells", ["free", cells(free)])
	line("cells", ["trap", cells(trap)])
	line("cells", ["path", cells(map.path_tiles.keys())])
	for key in ["ford", "tar", "tunnel"]:
		line("cells", [key, cells(M.cells(info, key).keys())])
	var graves: Array = map.obstacles.keys().filter(func(c: Vector2i) -> bool: return str(map.obstacles[c]).begins_with("hrob"))
	line("cells", ["grave", cells(graves)])
	if info.has("geyser"):
		line("geyser", [info["geyser"][0], info["geyser"][1], map.GEYSER_EVERY, map.GEYSER_REACH])
	line("endmap", [])
	map.free()
