extends RefCounted
## Uložená rozehraná hra (bojiště i EM).

const FILE := "user://hra.json"
const VERSION := 1


static func write(state: Dictionary) -> void:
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
	if not FileAccess.file_exists(FILE):
		return {}
	var state: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if state is Dictionary and int(state.get("version", 0)) == VERSION:
		return state
	return {}


static func delete() -> void:
	if FileAccess.file_exists(FILE):
		DirAccess.remove_absolute(FILE)
