extends SceneTree
## Zkušební hra: skutečné kliky, několik vln, obrázek a konec hry.

var main: Node
var frame := 0
var shot_done := false


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main


func click(pos: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = pos
		event.global_position = pos
		root.push_input(event, true)


func cell_pos(x: int, y: int) -> Vector2:
	return Vector2(x * 64 + 32, 72 + y * 64 + 32)


func button(text: String) -> Button:
	for node in main.find_children("*", "Button", true, false):
		if node.text.begins_with(text):
			return node
	return null


func build(name: String, x: int, y: int) -> void:
	var b := button(name)
	click(b.get_global_rect().get_center())
	click(cell_pos(x, y))
	click(b.get_global_rect().get_center())


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 5:
		main.economy.add(100)
		build("Kyj", 4, 4)
		build("Kámen", 7, 4)
		build("Ostrý", 2, 2)
		print("po stavbě: jídlo=", main.economy.food, " obsazeno=", main.map.occupied.size())
		build("Kyj", 2, 3)  # do údolí nesmí
		print("po neplatné stavbě: obsazeno=", main.map.occupied.size())
		click(button("Další vlna").get_global_rect().get_center())
		Engine.time_scale = 4.0
	if frame == 150 and not shot_done:
		shot_done = true
		root.get_texture().get_image().save_png("/tmp/gd/shot.png")
	if frame % 200 == 0:
		print("snímek ", frame, " vlna=", main.waves.wave, " jídlo=", main.economy.food, " životy=", main.lives)
	if paused or frame > 3000:
		print("konec: paused=", paused, " vlna=", main.waves.wave, " životy=", main.lives)
		return true
	return false
