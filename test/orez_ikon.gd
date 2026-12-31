extends SceneTree
## Žádná kresba nepřijde při použití v nabídce o kus: pro každý záznam v listu.

const Art := preload("res://scripts/art.gd")
const Listy := preload("res://scripts/listy.gd")


func _init() -> void:
	var bad := 0
	var over := 0
	for file: String in Listy.MAP:
		var spot: Array = Listy.MAP[file]
		var whole := Art.whole_image(file)
		if whole.get_size() != Vector2i(spot[2], spot[3]):
			bad += 1
			print("URIZNUTO ", file, " ", whole.get_size(), " misto ", spot[2], "x", spot[3])
		if spot[4] < 0 or spot[5] < 0 or spot[4] + spot[2] > spot[6] or spot[5] + spot[3] > spot[7]:
			over += 1
	print("kreseb ", Listy.MAP.size(), ", s presahem ", over, ", uriznutych ", bad)
	quit(1 if bad > 0 else 0)
