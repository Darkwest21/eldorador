extends SceneTree
## Povodeň na Brodu: nikdy ne před první vlnou, jen každá čtvrtá.
func _init() -> void:
	var map: Node = load("res://scripts/map.gd").new()
	var bad := 0
	map.load_map("brod", 1)
	for wave in 41:
		map.flood(wave)
		if map.flooded != (wave > 0 and wave % 4 == 0):
			bad += 1
	print("POVODEN chyb ", bad)
	quit(1 if bad else 0)
