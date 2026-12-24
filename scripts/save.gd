extends RefCounted
## Uložená rozehraná hra (bojiště i osada).

const FILE := "user://hra.json"
const VERSION := 1

static var _task: int = -1


static func write(state: Dictionary) -> void:
	_wait()
	_store(state)


## Průběžné ukládání běží stranou, ať kvůli zápisu na disk hra neškubne.
static func write_aside(state: Dictionary) -> void:
	_wait()
	_task = WorkerThreadPool.add_task(_store.bind(state))


static func _wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _store(state: Dictionary) -> void:
	state["version"] = VERSION
	# Nejdřív vedle, pak přejmenovat: vypnutí uprostřed zápisu nezničí starý soubor.
	var file := FileAccess.open(FILE + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(state))
	file.close()
	DirAccess.rename_absolute(FILE + ".tmp", FILE)


## Prázdný slovník = není co načíst.
static func read() -> Dictionary:
	_wait()
	if not FileAccess.file_exists(FILE):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(FILE)) != OK or not json.data is Dictionary:
		return {}
	var state: Dictionary = json.data
	if not state.get("version") is float or int(state["version"]) != VERSION:
		return {}
	return _clean(state)


static func delete() -> void:
	_wait()
	if FileAccess.file_exists(FILE):
		DirAccess.remove_absolute(FILE)


# --- Kontrola tvaru: poškozené položky se zahodí, hra kvůli nim nesmí spadnout. ---

const PLACED := [TYPE_FLOAT, TYPE_FLOAT, TYPE_STRING, TYPE_FLOAT]
const ENEMY := {"data": TYPE_STRING, "hp": TYPE_FLOAT, "max_hp": TYPE_FLOAT, "x": TYPE_FLOAT, "y": TYPE_FLOAT,
	"next": TYPE_FLOAT, "route": TYPE_ARRAY, "travelled": TYPE_FLOAT, "slow": TYPE_FLOAT, "slow_left": TYPE_FLOAT}
const PERSON := {"art": TYPE_STRING, "x": TYPE_FLOAT, "y": TYPE_FLOAT, "state": TYPE_STRING, "tx": TYPE_FLOAT, "ty": TYPE_FLOAT,
	"tree": TYPE_ARRAY, "site": TYPE_ARRAY, "farm": TYPE_ARRAY, "timer": TYPE_FLOAT, "look": TYPE_FLOAT}
const TILE_ROW := [TYPE_FLOAT, TYPE_FLOAT, TYPE_STRING]
## Seznamy osady: jméno -> jak vypadá řádek.
const ROWS := {"buildings": TILE_ROW, "things": TILE_ROW, "training": [TYPE_FLOAT, TYPE_FLOAT, TYPE_STRING, TYPE_FLOAT],
	"fields": [TYPE_FLOAT, TYPE_FLOAT, TYPE_STRING, TYPE_FLOAT], "sites": [TYPE_FLOAT, TYPE_FLOAT, TYPE_STRING, TYPE_FLOAT],
	"fallen": [TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT], "saplings": [TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_BOOL]}


static func _clean(state: Dictionary) -> Dictionary:
	for key in ["food", "lives"]:
		if not state.get(key) is float:
			state.erase(key)
	state["placed"] = _rows(state.get("placed"), PLACED)
	state["enemies"] = _dicts(state.get("enemies"), ENEMY).filter(func(e: Dictionary) -> bool:
		return e["route"].size() > 1 and _rows(e["route"], [TYPE_FLOAT, TYPE_FLOAT]).size() == e["route"].size())
	if not state.get("waves") is Dictionary:
		state["waves"] = {}
	state["eko"] = _clean_village(state.get("eko"))
	return state


## Bez lidí nebo mapy se začne s novou osadou.
static func _clean_village(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var village: Dictionary = value
	for key: String in ROWS:
		village[key] = _rows(village.get(key), ROWS[key])
	village["people"] = _dicts(village.get("people"), PERSON).filter(func(p: Dictionary) -> bool:
		return p["tree"].size() == 2 and p["site"].size() == 2 and p["farm"].size() == 2)
	if village["people"].is_empty() or village["things"].is_empty() or not village.get("wood") is float:
		return {}
	if not village.get("zoom") is float:
		village.erase("zoom")
	if not village.get("larder") is float:
		village.erase("larder")
	village["view"] = village["view"] if _rows([village.get("view")], [TYPE_FLOAT, TYPE_FLOAT]).size() == 1 else [0.0, 0.0]
	return village


static func _rows(value: Variant, types: Array) -> Array:
	if not value is Array:
		return []
	return value.filter(func(row: Variant) -> bool:
		if not row is Array or row.size() < types.size():
			return false
		for i in types.size():
			if typeof(row[i]) != types[i]:
				return false
		return true)


static func _dicts(value: Variant, types: Dictionary) -> Array:
	if not value is Array:
		return []
	return value.filter(func(item: Variant) -> bool:
		return item is Dictionary and types.keys().all(func(key: String) -> bool: return typeof(item.get(key)) == types[key]))
