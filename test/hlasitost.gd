extends SceneTree
## Výchozí hudba je 15 %. Starých 30 % se ztiší jen jednou, vlastní volba zůstane.

const Settings := preload("res://scripts/settings.gd")


func _init() -> void:
	var bad := 0
	for old in [0, 15, 29, 30, 31, 60, 100]:
		var file := ConfigFile.new()
		file.set_value("zvuk", "music", old)
		file.save(Settings.FILE)
		Settings.load_all()
		if Settings.volume_music != (15 if old == 30 else old):
			bad += 1
		Settings.volume_music = old
		Settings.save_all()
		Settings.load_all()
		if Settings.volume_music != old:
			bad += 1
	print("hlasitost, chyb: ", bad)
	quit(1 if bad > 0 else 0)
