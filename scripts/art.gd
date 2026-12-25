extends RefCounted
## Obrázky podle jména. Všechny leží v jednom listu, takže se kreslí v jedné dávce
## a nic se nenačítá až uprostřed hry. List skládá nastroje/listy.py.

const SHEET: Texture2D = preload("res://art/list.png")
## Druhý list: pole a jejich zvířata (na první by se nevešly).
const SHEET2: Texture2D = preload("res://art/list2.png")
const Listy := preload("res://scripts/listy.gd")

# Musí se držet v paměti, jinak se textura po vykreslení uvolní a zůstane bílý čtverec.
static var _cache: Dictionary = {}
static var _strips: Dictionary = {}
static var _files: Dictionary = {}


## data/.../wolf.tres -> "wolf"
static func file_of(data: Resource) -> String:
	if not _files.has(data.resource_path):
		_files[data.resource_path] = data.resource_path.get_file().get_basename()
	return _files[data.resource_path]


static func of(data: Resource) -> Texture2D:
	return named(file_of(data))


## Obrázek podle jména, null = takový není.
static func named(file: String) -> Texture2D:
	if not _cache.has(file):
		_cache[file] = _cut(file)
	return _cache[file]


## Všechny snímky jednoho pohybu: jméno0, jméno1, ... Prázdné = takový pohyb není.
static func strip(prefix: String) -> Array:
	if not _strips.has(prefix):
		var frames: Array = []
		while Listy.MAP.has(prefix + str(frames.size())):
			frames.append(named(prefix + str(frames.size())))
		_strips[prefix] = frames
	return _strips[prefix]


## Který kousek listu to je (bez průhledných okrajů).
static func region(file: String) -> Rect2:
	var spot: Array = Listy.MAP[file]
	return Rect2(spot[0], spot[1], spot[2], spot[3])


static func _cut(file: String) -> Texture2D:
	if not Listy.MAP.has(file):
		return null
	var spot: Array = Listy.MAP[file]
	var part := AtlasTexture.new()
	part.atlas = SHEET2 if spot.size() > 8 else SHEET
	part.region = Rect2(spot[0], spot[1], spot[2], spot[3])
	# Okraje dopočítají původní velikost kresby, takže o ořezu nikdo jiný neví.
	part.margin = Rect2(spot[4], spot[5], spot[6] - spot[2], spot[7] - spot[3])
	return part
