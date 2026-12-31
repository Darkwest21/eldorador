extends RefCounted
## Záznam her pro ladění obtížnosti. Zapisuje se sám do user://, takže přežije aktualizace.
## Hlavička hry a pak řádek na vlnu: co hráč udělal a v které vteřině. Nikam se sám neposílá.

const PATH := "user://hry.json"
const KEEP := 50
const LEGEND := "Záznam her Věžař. Řádek = vlna (m maso, z životy), před akcí vteřina: +stavba ^vylepšení e vývoj E vývoj řady -prodej m přesun s přeskočeno x odklizení, políčko x.y; na konci řádku !40 = nejdál doběhlé zvíře v % cesty (100 = u stanu)"

static var _data: Dictionary = {}


static func _read() -> void:
	if not _data.is_empty():
		return
	var old: Variant = null
	if FileAccess.file_exists(PATH):
		old = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	_data = old if old is Dictionary and old.has("games") and old.has("now") else {"games": [], "now": {}}


static func _write() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_data))


## Rozehraný záznam téhle mapy. Jiná mapa nebo nižší vlna znamená novou hru.
static func _game(map_id: String, variant: int, wave: int, version: int, gear: Array) -> Dictionary:
	_read()
	var key := "%s:%d" % [map_id, variant]
	var now: Dictionary = _data["now"]
	if not now.is_empty() and (now["key"] != key or wave < int(now["wave"])):
		_close()
	if _data["now"].is_empty():
		var first := "0:" if gear.is_empty() else "0: vybavení=%s" % ",".join(PackedStringArray(gear))
		_data["now"] = {"key": key, "v": version, "map": map_id, "seed": variant,
			"date": Time.get_date_string_from_system(), "wave": wave, "lives": -1, "result": "", "lines": [first]}
	return _data["now"]


static func action(map_id: String, variant: int, wave: int, version: int, gear: Array, text: String) -> void:
	var game := _game(map_id, variant, wave, version, gear)
	var lines: Array = game["lines"]
	lines[lines.size() - 1] = str(lines[lines.size() - 1]) + " " + text
	_write()


static func wave_started(map_id: String, variant: int, wave: int, version: int, gear: Array, food: int, lives: int) -> void:
	var game := _game(map_id, variant, wave, version, gear)
	game["wave"] = wave
	game["lives"] = lives
	_close_line(game)
	game["lines"].append("%d m%d z%d:" % [wave, food, lives])
	_write()


## Nejdál, kam se za téhle vlny dostalo nějaké zvíře (v % cesty).
static func far(share: int) -> void:
	_read()
	var now: Dictionary = _data["now"]
	if now.is_empty() or share <= int(now.get("far", 0)):
		return
	now["far"] = share
	_write()


static func _close_line(game: Dictionary) -> void:
	var share := int(game.get("far", 0))
	if share > 0:
		var lines: Array = game["lines"]
		lines[lines.size() - 1] = "%s !%d" % [lines[lines.size() - 1], share]
	game["far"] = 0


static func won(wave: int) -> void:
	_read()
	if not _data["now"].is_empty():
		_data["now"]["result"] = "VÝHRA ve vlně %d" % wave
		_write()


## cleared = poslední vlna, ze které už nikdo nezbyl (vlny jdou posílat dopředu).
static func lost(wave: int, cleared: int) -> void:
	_read()
	var now: Dictionary = _data["now"]
	if now.is_empty():
		return
	now["lives"] = 0
	var after: String = "" if now["result"] == "" else str(now["result"]) + ", pak "
	now["result"] = after + "prohra ve vlně %d (vyčištěno %d)" % [wave, cleared]
	_close()
	_write()


static func _text(game: Dictionary) -> String:
	var result: String = game["result"]
	if result == "":
		result = "nedohráno, vlna %d" % int(game["wave"])
	if int(game["lives"]) > 0:
		result += ", životy %d" % int(game["lives"])
	return "# v%d %s s%d %s %s\n%s" % [int(game["v"]), game["map"], int(game["seed"]), game["date"], result,
		"\n".join(PackedStringArray(game["lines"])) + (" !%d" % int(game.get("far", 0)) if int(game.get("far", 0)) > 0 else "")]


## Počítá se každá hra, ve které hráč aspoň něco udělal, i restartovaná před první vlnou.
static func _close() -> void:
	var now: Dictionary = _data["now"]
	_data["now"] = {}
	if now.is_empty():
		return
	_data["games"].append({"text": _text(now), "sent": false})
	while _data["games"].size() > KEEP:
		_data["games"].remove_at(0)


static func _running() -> bool:
	return not _data["now"].is_empty()


## Z historie: mapa -> [někdy vyhraná, nejvyšší doložená vlna].
static func results() -> Dictionary:
	_read()
	var heads: PackedStringArray = []
	for game: Dictionary in _data["games"]:
		heads.append(str(game["text"]).get_slice("\n", 0))
	if _running():
		heads.append(_text(_data["now"]).get_slice("\n", 0))
	var proven := RegEx.create_from_string("(?:VÝHRA ve vlně|vyčištěno) (\\d+)")
	var out := {}
	for head in heads:
		var id := head.get_slice(" ", 2)
		if id == "":
			continue
		var known: Array = out.get(id, [false, 0])
		known[0] = bool(known[0]) or head.contains("VÝHRA")
		for hit in proven.search_all(head):
			known[1] = maxi(int(known[1]), int(hit.get_string(1)))
		out[id] = known
	return out


## Kolik her ještě nebylo zkopírováno (i s tou rozehranou).
static func fresh() -> int:
	_read()
	var count := 1 if _running() else 0
	for game: Dictionary in _data["games"]:
		if not game["sent"]:
			count += 1
	return count


## Text do schránky: nové hry, a když žádné nejsou, všechny uložené. Vrací [text, počet].
static func export_new() -> Array:
	_read()
	var picked: Array = _data["games"].filter(func(game: Dictionary) -> bool: return not game["sent"])
	var running := _running()
	if picked.is_empty() and not running:
		picked = _data["games"]
	var texts: PackedStringArray = []
	for game: Dictionary in picked:
		texts.append(game["text"])
		game["sent"] = true
	if running:
		texts.append(_text(_data["now"]))
	_write()
	if texts.is_empty():
		return ["", 0]
	return [LEGEND + "\n" + "\n".join(texts), texts.size()]
