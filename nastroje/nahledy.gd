extends SceneTree

var out := "/tmp/kul/"

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(2352, 1080))
	RenderingServer.render_loop_enabled = false
	_run()

func shot(name: String) -> void:
	for i in 3:
		await process_frame
	RenderingServer.force_draw(true)
	root.get_texture().get_image().save_png(out + name + ".png")

func wait(n: int) -> void:
	for i in n:
		await process_frame

func finger(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.pressed = down
		e.position = at
		Input.parse_input_event(e)
		await wait(3)

func tap(c: Control, what: String) -> void:
	if not c.is_visible_in_tree():
		print("!! neni videt: ", what)
		return
	await finger(root.get_final_transform() * (c.get_global_transform_with_canvas() * (c.size / 2.0)))
	await wait(20)
	state(what)

func state(what: String) -> void:
	var m = current_scene
	print("po '", what, "': osada=", m.village, " menu=", m.hud.menu_open(), " chooser=", m.hud._chooser.visible, " mapy=", m.hud._maps != null and m.hud._maps.visible, " pauza=", paused, " eko=", m.eko.visible, " boj=", m.map.visible, " started=", m._started)

func button(node: Node, text: String) -> Button:
	for b in node.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null

func on_map(cell: Vector2i) -> Vector2:
	var m = current_scene
	return root.get_final_transform() * (m.map.get_global_transform_with_canvas() * m.map.cell_center(cell))

func place_and_fight(tag: String) -> void:
	var m = current_scene
	var cell := Vector2i(-1, -1)
	for y in range(1, 8):
		for x in range(3, 16):
			if cell.x < 0 and m.map.can_place_unit(Vector2i(x, y)):
				cell = Vector2i(x, y)
	await tap(m.hud._build_buttons[0], tag + " vyber kyj")
	await finger(on_map(cell))
	await wait(10)
	await finger(on_map(cell))
	await wait(10)
	await tap(m.hud._next, tag + " vlna")
	await wait(60)
	print(tag, ": mapa=", m.map.id, " jednotek=", m.units.size(), " jidlo=", m.economy.food, " vlna=", m.waves.wave, " nepratel=", load("res://scripts/enemy.gd").all.size())
	await shot("mapa_" + tag)

func cell_of(trap: bool) -> Vector2i:
	var m = current_scene
	for y in range(1, 8):
		for x in range(3, 16):
			var c := Vector2i(x, y)
			if (m.map.can_place_trap(c) if trap else m.map.can_place_unit(c)):
				return c
	return Vector2i(-1, -1)

func hold(c: Control) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * (c.get_global_transform_with_canvas() * (c.size / 2.0))
	e.pressed = true
	Input.parse_input_event(e)
	for i in 6:
		await process_frame
	OS.delay_msec(900)
	await wait(6)

func release(c: Control) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * (c.get_global_transform_with_canvas() * (c.size / 2.0))
	e.pressed = false
	Input.parse_input_event(e)
	await wait(4)

func put(name: String, wave: int = 1) -> Node:
	var m = current_scene
	m._spawn_enemy(load("res://data/enemies/%s.tres" % name), 1.0)
	return load("res://scripts/enemy.gd").all.back()

func clear_all() -> void:
	for e in load("res://scripts/enemy.gd").all.duplicate():
		e.queue_free()
	await wait(5)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	for f in ["user://nastaveni.cfg", "user://hra.save"]:
		DirAccess.remove_absolute(f)
	change_scene_to_file("res://scenes/main.tscn")
	await wait(30)
	var m = current_scene
	await tap(m.hud._defence, "obrana")
	await wait(20)
	m = current_scene
	await tap(m.hud._map_cards["udoli"], "karta")
	await tap(button(m.hud._maps, "Hrát"), "hrat")
	await wait(10)
	m = current_scene
	for id in load("res://scripts/mapy.gd").ORDER:
		m.map.load_map(id, 0)
		await wait(20)
		await shot("mapa_" + id)
	quit()
