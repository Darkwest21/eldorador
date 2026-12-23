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


func shot(name: String) -> void:
	root.get_texture().get_image().save_png("/tmp/shot_%s.png" % name)


func _process(_delta: float) -> bool:
	frame += 1
	match frame:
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
			press("Kyj")
			click(tile(4, 4))
			check("myší se staví hned", main.units.size() == 2)
			press("Ostrý")
			click(tile(2, 2), -1)
			check("past jedním ťuknutím", main.traps.size() == 1)
			click(main.hud._gear.get_global_rect().get_center())
			check("kolečko otevře nastavení a zastaví hru", paused and main.hud._panel.visible)
		12:
			shot("nastaveni")
			press("3×")
			press("Zpět")
			check("rychlost 3× a hra běží", Engine.time_scale == 3.0 and not paused)
			press("Další vlna")
		60:
			shot("hra")
	if not done and (main.game_over or frame > 6000):
		done = true
		check("konec hry, vlna %d" % main.waves.wave, main.game_over and paused)
		print("chyb: ", fails)
		quit(1 if fails else 0)
	return false
