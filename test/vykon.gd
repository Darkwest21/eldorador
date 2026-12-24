extends SceneTree
## Měření výkonu: velká osada, velká bitva a menu. Vypíše čas snímku a počet kreslicích volání.
## godot --path . -s test/vykon.gd

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute("user://hra.json")
	DirAccess.remove_absolute("user://nastaveni.cfg")
	seed(1)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	await _measure("menu", 240, 200)
	main.hud.hide_menu()
	main.hud.game_requested.emit(true)
	_village()
	await _measure("osada", 240, 60)
	main.hud.game_requested.emit(false)
	_battle()
	await _measure("obrana", 240, 60)
	quit()


func _measure(title: String, frames: int, warm: int) -> void:
	for i in warm:
		await process_frame
	var calls := 0.0
	var cpu := _cpu()
	var start := Time.get_ticks_usec()
	var worst := 0
	var last := start
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
		calls += root.get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var total := Time.get_ticks_usec() - start
	print("%-7s snímek %6.2f ms, nejdelší %6.2f ms, procesor (hlavní vlákno) %6.2f ms, kreslicích volání %5d" % [
		title, total / 1000.0 / frames, worst / 1000.0, (_cpu() - cpu) / 1000.0 / frames, roundi(calls / frames)])


## Kolik mikrosekund už hlavní vlákno opravdu počítalo (jen Linux).
func _cpu() -> float:
	var file := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(file.get_line().get_slice(" ", 0)) / 1000.0 if file != null else 0.0


func _village() -> void:
	var eko: Node = main.eko
	var mid: Vector2i = eko.SIZE / 2
	eko.wood = 500
	var plan := {Vector2i(-6, -3): "sawmill", Vector2i(-3, -3): "house", Vector2i(0, -3): "house", Vector2i(4, -3): "townhall",
		Vector2i(-6, 2): "farm", Vector2i(-2, 2): "farm", Vector2i(2, 2): "farm", Vector2i(6, 2): "lodge"}
	for offset in plan:
		var cell: Vector2i = mid + offset
		for x in range(-1, 2):
			for y in range(-2, 2):
				eko.things.erase(cell + Vector2i(x, y))
		eko.buildings[cell] = plan[offset]
	eko.sites[mid + Vector2i(-8, 0)] = {"kind": "house", "progress": 0.4}
	eko.people.clear()
	for i in 14:
		var man: Variant = eko._add_person("worker", "Muž", eko.center(mid) + Vector2(i * 30 - 200, 60))
		eko.selected = man
		eko.command("build" if i < 3 else "chop")
	for i in 3:
		var woman: Variant = eko._add_person("gatherer", "Žena", eko.center(mid) + Vector2(i * 30, 90))
		eko._go_farm(woman, mid + [Vector2i(-6, 2), Vector2i(-2, 2), Vector2i(2, 2)][i])
	var forester: Variant = eko._add_person("forester", "Lesník", eko.center(mid) + Vector2(300, 90))
	forester.home = mid + Vector2i(6, 2)
	eko.selected = null
	eko._scroll_to(eko.VIEW / 2.0 - eko.center(mid))
	for i in 500:
		eko._process(0.05)


func _battle() -> void:
	main.economy.food = 99999
	main.lives = 99999
	main.waves.wave = 20
	var files := ["club", "axe", "spear", "sword", "knight", "stone", "bow", "crossbow", "musket", "net", "catapult", "trebuchet", "cannon", "balista", "rockets"]
	var n := 0
	for y in range(0, 9):
		for x in range(1, 19, 2):
			var cell := Vector2i(x, y)
			if not main.map.can_place_unit(cell) or n >= 34:
				continue
			main.selected = load("res://data/units/%s.tres" % files[n % files.size()])
			main._try_build(cell)
			n += 1
	main.selected = load("res://data/traps/stake.tres")
	for x in range(1, 18, 3):
		for y in 9:
			if main.map.can_place_trap(Vector2i(x, y)):
				main._try_build(Vector2i(x, y))
	main.selected = null
	var animals := ["wolf", "boar", "bear", "hippo", "mammoth"]
	for i in 45:
		var enemy: Enemy = load("res://scenes/enemy.tscn").instantiate()
		enemy.setup(load("res://data/enemies/%s.tres" % animals[i % 5]), main.map.lane_points(i % 2), 4000.0)
		main._add_enemy(enemy)
		for k in i:
			enemy._process(0.3)
