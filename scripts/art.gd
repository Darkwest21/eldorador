extends RefCounted
## Obrázky podle jména. Všechny leží v jednom listu, takže se kreslí v jedné dávce
## a nic se nenačítá až uprostřed hry. List skládá nastroje/listy.py.

const Presah := preload("res://scripts/presah.gd")
const SHEET: Texture2D = preload("res://art/list.png")
## Druhý list: pole a jejich zvířata (na první by se nevešly).
const SHEET2: Texture2D = preload("res://art/list2.png")
## Třetí list: stromy.
const SHEET3: Texture2D = preload("res://art/list3.png")
## Čtvrtý list: šaty profesí.
const SHEET4: Texture2D = preload("res://art/list4.png")
## Pátý list: zvířata z osady na bojišti a bossové.
const SHEET5: Texture2D = preload("res://art/list5.png")
## Šestý list: zvířata Brodu.
const SHEET6: Texture2D = preload("res://art/list6.png")
const Listy := preload("res://scripts/listy.gd")
## Stromy, keře a kameny, od každého jsou tři podoby.
const VARIED := ["tree", "tree2", "birch", "palm", "jungle", "acacia", "baobab", "pine_snow", "drytree",
	"rock", "redrock", "sandstone", "pebbles", "ore", "mountain", "cactus", "berry", "berry_half", "berry_empty"]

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


## Jedna ze tří podob podle místa na mapě (pořád stejná). Jiné věci nechá být.
static func varied(file: String, cell: Vector2i) -> String:
	if not file in VARIED:
		return file
	return file + ["", "_b", "_c"][posmod(hash(Vector2i(cell.y, cell.x * 3 + 1)), 3)]


## Všechny snímky jednoho pohybu: jméno0, jméno1, ... Prázdné = takový pohyb není.
static func strip(prefix: String) -> Array:
	if not _strips.has(prefix):
		var frames: Array = []
		while Listy.MAP.has(prefix + str(frames.size())):
			frames.append(named(prefix + str(frames.size())))
		_strips[prefix] = frames
	return _strips[prefix]


## Celá kresba bez prázdných okrajů, i s tím, co přesahuje rámeček. get_image textury by přesah uřízl.
static func whole_image(file: String) -> Image:
	var spot: Array = Listy.MAP[file]
	var sheet := _sheet(spot).get_image()
	if sheet.is_compressed():
		sheet.decompress()
	return sheet.get_region(Rect2i(spot[0], spot[1], spot[2], spot[3]))


## Který kousek listu to je (bez průhledných okrajů).
static func region(file: String) -> Rect2:
	var spot: Array = Listy.MAP[file]
	return Rect2(spot[0], spot[1], spot[2], spot[3])


static func _sheet(spot: Array) -> Texture2D:
	return [SHEET, SHEET2, SHEET3, SHEET4, SHEET5, SHEET6][spot[8] if spot.size() > 8 else 0]


static func _cut(file: String) -> Texture2D:
	if not Listy.MAP.has(file):
		return null
	var spot: Array = Listy.MAP[file]
	if spot[4] < -1 or spot[5] < -1 or spot[4] + spot[2] > spot[6] + 1 or spot[5] + spot[3] > spot[7] + 1:
		var wide := Presah.new()
		wide.sheet = _sheet(spot)
		wide.region = Rect2(spot[0], spot[1], spot[2], spot[3])
		wide.offset = Vector2(spot[4], spot[5])
		wide.frame = Vector2(spot[6], spot[7])
		return wide
	var part := AtlasTexture.new()
	part.atlas = _sheet(spot)
	part.region = Rect2(spot[0], spot[1], spot[2], spot[3])
	# Okraje dopočítají původní velikost kresby, takže o ořezu nikdo jiný neví.
	part.margin = Rect2(spot[4], spot[5], spot[6] - spot[2], spot[7] - spot[3])
	return part
