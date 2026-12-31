extends SceneTree
## Každá chyba, kterou jsme kdy opravili, má tady svoji zkoušku. Zkouší se na mnoha náhodných případech.
## godot --headless --fixed-fps 30 --path . -s test/opravy.gd

const NONE := Vector2i(-1, -1)

var main: Node
var eko: Node
var fails := 0
var count := 0


func _initialize() -> void:
	seed(7)
	await process_frame
	for method in get_method_list():
		if str(method["name"]).begins_with("t_"):
			await open_game()
			var before := fails
			var begun := Time.get_ticks_msec()
			await call(method["name"])
			print("%s %s (%.1f s)" % ["ok   " if fails == before else "CHYBA", str(method["name"]).trim_prefix("t_").replace("_", " "), (Time.get_ticks_msec() - begun) / 1000.0])
	print("\n%d kontrol, chyb: %d" % [count, fails])
	quit(1 if fails > 0 else 0)


func check(ok: bool, detail: Variant = "") -> void:
	count += 1
	if not ok:
		fails += 1
		if fails < 60:
			print("       × ", detail)


func open_game() -> void:
	paused = false
	Engine.time_scale = 1.0
	for file in ["hra.json", "nastaveni.cfg"]:
		DirAccess.remove_absolute("user://" + file)
	Settings.speed = 1
	Settings.test_mode = false
	Settings.skip_menu = true
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	main = current_scene
	eko = main.eko


func run_village(time: float, dt: float = 0.05) -> void:
	for i in int(time / dt):
		eko._process(dt)


func put(kind: String, cell: Vector2i) -> void:
	for x in range(-1, 2):
		for y in range(-2, 2):
			eko.things.erase(cell + Vector2i(x, y))
			eko._fallen.erase(cell + Vector2i(x, y))
	eko.buildings[cell] = kind
	eko.things_changed()


func enemy_at(kind: String, points: PackedVector2Array, hp: float = 1.0) -> Enemy:
	var enemy: Enemy = load("res://scenes/enemy.tscn").instantiate()
	enemy.setup(load("res://data/enemies/%s.tres" % kind), points, hp)
	main._add_enemy(enemy)
	return enemy


func unit_at(kind: String, at: Vector2) -> Unit:
	var unit: Unit = load("res://scenes/unit.tscn").instantiate()
	unit.setup(load("res://data/units/%s.tres" % kind))
	unit.position = at
	main.entities.add_child(unit)
	return unit


# --- Obrana ---

## „když dám přeskočit k další vlně tak nedostanu jídlo navíc“
func t_za_preskocene_cekani_je_jidlo() -> void:
	for i in 60:
		var left := randf_range(0.0, 15.0)
		main.waves._queue.clear()
		main.waves.countdown = left
		var food: int = main.economy.food
		main.waves.start_next_wave()
		check(main.economy.food - food == roundi(left * main.CONFIG.food_per_second), "%s s -> +%d" % [left, main.economy.food - food])


## Past zraní při každém vstupu právě jednou, i když se hra na chvíli zasekne.
func t_past_zrani_jednou_za_vstup_pri_jakemkoli_fps() -> void:
	main.set_process(false)
	for x in range(2, 18, 3):
		for y in GameMap.ROWS:
			var cell := Vector2i(x, y)
			if main.map.can_place_trap(cell):
				main.selected = load("res://data/traps/stake.tres")
				main.economy.food = 9999
				main._try_build(cell)
	main.selected = null
	var expected: Array = []
	for dt in [1.0 / 60.0, 1.0 / 20.0, 0.1, 0.35, 0.8]:
		for kind in ["wolf", "boar", "mammoth"]:
			for lane in 2:
				var enemy := enemy_at(kind, main.map.lane_points(lane), 100.0)
				enemy.set_process(false)
				while enemy.alive and enemy._next < enemy._points.size():
					enemy._process(dt)
				var lost := roundi((enemy.max_hp - enemy.hp) / (enemy.max_hp * 0.08))
				if expected.size() < 6:
					expected.append(lost)
				check(lost == expected[["wolf", "boar", "mammoth"].find(kind) * 2 + lane] and lost > 0,
					"%s, pruh %d, krok %.2f s: %d zásahů místo %d" % [kind, lane, dt, lost, expected[["wolf", "boar", "mammoth"].find(kind) * 2 + lane]])
				enemy.free()


## Kadence nesmí záviset na rychlosti hry ani na FPS.
func t_kadence_nezavisi_na_fps() -> void:
	for kind in ["club", "dagger", "stone", "net", "musket"]:
		var results: Array = []
		for dt in [1.0 / 120.0, 1.0 / 60.0, 1.0 / 20.0, 0.1]:
			var enemy := enemy_at("mammoth", PackedVector2Array([Vector2(400, 200), Vector2(401, 200)]), 1000.0)
			enemy.set_process(false)
			var unit := unit_at(kind, Vector2(400, 150))
			unit.set_process(false)
			var shots := 0
			var last := -1.0
			for k in int(60.0 / dt):
				var before: float = unit._cooldown
				unit._process(dt)
				if unit._cooldown > before:
					shots += 1
			results.append(shots)
			enemy.free()
			unit.free()
			for node in main.entities.get_children():
				if node is Projectile:
					node.free()
		check(results.max() - results.min() <= 1, "%s: rány za minutu při 120/60/20/10 FPS: %s" % [kind, results])


## Průrazná střela nesmí zmizet, když cíl padne dřív, než vyletí.
func t_pruraz_doleti_i_kdyz_cil_padne() -> void:
	for i in 20:
		var first := enemy_at("wolf", PackedVector2Array([Vector2(500, 200), Vector2(501, 200)]))
		var second := enemy_at("boar", PackedVector2Array([Vector2(560, 200), Vector2(561, 200)]), 50.0)
		var unit := unit_at("gastraphetes", Vector2(400, 200))
		for node in [first, second, unit]:
			node.set_process(false)
		unit._attack(first)
		first.take_damage(9999.0)
		for k in 40:
			for node in main.entities.get_children():
				if node is Projectile:
					node._process(0.03)
		check(second.hp < second.max_hp, "šipka se ztratila")
		second.take_damage(999999.0)
		unit.free()


## Střela, které cíl padl, doletí na zem a nikde nevisí.
func t_strela_bez_cile_neviso_a_skonci() -> void:
	for kind in ["stone", "sling", "atlatl", "bow", "crossbow", "gastraphetes", "net", "catapult", "cannon", "rockets", "musket"]:
		var enemy := enemy_at("wolf", PackedVector2Array([Vector2(500, 200), Vector2(501, 200)]), 1000.0)
		var unit := unit_at(kind, Vector2(400, 200))
		enemy.set_process(false)
		unit.set_process(false)
		unit._attack(enemy)
		enemy.take_damage(9999999.0)
		await process_frame
		for k in 200:
			await process_frame
		check(main.entities.get_children().filter(func(n: Node) -> bool: return n is Projectile).is_empty(), kind + ": střela zůstala viset")
		unit.free()


## Kámen z původního zadání: „zasažený smrdí a ostatní ho nepředběhnou“.
func t_smradocha_nikdo_nepredbehne() -> void:
	for i in 12:
		var slow := enemy_at("boar", main.map.lane_points(i % 2), 100.0)
		slow.set_process(false)
		for k in 60:
			slow._process(0.05)
		var wolf := enemy_at("wolf", main.map.lane_points((i + 1) % 2), 100.0)
		wolf.set_process(false)
		for k in 20:
			wolf._process(0.05)
		slow.slow(0.5, 3.0)
		var ahead := true
		for k in 55:
			slow._process(0.05)
			wolf._process(0.05)
			ahead = ahead and wolf.travelled < slow.travelled
		check(ahead, "vlk předběhl smraďocha: %d > %d" % [wolf.travelled, slow.travelled])
		for k in 200:
			slow._process(0.05)
			wolf._process(0.05)
		check(wolf.travelled > slow.travelled or not wolf.alive, "po vyvětrání zase může předbíhat")
		for enemy in [slow, wolf]:
			enemy.free()


## „ze 70 procent poletí 3 kameny a z 20 4 a 10 procent 5“
func t_sit_hazi_tri_az_pet_kamenu() -> void:
	var unit := unit_at("net", Vector2(400, 200))
	var counts := {3: 0, 4: 0, 5: 0}
	for i in 6000:
		counts[unit._volley_size()] += 1
	check(absf(counts[3] / 6000.0 - 0.7) < 0.03 and absf(counts[4] / 6000.0 - 0.2) < 0.03 and absf(counts[5] / 6000.0 - 0.1) < 0.03, counts)


## Boj: „u vybrané jednotky jen vylepšení, po ťuknutí vedle zase stavění“
func t_vyber_jednotky_a_stavby() -> void:
	main.economy.food = 5000
	for i in 30:
		main.selected = main.CONFIG.units.pick_random()
		var cell := Vector2i(randi() % 20, randi() % 9)
		if not main.map.can_place_unit(cell):
			continue
		main._try_build(cell)
		main._pick(main.units[cell])
		check(main.hud._upgrade.visible and main.hud._build_buttons.all(func(b: Button) -> bool: return not b.visible))
		main._pick(null)
		check(not main.hud._upgrade.visible and main.hud._build_buttons.all(func(b: Button) -> bool: return b.visible))


## Velká čísla se nahoře musí vejít.
func t_velka_cisla_se_vejdou() -> void:
	for food in [0, 999, 99999, 999999]:
		main.economy.food = food
		main.economy.food_changed.emit(food)
		main.waves.wave = 188
		main.waves.countdown = 15.0
		main.hud.set_lives(20)
		await process_frame
		await process_frame
		var right := 0.0
		for button in main.hud.find_children("*", "Button", true, false):
			if button.is_visible_in_tree() and button.global_position.y < 60 and not button is GearButton:
				right = maxf(right, button.get_global_rect().end.x)
		check(right <= 1196.0, "jídlo %d: lišta končí na %d, kolečko začíná na 1200" % [food, right])


# --- Osada ---

## „nejde posunout, a nemůžu zvolit co kam“
func t_stavba_stoji_presne_tam_kam_ji_dam() -> void:
	for i in 60:
		var kind: String = ["sawmill", "farm", "house", "lodge"].pick_random()
		eko.wood = 100
		eko.choose(kind)
		var cell := Vector2i(randi() % eko.SIZE.x, randi() % eko.SIZE.y)
		eko._move_ghost(cell)
		check(eko.ghost == cell, "náhled neposlechl")
		var fits: bool = eko._room_for(cell)
		var before: int = eko.sites.size()
		eko.confirm_build()
		check(eko.sites.size() == before + (1 if fits else 0) and (not fits or eko.sites[cell]["kind"] == kind), "%s na %s, místo je: %s" % [kind, cell, fits])
		check(eko.wood == 100 - (eko.COSTS[kind] if fits else 0))
		eko.cancel_build()


## Každá budova se celá vejde na mapu a jde se k ní dostat zpod lišty.
func t_budovy_nejdou_pres_okraj() -> void:
	eko.things.clear()
	eko.wood = 100000
	for kind in ["sawmill", "farm", "house", "lodge", "townhall"]:
		eko.placing = kind
		for x in eko.SIZE.x:
			for y in eko.SIZE.y:
				var cell := Vector2i(x, y)
				if not eko._room_for(cell):
					continue
				var size := 270.0 if kind == "townhall" else 190.0
				var box := Rect2(eko.center(cell) - Vector2(size / 2.0, size * 0.8), Vector2(size, size))
				check(Rect2(0, 0, eko.SIZE.x * 64, eko.SIZE.y * 64 + 38).encloses(box), "%s na %s leze ven" % [kind, cell])
				if kind == "sawmill" or kind == "house":
					check(eko.center(cell).x + eko.DROP_STAND.x <= eko.SIZE.x * 64 - 10, "%s na %s: nosič by stál mimo mapu" % [kind, cell])
	eko.placing = ""
	# Nejnižší řada musí jít posunout nad spodní tlačítka.
	eko._scroll_to(Vector2(0, -99999))
	var lowest: float = eko.position.y + eko.center(Vector2i(5, eko.SIZE.y - 1)).y
	check(lowest <= 600.0, "nejnižší řada je na y=%d, tlačítka začínají na 610" % lowest)


## Náhled se má ukázat tam, kde je vidět, ne pod lištou.
func t_nahled_je_videt() -> void:
	for i in 80:
		eko.wood = 100
		eko._scroll_to(Vector2(randf_range(-1300, 0), randf_range(-900, 72)))
		eko.choose(["sawmill", "farm", "house", "lodge"].pick_random())
		var at: Vector2 = eko.position + eko.center(eko.ghost)
		check(Rect2(40, 100, 1200, 510).has_point(at), "náhled na obrazovce %s" % at)
		eko.cancel_build()


## „nechci aby ho hned všichni lidi šli stavět“
func t_stavi_jen_ten_koho_poslu() -> void:
	for i in 5:
		eko._add_person("worker", "Muž", eko.center(eko.SIZE / 2) + Vector2(i * 30, 40))
	eko.wood = 50
	eko.choose("house")
	eko.confirm_build()
	run_village(20)
	check(eko.people.all(func(p: Variant) -> bool: return p.state == "idle"))
	eko.selected = eko.people[2]
	eko.command("build")
	run_village(12)
	check(eko.people.filter(func(p: Variant) -> bool: return p.state in ["to_site", "building"]).size() == 1)


## „stavění mnohem pomalejší a může stavět víc lidí“; žena o 5 % pomaleji.
func t_doba_stavby() -> void:
	for kind in ["sawmill", "farm", "house"]:
		for crew: Array in [["worker"], ["gatherer"], ["worker", "worker"], ["worker", "gatherer", "worker"]]:
			eko.people.clear()
			eko.sites.clear()
			eko.buildings.clear()
			var cell: Vector2i = eko.SIZE / 2
			eko.sites[cell] = {"kind": kind, "progress": 0.0}
			var rate := 0.0
			for art in crew:
				var person: Variant = eko._add_person(art, "", eko.center(cell))
				person.outfit = "builder_woman" if art == "gatherer" else "builder"
				person.state = "building"
				person.site = cell
				rate += 1.0 / 1.05 if art == "gatherer" else 1.0
			var time := 0.0
			while eko.sites.has(cell) and time < 300.0:
				eko._process(0.05)
				time += 0.05
			check(absf(time - eko.BUILD_TIMES[kind] / rate) < 0.5, "%s, %d lidí: %.1f s místo %.1f" % [kind, crew.size(), time, eko.BUILD_TIMES[kind] / rate])


## Po dostavění nikdo neskočí o kus vedle a nikdo neodejde z mapy.
func t_po_dostaveni_nikdo_neskoci() -> void:
	eko.things.clear()
	for i in 40:
		eko.placing = "sawmill"
		var cell := Vector2i(randi() % eko.SIZE.x, randi() % eko.SIZE.y)
		if not eko._room_for(cell):
			continue
		eko.placing = ""
		eko.people.clear()
		eko.sites[cell] = {"kind": "sawmill", "progress": 0.99}
		var man: Variant = eko._add_person("worker", "Muž", eko.center(cell) + Vector2(0, 34))
		man.outfit = "builder"
		eko._go_build(man, cell)
		var last: Vector2 = man.pos
		var jump := 0.0
		for k in 200:
			eko._process(0.05)
			jump = maxf(jump, man.pos.distance_to(last))
			last = man.pos
		check(eko.buildings.has(cell), "nedostavěno")
		check(jump < 8.0, "skok o %d px" % jump)
		check(Rect2(0, 0, eko.SIZE.x * 64, eko.SIZE.y * 64).has_point(man.pos), "mimo mapu: %s" % man.pos)
		eko.buildings.clear()


## „nechci u toho z každého domečku ženu, jen z prvního“
func t_zena_jen_z_prvniho_domecku() -> void:
	for i in 6:
		var cell := Vector2i(5 + i * 5, 10)
		put("sawmill", cell)
		eko.buildings.erase(cell)
		eko.sites[cell] = {"kind": "house", "progress": 0.0}
		eko._finish_site(cell)
		check(eko.people.filter(func(p: Variant) -> bool: return eko._is_woman(p)).size() == 1)


## Kmen se při jiném rozkazu nesmí ztratit: z každého stromu je vždy 8 dřev.
func t_z_kazdeho_stromu_je_osm_drev() -> void:
	eko.things.clear()
	var mill: Vector2i = eko.SIZE / 2
	put("sawmill", mill)
	for i in 25:
		eko.people.clear()
		eko.things.clear()
		eko._fallen.clear()
		eko.sites.clear()
		eko.buildings = {mill: "sawmill"}
		eko.wood = 0
		var tree := mill + Vector2i(randi_range(-6, -3), randi_range(-2, 3))
		eko.things[tree] = "tree"
		eko.things_changed()
		var man: Variant = eko._add_person("worker", "Muž", eko.center(mill) + Vector2(0, 60))
		man.outfit = "worker"
		eko._go_chop(man, tree)
		var blocked := i % 3 == 0
		for k in 9000:
			eko._process(0.05)
			if k % 97 == 0 and randi() % 3 == 0:
				eko.selected = man
				eko.command("stop")
				# Na místě stromu mezitím může vyrůst nový stromek.
				if blocked and not eko.things.has(tree) and man.state == "idle" and eko._fallen.is_empty():
					pass
				# Po rozkazu se člověk sám odznačí, další rozkaz chce nové označení.
				eko.selected = man
				eko.command("chop")
			if eko._fallen.is_empty() and eko.things.is_empty() and man.state == "idle":
				break
		check(eko.wood == 8, "ze stromu bylo %d dřev" % eko.wood)


## Kmen v náručí se neztratí, ani když je na místě stromu mezitím něco jiného.
func t_kmen_se_neztrati_ani_kdyz_je_misto_obsazene() -> void:
	var mill: Vector2i = eko.SIZE / 2
	put("sawmill", mill)
	for state in ["lift", "carry", "unload"]:
		for thing in ["", "sapling", "stavba"]:
			eko.people.clear()
			eko._fallen.clear()
			eko.sites.clear()
			eko.wood = 0
			var cell := mill + Vector2i(-4, 2)
			eko.things.erase(cell)
			eko._saplings.clear()
			var man: Variant = eko._add_person("worker", "Muž", eko.center(cell))
			man.outfit = "worker"
			man.tree = cell
			man.state = state
			man.timer = 1.0
			man.target = eko.center(mill) + eko.DROP_STAND
			if thing == "sapling":
				eko.things[cell] = "sapling"
				eko._saplings[cell] = {"grow": 0.0, "tended": false}
			elif thing == "stavba":
				eko.sites[cell] = {"kind": "house", "progress": 0.0}
			eko.selected = man
			eko.command("stop")
			var logs := 0
			for place in eko._fallen:
				logs += maxi(eko._fallen[place]["logs"], 0)
			check(eko.wood + logs * 2 == 2, "%s, na místě „%s“: zbylo %d dřeva" % [state, thing, eko.wood + logs * 2])


## „Při nesení dřeva ať je dřevorubec pomalejší“
func t_s_kmenem_se_chodi_pomaleji() -> void:
	var speed := {}
	for state in ["walk", "carry"]:
		var man: Variant = eko._add_person("worker", "Muž", Vector2(300, 300))
		man.outfit = "worker"
		man.state = state
		man.target = Vector2(900, 300)
		eko._update(man, 0.0)
		man.change = 0.0
		var from: Vector2 = man.pos
		eko._update(man, 1.0)
		speed[state] = man.pos.distance_to(from)
	check(speed["carry"] > 10.0 and speed["carry"] <= speed["walk"] * 0.65 + 0.01, speed)


## „aby se lidé pomalu změnili na to co jdou dělat a ne hned“
func t_prevlekani_trva_a_nic_mezitim_nedelaji() -> void:
	var man: Variant = eko.people[0]
	run_village(1)
	put("sawmill", eko.SIZE / 2 + Vector2i(4, -3))
	eko.selected = man
	eko.command("chop")
	eko._process(0.02)
	var from: Vector2 = man.pos
	check(man.change > 0.5, "převlékání nezačalo")
	run_village(0.4)
	check(man.pos == from, "při převlékání se hýbe")
	run_village(1.0)
	check(man.pos != from and man.change == 0.0, "po převlečení nejde")


## „+3 jídla každých 6 s“ (chůze mezi záhony se do toho počítá).
func t_pole_dava_tri_jidla_za_sest_sekund() -> void:
	var cell: Vector2i = eko.SIZE / 2
	put("farm", cell)
	var woman: Variant = eko._add_person("gatherer", "Žena", eko.center(cell))
	woman.outfit = "gatherer"
	eko._go_farm(woman, cell)
	run_village(5)
	var larder: int = eko.larder
	var battle: int = main.economy.food
	run_village(120)
	var got: int = eko.larder - larder
	check(got >= 57 and got <= 63, "za 2 minuty %d jídla místo 60" % got)
	check(main.economy.food == battle, "osada změnila jídlo v boji o %d" % (main.economy.food - battle))


## Plodina se mění přesně po čtyřech sklizních a nikdy na tu samou.
func t_plodina_se_stridaji() -> void:
	var cell: Vector2i = eko.SIZE / 2
	put("farm", cell)
	var woman: Variant = eko._add_person("gatherer", "Žena", eko.center(cell))
	woman.farm = cell
	var seen := {}
	for i in 200:
		var crop: String = eko._field(cell)["crop"]
		for k in 3:
			eko._harvested(woman)
			check(eko.fields[cell]["crop"] == crop, "změna moc brzo")
		eko._harvested(woman)
		check(eko.fields[cell]["crop"] != crop, "po čtyřech sklizních zůstalo " + crop)
		seen[eko.fields[cell]["crop"]] = true
	check(seen.size() == 5, seen.keys())


## Lidé chodili skrz domy, ploty a skály. Teď je obejdou a vždycky dojdou.
func t_lide_obchazeji_domy_a_ploty() -> void:
	var slowest := 0
	for village in 12:
		clear_village()
		for i in 160:
			eko._add(Vector2i(randi() % eko.SIZE.x, randi() % eko.SIZE.y), ["tree", "tree", "rock", "berry", "deer"].pick_random())
		eko.things_changed(true)
		for i in 60:
			eko.placing = ["sawmill", "farm", "house", "lodge", "townhall"].pick_random()
			var cell := Vector2i(randi() % eko.SIZE.x, randi() % eko.SIZE.y)
			if eko._room_for(cell):
				eko.buildings[cell] = eko.placing
		eko.placing = ""
		eko.things_changed(true)
		for i in 40:
			var from: Vector2 = eko._on_map(Vector2(randf_range(0, eko.SIZE.x * 64), randf_range(0, eko.SIZE.y * 64)))
			var to: Vector2 = eko._on_map(Vector2(randf_range(0, eko.SIZE.x * 64), randf_range(0, eko.SIZE.y * 64)))
			if eko.ways().solid(from) or eko.ways().solid(to):
				continue
			var man: Variant = eko._add_person("worker", "Muž", from)
			man.outfit = "man"
			man.state = "walk"
			man.target = to
			var begun := Time.get_ticks_usec()
			var points: PackedVector2Array = eko.ways().path(from, to)
			slowest = maxi(slowest, Time.get_ticks_usec() - begun)
			check(points[-1] == to, "cesta nekončí v cíli")
			# Kam žádná cesta nevede (kolem dokola skály), tam se smí rovně.
			var lost: bool = points.size() == 1 and not eko.ways().clear(from, to)
			var through := 0
			var length := 0.0
			for k in 4000:
				var last: Vector2 = man.pos
				eko._update(man, 0.05)
				length += man.pos.distance_to(last)
				through += 1 if eko.ways().solid(man.pos) else 0
				if man.state == "idle":
					break
			check(man.pos == to and man.state == "idle", "nedošel: %s místo %s" % [man.pos, to])
			check(lost or through == 0, "%d kroků skrz překážku" % through)
			check(length < from.distance_to(to) * 1.6 + 500.0, "zacházka %d px místo %d" % [length, from.distance_to(to)])
			eko.people.clear()
	print("       nejdelší hledání cesty %.2f ms" % (slowest / 1000.0))


## Mezi polem a budovou nad ním nebo pod ním zůstává ulička: ke dveřím i k brance se dá vždycky dojít.
func t_ke_dverim_i_k_brance_vede_cesta() -> void:
	for i in 60:
		clear_village()
		for k in 60:
			eko.placing = ["farm", "farm", "house", "sawmill", "lodge"].pick_random()
			var cell := Vector2i(randi() % eko.SIZE.x, randi() % eko.SIZE.y)
			if eko._room_for(cell):
				eko.buildings[cell] = eko.placing
		eko.placing = ""
		eko.things_changed(true)
		var start := Vector2(20, 20)
		for cell in eko.buildings:
			var door: Vector2 = eko.center(cell) + Vector2(6, 66 if eko.buildings[cell] == "farm" else 58)
			check(not eko.ways().solid(door) and not eko._in_field(door), "%s %s: přede dveřmi je zeď nebo pole" % [eko.buildings[cell], cell])
			check(eko.ways().solid(start) or eko.ways().clear(start, door) or eko.ways().path(start, door).size() > 1, "%s %s: nevede tam cesta" % [eko.buildings[cell], cell])


## Na pole se chodí brankou vepředu, ne přes plot.
func t_na_pole_se_chodi_brankou() -> void:
	clear_village()
	var cell: Vector2i = eko.SIZE / 2
	put("farm", cell)
	var fence := Rect2(eko.center(cell) - Vector2(112, 112), Vector2(224, 160))
	for i in 40:
		eko.people.clear()
		var from: Vector2 = eko.center(cell) + Vector2.from_angle(i * TAU / 40.0) * 330.0
		var woman: Variant = eko._add_person("gatherer", "Žena", from)
		woman.outfit = "gatherer"
		eko._go_farm(woman, cell)
		for way in 2:
			var inside := fence.has_point(woman.pos)
			for k in 600:
				eko._process(0.05)
				if fence.has_point(woman.pos) != inside:
					inside = not inside
					var at: Vector2 = woman.pos - eko.center(cell)
					check(absf(at.x) <= 21.0 and at.y > 40.0, "přes plot v bodě %s" % at)
				if woman.state != "walk" and woman.pos == woman.target:
					break
			check(woman.state == ("farming" if way == 0 else "idle"), "skončila jako " + woman.state)
			# A zase ven.
			eko._let_go(woman)
			woman.state = "walk"
			woman.target = from


## Strom u kraje mapy musí spadnout dovnitř a dřevorubec nesmí odejít z mapy.
func t_strom_u_kraje_spadne_dovnitr() -> void:
	for x in [0, 1, 2, 3, 20, eko.SIZE.x - 4, eko.SIZE.x - 3, eko.SIZE.x - 2, eko.SIZE.x - 1]:
		for y in [0, 5, eko.SIZE.y - 1]:
			for from in [-1, 1]:
				clear_village()
				var tree := Vector2i(x, y)
				put("sawmill", Vector2i(clampi(x, 6, eko.SIZE.x - 7), 10))
				eko.wood = 0
				eko.things[tree] = "tree"
				eko.things_changed(true)
				var man: Variant = eko._add_person("worker", "Muž", eko._on_map(eko.center(tree) + Vector2(from * 200, 0)))
				man.outfit = "worker"
				eko._go_chop(man, tree)
				for k in 6000:
					if eko.wood == 8:
						break
					eko._process(0.05)
					check(Rect2(0, 0, eko.SIZE.x * 64, eko.SIZE.y * 64).has_point(man.pos), "mimo mapu %s" % man.pos)
					if eko._fallen.has(tree):
						var tip: float = eko.spot(tree).x + eko._fallen[tree]["dir"] * 150.0
						check(tip > 0.0 and tip < eko.SIZE.x * 64, "koruna na x=%d" % tip)
				check(eko.wood == 8, "ze stromu %s je %d dřeva" % [tree, eko.wood])


func clear_village() -> void:
	for store: Dictionary in [eko.things, eko._fallen, eko._saplings, eko.buildings, eko.sites, eko.fields, eko.training]:
		store.clear()
	eko.people.clear()
	eko.stumps.clear()
	eko.selected = null
	eko.things_changed(true)


func in_walls(text: String) -> void:
	for person in eko.people:
		check(not eko.ways().solid(person.pos), "%s%s %s, od budovy %s" % [text, person.title, person.state, person.pos - eko.center(eko.buildings.keys()[-1] if eko.sites.is_empty() else eko.sites.keys()[-1])])


## Kdo stojí tam, kde se začne stavět nebo kde stavba vznikne, uhne a nezůstane schovaný v domě.
func t_nikdo_nezustane_ve_zdi() -> void:
	for kind in ["sawmill", "farm", "house", "lodge", "townhall"]:
		for i in 12:
			clear_village()
			var cell := Vector2i(randi_range(6, eko.SIZE.x - 7), randi_range(6, eko.SIZE.y - 5))
			for k in 6:
				eko._add_person(["worker", "gatherer"].pick_random(), "", eko.center(cell) + Vector2(randf_range(-90, 90), randf_range(-60, 40))).outfit = "man"
			eko.wood = 100
			eko.buildings[Vector2i(3, 3)] = "house"
			eko.choose(kind)
			eko.ghost = cell
			eko.confirm_build()
			run_village(6)
			in_walls(kind + ": v základech stojí ")
			for person in eko.people:
				eko._go_build(person, cell)
			run_village(4)
			if eko.sites.has(cell):
				eko.sites[cell]["progress"] = 0.999
			run_village(14)
			check(eko.buildings.get(cell, "") == kind, "nedostavěno")
			in_walls(kind + ": ve zdi zůstal ")


## Dřevorubec počká, až strom dopadne, a při řezání popochází k dalšímu řezu.
func t_drevorubec_pocka_a_popochazi() -> void:
	var mill: Vector2i = eko.SIZE / 2
	for side in [-1, 1]:
		clear_village()
		put("sawmill", mill)
		var tree := mill + Vector2i(-7, 3)
		eko.things[tree] = "tree"
		eko.things_changed(true)
		var man: Variant = eko._add_person("worker", "Muž", eko.center(tree) + Vector2(side * 130, 10))
		man.outfit = "worker"
		eko._go_chop(man, tree)
		while not eko._fallen.has(tree):
			eko._process(0.05)
		var stood: Vector2 = man.pos
		check(signf(stood.x - eko.spot(tree).x) == side, "stojí na druhé straně, než ze které přišel")
		while eko._fallen[tree]["t"] < eko.FALL_TIME - 0.06:
			eko._process(0.05)
			check(man.pos == stood, "jde pod padající strom")
		while man.state != "sawing":
			eko._process(0.05)
		var first: float = man.pos.x
		while man.state == "sawing":
			eko._process(0.05)
		check(is_equal_approx((man.pos.x - first) * -side, eko.SAW_STEP * 3), "popošel o %d px" % absf(man.pos.x - first))
		check(eko._fallen[tree]["logs"] == 3)


## Verbování: domeček 10 jídla a 45 s, radnice 5 jídla a 12 s.
func t_verbovani() -> void:
	for kind in ["house", "townhall"]:
		var cell: Vector2i = eko.SIZE / 2 + Vector2i(0, -2)
		eko.buildings.clear()
		put(kind, cell)
		main.economy.food = 50
		eko.larder = 50
		eko.picked = cell
		var crowd: int = eko.people.size()
		eko.recruit("worker")
		eko.recruit("worker")
		check(eko.larder == (40 if kind == "house" else 45), "%s: zbylo %d" % [kind, eko.larder])
		check(main.economy.food == 50, "verbování vzalo jídlo z boje")
		var time := 0.0
		while eko.people.size() == crowd and time < 60.0:
			eko._process(0.05)
			time += 0.05
		check(absf(time - (45.0 if kind == "house" else 12.0)) < 0.2, "%s: přišel za %.1f s" % [kind, time])
	eko.larder = 3
	eko.recruit("worker")
	check(eko.larder == 3 and eko.training.is_empty(), "bez jídla nikdo nepřijde, ani když je ho v boji dost")


## Každý zvuk existuje, vypínač je vypne a hromada stejných se neslije.
func t_zvuky() -> void:
	var Zvuk: Script = load("res://scripts/zvuk.gd")
	check(Zvuk.node != null, "zvuky nejsou ve hře")
	for sound: String in Zvuk.NAMES:
		check(ResourceLoader.exists("res://zvuky/%s.wav" % sound) and Zvuk.node._streams.get(sound) != null, "chybí zvuk " + sound)
	for kind: String in ["wolf", "boar", "bear", "hippo", "mammoth"]:
		check(kind in Zvuk.NAMES, "zvíře bez hlasu: " + kind)
	Zvuk.played.clear()
	Zvuk.node._last.clear()
	Settings.volume_game = 0
	Zvuk.play("horn")
	check(not Zvuk.played.has("horn"), "vypnuté zvuky hrají")
	Settings.volume_game = 100
	for i in 30:
		Zvuk.play("horn")
	check(int(Zvuk.played.get("horn", 0)) == 1, "stejný zvuk naráz %d×" % int(Zvuk.played.get("horn", 0)))
	# Zvuk nesmí hýbat s náhodou hry.
	seed(5)
	var first := randi()
	seed(5)
	Zvuk.node._last.clear()
	Zvuk.play("tap")
	check(randi() == first, "zvuk změnil náhodu hry")


## Rozpočet: vlna má sílu, maso a délku podle mapy, ať v ní jde kdokoliv, a po dohrání sílí dál.
func t_rozpocet_vlny() -> void:
	var waves: Variant = main.waves
	var before: int = waves.wave
	for wave in range(1, waves.goal + 12):
		waves.wave = wave
		var queue: Array[EnemyData] = waves._endless() if wave > waves.goal else waves._regular()
		waves._retire(queue)
		var stream: Dictionary = waves._budget(queue)
		var pay := 0.0
		var force := 0.0
		for data in queue:
			pay += data.reward * float(stream["pay"])
			force += data.max_hp / (1.0 - data.armor) * data.speed * data.threat * float(stream["mult"]) if data.scales else 0.0
		check(absf(pay - waves._curve("food", wave) * waves._size()) < 0.5, "vlna %d: maso %s" % [wave, pay])
		var want: float = waves._curve("force", wave, true) * waves.growth_after(wave) * waves._size()
		check(force > want * 0.8 and force < want * 1.3, "vlna %d: síla %s místo %s" % [wave, force, want])
	waves.wave = before


## Dva lidé u jedné práce nesmí stát přesně v sobě.
func t_lide_nestoji_v_sobe() -> void:
	for i in 20:
		eko.people.clear()
		eko._fallen.clear()
		var mill: Vector2i = eko.SIZE / 2
		put("sawmill", mill)
		for k in 3:
			var man: Variant = eko._add_person("worker", "Muž", eko.center(mill) + Vector2(-20 + k * 14, 60))
			man.outfit = "worker"
			eko.selected = man
			eko.command("chop")
		var together := 0
		for k in 2500:
			eko._process(0.05)
			for a in 3:
				for b in range(a + 1, 3):
					var one: Variant = eko.people[a]
					var two: Variant = eko.people[b]
					if not one.state in eko.WALKING and not two.state in eko.WALKING and one.pos.distance_to(two.pos) < 12.0:
						together += 1
		check(together < 40, "dva v sobě po %d kroků" % together)


## Nikdo se nesmí zaseknout: s pilou a stromy dřevo pořád přibývá.
func t_nikdo_se_nezasekne() -> void:
	put("sawmill", eko.SIZE / 2)
	for i in 4:
		eko._add_person("worker", "Muž", eko.center(eko.SIZE / 2) + Vector2(i * 20, 60))
	for man in eko.people:
		eko.selected = man
		eko.command("chop")
	for minute in 10:
		var wood: int = eko.wood
		run_village(60)
		check(eko.wood > wood, "%d. minuta bez dřeva: %s" % [minute, eko.people.map(func(p: Variant) -> String: return p.state)])


## Na mapě se vybere ten, kdo je vepředu.
func t_tuknuti_vybere_toho_vepredu() -> void:
	for i in 30:
		eko.people.clear()
		var back: Variant = eko._add_person("worker", "vzadu", Vector2(600, 500))
		var front: Variant = eko._add_person("worker", "vepředu", Vector2(600 + randf_range(-10, 10), 530))
		if i % 2 == 0:
			eko.people.reverse()
		eko.selected = null
		eko.tap_at(Vector2(600, 480))
		check(eko.selected == front, "vybral se ten vzadu")
		eko.selected = null
	check(true)


# --- Uložení, menu, telefon ---

## Poškozený nebo cizí soubor nesmí hru shodit.
func t_poskozene_ulozeni_hru_neshodi() -> void:
	main._save()
	var good := FileAccess.get_file_as_string("user://hra.json")
	var tries: Array[String] = ["", "{", "[]", "null", "{\"version\":1}", "{\"version\":1,\"eko\":{}}", "{\"version\":1,\"eko\":{\"wood\":5}}",
		"{\"version\":1,\"food\":\"x\",\"placed\":[[1]],\"enemies\":[{}],\"waves\":{\"queue\":[\"nic\"]}}", good.left(good.length() / 2)]
	for text in tries:
		var file := FileAccess.open("user://hra.json", FileAccess.WRITE)
		file.store_string(text)
		file.close()
		Settings.skip_menu = false
		change_scene_to_file("res://scenes/main.tscn")
		await process_frame
		await process_frame
		main = current_scene
		check(main.hud != null and main.hud.menu_open() and main.eko.people.size() >= 1, "po načtení „%s“ hra nejede" % text.left(40))
		main.hud.hide_menu()
		main.hud.game_requested.emit(true)
		for i in 5:
			await process_frame
		check(main.eko.wood >= 0 and main.eko.visible)


## Hry z předchozích verzí (stavba u člověka, žena s kácením, pole bez plodiny).
func t_stara_ulozeni_se_nactou() -> void:
	var state: Dictionary = JSON.parse_string(JSON.stringify(eko.to_save()))
	var cell: Vector2i = eko.SIZE / 2
	state["people"] = [
		{"art": "worker", "title": "Dělník", "x": 1280, "y": 800, "state": "to_site", "tx": 1300, "ty": 800, "tree": [-1, -1], "site": [20, 14], "site_kind": "house", "farm": [-1, -1], "timer": 0, "look": 1},
		{"art": "gatherer", "title": "Sběračka", "x": 1200, "y": 800, "state": "chop", "tx": 1200, "ty": 800, "tree": [3, 3], "site": [0, 0], "farm": [-1, -1], "timer": 0, "look": 1},
		{"art": "worker", "title": "Muž", "x": 1100, "y": 800, "state": "farming", "tx": 1200, "ty": 800, "tree": [-1, -1], "site": [0, 0], "farm": [20, 12], "timer": 0, "look": 1}]
	state["buildings"] = [[20, 10, "farm"]]
	for key in ["fields", "fallen", "saplings", "sites", "training", "branches"]:
		state.erase(key)
	eko.from_save(state)
	check(eko.sites.has(Vector2i(20, 14)), "rozestavěný domeček se ztratil")
	run_village(20)
	check(eko.people.size() == 3 and not eko.people[1].state in ["chop", "sawing"] and eko.people[2].state != "farming")


## „při shození hry ať se hra pozastaví vždy a i při nahození“
func t_po_shozeni_ceka_na_pokracovat() -> void:
	for what in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT]:
		for village in [false, true]:
			main.hud.hide_menu()
			main.hud.game_requested.emit(village)
			main.notification(what)
			await process_frame
			main.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
			main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			var clock: float = eko._clock
			for i in 10:
				await process_frame
			check(paused and main.hud.pause_open() and eko._clock == clock)
			check(FileAccess.file_exists("user://hra.json"), "při shození se neuložilo")
			main.hud._pause.visible = false
			main.hud.resume_pressed.emit()
			check(not paused)


## Aktualizace se po 30 s vzdávala a četla jen kousek za snímek: na pomalém telefonu nebo připojení nedoběhla.
func t_aktualizace_zvladne_pomaly_telefon() -> void:
	var server := TCPServer.new()
	check(server.listen(8097, "127.0.0.1") == OK, "zkušební server")
	var worker := Thread.new()
	var size := 6000000
	worker.start(func() -> void:
		while not server.is_connection_available():
			OS.delay_msec(5)
		var link := server.take_connection()
		while link.get_available_bytes() == 0:
			OS.delay_msec(5)
			link.poll()
		link.put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % size).to_utf8_buffer())
		for i in 60:
			link.put_data(_hundred_kilobytes())
			OS.delay_msec(10)
		OS.delay_msec(300)
		link.disconnect_from_host())
	var updater: Updater = main.updater
	while updater.busy:
		await process_frame
	updater._url = "http://127.0.0.1:8097"
	updater.offer = {"build": 999, "name": "999", "file": "Vezar-999.pck", "sha256": "jiný"}
	var texts := {}
	updater.changed.connect(func() -> void: texts[updater.message] = true)
	var begun := Time.get_ticks_msec()
	updater.install()
	check(updater._http.timeout >= 300.0, "stahování smí trvat jen %d s" % updater._http.timeout)
	while updater.busy:
		# Pomalý telefon: 8 snímků za sekundu.
		OS.delay_msec(125)
		await process_frame
	var time := (Time.get_ticks_msec() - begun) / 1000.0
	worker.wait_to_finish()
	server.stop()
	check(time < 6.0, "6 MB trvalo %.1f s, po kouscích za snímek by to bylo 11 s" % time)
	check(texts.keys().filter(func(t: String) -> bool: return t.contains("%")).size() >= 3, "není vidět, kolik je staženo: %s" % [texts.keys()])
	check(updater.message.begins_with("Aktualizace se nepovedla") and not FileAccess.file_exists("user://aktualizace.pck"), "cizí soubor se nesmí použít: " + updater.message)


func _hundred_kilobytes() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(100000)
	return bytes


## Android 16 pošle jedno stisknutí Zpět dvakrát: hra se místo přechodu do menu zavřela.
func t_dvojite_zpet_hru_nezavre() -> void:
	for village in [false, true]:
		main.hud.hide_menu()
		main.hud.game_requested.emit(village)
		OS.delay_msec(450)
		for i in 2:
			main.hud.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			OS.delay_msec(8)
		await process_frame
		check(main.hud.menu_open(), "po Zpět není menu")
	# Nastavení otevřené nad menu: jedno stisknutí zavře jen nastavení.
	main.hud._open_settings()
	OS.delay_msec(450)
	for i in 2:
		main.hud.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check(main.hud.menu_open() and not main.hud._panel.visible, "Zpět zavře nastavení a menu zůstane")


## Opakované spuštění nesmí nechávat v paměti zbytky.
func t_pamet_neroste() -> void:
	var before := 0.0
	for i in 12:
		await open_game()
		main.waves.start_next_wave()
		for k in 60:
			await process_frame
		if i == 3:
			before = Performance.get_monitor(Performance.OBJECT_COUNT)
	var after := Performance.get_monitor(Performance.OBJECT_COUNT)
	check(after - before < 150, "objektů přibylo %d" % (after - before))
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) < 5, "ztracených uzlů %d" % Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


## Každý obrázek, na který se hra ptá, musí existovat (jinak bílý čtverec).
func t_vsechny_obrazky_existuji() -> void:
	var art: Variant = load("res://scripts/art.gd")
	for group in ["units", "enemies", "traps"]:
		for file in DirAccess.get_files_at("res://data/" + group):
			var name := file.trim_suffix(".remap").trim_suffix(".tres")
			check(art.named(name) != null, name)
			if group == "enemies":
				for suffix in ["_dead", "_skull"]:
					check(art.named(name + suffix) != null, name + suffix)
				check(art.strip(name + "_").size() >= 6, name + ": snímky běhu")
			elif group == "units":
				var vojak: Variant = load("res://scripts/vojak.gd")
				check(vojak.look(load("res://data/units/%s.tres" % name)).rest != null, name)
	for icon in ["food", "wood", "branch", "hammer", "axe", "basket", "hand", "back", "ok", "cancel"]:
		check(art.named("ico_" + icon) != null, icon)
	for kind in eko.COSTS:
		check(art.named(kind) != null, kind)
	for look in ["man", "woman", "worker", "gatherer", "builder", "builder_woman", "sawyer", "forester", "carrier"]:
		check(art.strip(look + "_w").size() == 8, look + ": chůze")
	for move in ["chop_", "hammer_", "hammer_woman_", "saw_", "dig_", "lift_", "picker_", "reaper_", "cobber_", "feeder_", "sower_", "deer_"]:
		check(art.strip(move).size() >= 8, move)
	for look in ["man", "woman", "worker", "gatherer", "builder", "builder_woman"]:
		check(art.named(look + "_ch") != null, look + ": převlékání")
