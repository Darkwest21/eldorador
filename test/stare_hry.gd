extends SceneTree
## Hry uložené starší verzí se musí načíst beze ztrát a dál fungovat.
## godot --headless --fixed-fps 20 --path . -s test/stare_hry.gd -- /složka/s/ulozenimi

var fails := 0
var count := 0


func check(ok: bool, what: String) -> void:
	count += 1
	if not ok:
		fails += 1
		print("CHYBA ", what)


func rows(list: Array, columns: int) -> Array:
	var out: Array = list.map(func(row: Array) -> String: return JSON.stringify(row.slice(0, columns)))
	out.sort()
	return out


func _initialize() -> void:
	await process_frame
	var folder: String = OS.get_cmdline_user_args()[0]
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".json"):
			continue
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "/" + file))
		DirAccess.copy_absolute(folder + "/" + file, "user://hra.json")
		paused = false
		change_scene_to_file("res://scenes/main.tscn")
		await process_frame
		await process_frame
		var main: Node = current_scene
		var eko: Node = main.eko
		var new: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://hra.json"))
		check(main.hud.menu_open() and main.hud._new_game.visible, file + ": hra se nenačetla")
		check(new["food"] == old["food"] and new["lives"] == old["lives"], file + ": jídlo nebo životy")
		check(rows(new["placed"], 4) == rows(old["placed"], 4), file + ": jednotky a pasti")
		check(new["enemies"].size() == old["enemies"].size(), file + ": zvířata")
		check(new["waves"]["wave"] == old["waves"]["wave"] and new["waves"]["queue"] == old["waves"]["queue"], file + ": vlna")
		var a: Dictionary = old["eko"]
		var b: Dictionary = new["eko"]
		check(a["wood"] == b["wood"] and a["branches"] == b["branches"], file + ": dřevo")
		for key in ["buildings", "sites", "things", "saplings", "training"]:
			check(rows(a[key], 4) == rows(b[key], 4), "%s: osada %s" % [file, key])
		check(rows(a["fallen"], 5) == rows(b["fallen"], 5), file + ": ležící kmeny")
		check(a["people"].size() == b["people"].size(), file + ": lidé")
		for i in a["people"].size():
			var p: Dictionary = a["people"][i]
			var q: Dictionary = b["people"][i]
			check(p["art"] == q["art"] and p["state"] == q["state"] and is_equal_approx(p["x"], q["x"]) and is_equal_approx(p["y"], q["y"]),
				"%s: %s %s -> %s" % [file, p["title"], p["state"], q["state"]])
		# A hraje se dál: kdo nesl kmen, donese ho.
		var carrying: int = eko.people.filter(func(p: Variant) -> bool: return p.state in eko.WITH_LOG).size()
		var wood: int = eko.wood
		main.hud.hide_menu()
		main.hud.game_requested.emit(true)
		for i in 1200:
			eko._process(0.05)
		check(eko.wood >= wood + carrying * 2, "%s: donesené dřevo %d -> %d" % [file, wood, eko.wood])
		main.hud.game_requested.emit(false)
		for i in 60:
			await process_frame
	print("%d kontrol, chyb: %d" % [count, fails])
	quit(1 if fails > 0 else 0)
