extends SceneTree
## Vlastnost: uloženou hru z kterékoli starší verze hra načte bez jediné chyby skriptu.
## Zkouší se všechny mapy a vlny od první po nekonečné, bez polí, která staré verze neukládaly.
## Spouštět s prázdnou domovskou složkou: přepisuje user://hra.json.

const Mapy := preload("res://scripts/mapy.gd")
const Save := preload("res://scripts/save.gd")
const Settings := preload("res://scripts/settings.gd")


class Catcher extends Logger:
	var errors: PackedStringArray = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			errors.append("%s:%d %s %s" % [file.get_file(), line, function, rationale if rationale != "" else code])


var _catcher := Catcher.new()
var _cases: Array = []
var _main: Node
var _frames := 0
var _failed := 0
var _at := 0


func _init() -> void:
	OS.add_logger(_catcher)
	for id: String in Mapy.ORDER:
		var goal: int = Mapy.MAPS[id]["goal"]
		for wave in [0, 1, 8, goal - 1, goal, goal + 1, goal + 40]:
			# Stará hra s jednou frontou i novější s více frontami, obě bez "strength" a "mult".
			for old_queue in [true, false]:
				_cases.append([id, wave, old_queue])


func _state(id: String, wave: int, old_queue: bool) -> Dictionary:
	var waves := {"wave": wave, "countdown": 5.0}
	if wave > 0:
		var stream := {"queue": ["res://data/enemies/wolf.tres"], "timer": 1.0, "wave": wave}
		if old_queue:
			waves.merge(stream)
		else:
			waves["streams"] = [stream]
	return {"food": 176, "lives": 10, "placed": [[2, 1, "res://data/units/club.tres", 1], [3, 1, "res://data/units/axe.tres", 3]],
		"enemies": [], "waves": waves, "eko": {}, "battle": {"map": id}}


func _process(_delta: float) -> bool:
	if _main == null:
		if _at >= _cases.size():
			print("načtení starých uložení: %d případů, %d selhalo" % [_cases.size(), _failed])
			quit(1 if _failed > 0 else 0)
			return true
		Settings.won = Mapy.ORDER.duplicate()
		Settings.save_all()
		Save.write(_state(_cases[_at][0], _cases[_at][1], _cases[_at][2]))
		_catcher.errors.clear()
		_frames = 0
		_main = load("res://scenes/main.tscn").instantiate()
		root.add_child(_main)
		return false
	_frames += 1
	if _frames < 4:
		return false
	var want: Array = _cases[_at]
	var good: bool = _catcher.errors.is_empty() and _main.map.id == want[0] and _main.waves.wave == want[1] and _main.waves.strength > 0.0
	if not good:
		_failed += 1
		if _failed <= 5:
			print("SELHALO ", want, " mapa=", _main.map.id, " vlna=", _main.waves.wave, " ", _catcher.errors.slice(0, 2))
	_main.free()
	_main = null
	_at += 1
	return false
