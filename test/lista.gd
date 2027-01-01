extends SceneTree
## Čísla v liště: pro každou jednotku, úroveň a hvězdu se vejdou mezi tlačítka a znaménka sedí.

const Sila := preload("res://scripts/sila.gd")

var bad := 0
var widest := 0.0
var count := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("CHYBA: ", what)


func _init() -> void:
	_check(Sila.change("456", "593") == "+137", "přírůstek")
	_check(Sila.change("1,6/s", "1,2/s") == "−0,4", "úbytek rychlosti")
	_check(Sila.change("−25 %", "−35 %") == "+10", "past")
	_check(Sila.change("42", "42") == "" and Sila.change("42", "") == "", "beze změny nic")
	var panel: Control = Sila.new()
	root.add_child(panel)
	for file in DirAccess.get_files_at("res://data/units"):
		if not file.ends_with(".tres"):
			continue
		var data: UnitData = load("res://data/units/" + file)
		for stars in Unit.STARS + 1:
			for level in range(1, data.max_level + 1):
				for evolving in [false, true]:
					var unit := Unit.new()
					unit.data = data
					unit.level = level
					unit.stars = stars
					panel.show_unit(unit, evolving)
					count += 1
					widest = maxf(widest, panel.custom_minimum_size.x)
					widest = maxf(widest, panel.custom_minimum_size.x)
					var plan: Dictionary = unit.plan(1000000, 999)
					if not plan["moves"].is_empty():
						panel.show_plan(unit, plan)
						widest = maxf(widest, panel.custom_minimum_size.x)
						panel.show_unit(unit, evolving)
					for group: Array in panel._groups:
						var more := Sila.change(group[1], group[2])
						_check(more == "" or more.begins_with("+") != bool(group[3]), "%s %d/%d barva neodpovídá: %s -> %s" % [file, level, stars, group[1], group[2]])
					unit.free()
	# Místo mezi tlačítky je 608; zmenšit se smí nejvýš o pětinu, jinak by to nešlo číst.
	_check(608.0 / widest >= 0.8, "moc dlouhé: %d" % widest)
	print("stavů ", count, ", nejširší ", widest, ", chyb ", bad)
	quit(1 if bad > 0 else 0)
