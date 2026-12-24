extends RefCounted
## Obrázky podle názvu datového souboru: data/.../wolf.tres -> art/wolf.svg.

# Musí se držet v paměti, jinak se textura po vykreslení uvolní a zůstane bílý čtverec.
static var _cache: Dictionary = {}


static func of(data: Resource) -> Texture2D:
	return named(data.resource_path.get_file().get_basename())


static func named(file: String) -> Texture2D:
	var path := "res://art/%s.svg" % file
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]
