extends RefCounted
## Krajiny osady: jak vypadají, co v nich roste a žije, a generátor mapy. Každé semínko = jiná mapa.

const ORDER := ["les", "step", "prales", "savana", "polopoust", "tajga", "tundra"]
const BIOMES := {
	"les": {"name": "Les", "stars": 1, "info": "Jelen, divočák, vlk • dřevo a bobule",
		"ground": [Color(0.36, 0.56, 0.27), Color(0.5, 0.7, 0.32), Color(0.16, 0.36, 0.15)], "tuft": Color(1, 1, 1),
		"trees": ["tree", "tree", "tree2", "birch"], "dense": 0.42, "sparse": 0.015, "rivers": 1, "lakes": 2,
		"rock": "rock", "rocks": 2, "mountains": 1, "bushes": 14, "cactus": 0.0,
		"animals": [["jelen", 7], ["divocak", 4], ["vlk", 3]]},
	"step": {"name": "Step", "stars": 2, "info": "Kůň, bizon, vlk • kámen, málo dřeva",
		"ground": [Color(0.68, 0.64, 0.34), Color(0.82, 0.74, 0.42), Color(0.55, 0.54, 0.27)], "tuft": Color(1.0, 0.9, 0.55),
		"trees": ["tree", "tree2"], "dense": 0.12, "sparse": 0.004, "rivers": 1, "lakes": 1,
		"rock": "rock", "rocks": 5, "mountains": 1, "bushes": 8, "cactus": 0.0,
		"animals": [["kun", 8], ["bizon", 6], ["vlk", 4]]},
	"prales": {"name": "Prales", "stars": 3, "info": "Opice, krokodýl, tygr • hodně dřeva",
		"ground": [Color(0.22, 0.44, 0.22), Color(0.32, 0.55, 0.26), Color(0.12, 0.3, 0.17)], "tuft": Color(0.75, 1.0, 0.7),
		"trees": ["jungle", "jungle", "jungle", "palm"], "dense": 0.5, "sparse": 0.08, "rivers": 2, "lakes": 4,
		"rock": "rock", "rocks": 1, "mountains": 1, "bushes": 16, "cactus": 0.0,
		"animals": [["opice", 8], ["krokodyl", 4], ["tygr", 2]]},
	"savana": {"name": "Savana", "stars": 2, "info": "Zebra, antilopa, slon, lev • maso",
		"ground": [Color(0.75, 0.62, 0.3), Color(0.86, 0.72, 0.38), Color(0.62, 0.44, 0.25)], "tuft": Color(1.0, 0.85, 0.45),
		"trees": ["acacia", "acacia", "acacia", "baobab"], "dense": 0.1, "sparse": 0.01, "rivers": 0, "lakes": 5,
		"rock": "rock", "rocks": 2, "mountains": 0, "bushes": 8, "cactus": 0.0,
		"animals": [["zebra", 7], ["antilopa", 8], ["slon", 4], ["lev", 3]]},
	"polopoust": {"name": "Polopoušť", "stars": 3, "info": "Velbloud, gazela, had • kámen, voda vzácná",
		"ground": [Color(0.86, 0.72, 0.48), Color(0.94, 0.82, 0.58), Color(0.72, 0.52, 0.34)], "tuft": Color(0.95, 0.85, 0.55),
		"trees": ["drytree", "drytree", "palm"], "dense": 0.07, "sparse": 0.006, "rivers": 0, "lakes": 2,
		"rock": "redrock", "rocks": 7, "mountains": 0, "bushes": 6, "cactus": 0.04,
		"animals": [["velbloud", 5], ["gazela", 7], ["had", 6]]},
	"tajga": {"name": "Tajga", "stars": 2, "info": "Los, jelen, medvěd, vlk • nejvíc dřeva",
		"ground": [Color(0.33, 0.47, 0.32), Color(0.44, 0.55, 0.36), Color(0.2, 0.34, 0.25)], "tuft": Color(0.8, 0.9, 0.7),
		"trees": ["tree2", "tree2", "pine_snow", "birch"], "dense": 0.48, "sparse": 0.04, "rivers": 1, "lakes": 6,
		"rock": "rock", "rocks": 2, "mountains": 1, "bushes": 12, "cactus": 0.0,
		"animals": [["los", 5], ["jelen", 5], ["medved", 2], ["vlk", 3]]},
	"tundra": {"name": "Tundra", "stars": 3, "info": "Sob, pižmoň, lední medvěd • skoro bez dřeva",
		"ground": [Color(0.67, 0.67, 0.52), Color(0.93, 0.95, 0.96), Color(0.5, 0.5, 0.37)], "tuft": Color(0.85, 0.9, 0.65),
		"trees": ["pine_snow"], "dense": 0.07, "sparse": 0.002, "rivers": 1, "lakes": 5,
		"rock": "rock", "rocks": 5, "mountains": 3, "bushes": 8, "cactus": 0.0,
		"animals": [["sob", 10], ["pizmon", 5], ["ledni_medved", 2]]},
}


## {"things": buňka -> druh, "fords": [buňky], "camp": buňka, "animals": [[druh, buňka]]}
static func generate(biome: String, seed_: int, size: Vector2i, rivers: bool = true) -> Dictionary:
	var info: Dictionary = BIOMES[biome]
	var rng := RandomNumberGenerator.new()
	# Každá krajina má ze stejného čísla vlastní mapu i místo tábora.
	rng.seed = hash("%s:%d" % [biome, seed_])
	var things: Dictionary = {}
	var fords: Array = []
	var camp := Vector2i(rng.randi_range(12, size.x - 13), rng.randi_range(10, size.y - 11))
	var inside := func(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y
	var far := func(c: Vector2i, d: float) -> bool: return Vector2(c - camp).length() > d
	var disc := func(at: Vector2, rx: float, ry: float, kind: String) -> void:
		for y in range(int(at.y - ry) - 1, int(at.y + ry) + 2):
			for x in range(int(at.x - rx) - 1, int(at.x + rx) + 2):
				var c := Vector2i(x, y)
				if inside.call(c) and ((Vector2(c) - at) / Vector2(rx, ry)).length() <= 1.0 and far.call(c, 6.0):
					if kind == "":
						things.erase(c)
					else:
						things[c] = kind

	# Řeky od kraje ke kraji, na každé dva brody.
	for i in (info["rivers"] if rivers else 0):
		var vertical := rng.randf() < 0.5
		var length := size.y if vertical else size.x
		var path: Array = []
		for attempt in 20:
			path.clear()
			var off := (rng.randf_range(0.1, 0.3) if rng.randf() < 0.5 else rng.randf_range(0.7, 0.9)) * (size.x if vertical else size.y)
			var drift := 0.0
			for k in length:
				drift = clampf(drift * 0.85 + rng.randf_range(-0.6, 0.6), -1.4, 1.4)
				off += drift
				path.append(Vector2(off, k) if vertical else Vector2(k, off))
			if path.all(func(p: Vector2) -> bool: return p.distance_to(Vector2(camp)) > 8.0):
				break
		for p: Vector2 in path:
			disc.call(p, 1.3, 1.3, "water")
		for part: float in [0.3, 0.72]:
			var p: Vector2 = path[int(length * part) + rng.randi_range(-3, 3)]
			disc.call(p, 2.2, 2.2, "")
			fords.append(Vector2i(p.round()))
	for i in info["lakes"]:
		for attempt in 20:
			var mid := Vector2i(rng.randi_range(3, size.x - 4), rng.randi_range(3, size.y - 4))
			if far.call(mid, 11.0):
				for k in 3:
					disc.call(Vector2(mid) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-1, 1)), rng.randf_range(1.6, 3.6), rng.randf_range(1.2, 2.4), "water")
				break

	# Volné místo pro tábor.
	var clear := func(c: Vector2i) -> bool: return ((Vector2(c - camp)) / Vector2(6.0, 4.5)).length() > 1.0
	var put := func(c: Vector2i, kind: String) -> bool:
		if not inside.call(c) or things.has(c) or not clear.call(c):
			return false
		things[c] = kind
		return true
	# Hory, skály, rudy a keře ve shlucích.
	for i in info["mountains"]:
		var mid := Vector2i(rng.randi_range(4, size.x - 5), rng.randi_range(4, size.y - 5))
		if far.call(mid, 14.0):
			for k in rng.randi_range(4, 8):
				put.call(mid + Vector2i(rng.randi_range(-4, 4), rng.randi_range(-2, 2)), "mountain")
	for i in info["rocks"] + 1:
		var mid := Vector2i(rng.randi_range(3, size.x - 4), rng.randi_range(3, size.y - 4))
		var kind := "ore" if i == info["rocks"] else String(info["rock"])
		for k in rng.randi_range(5, 10):
			put.call(mid + Vector2i(rng.randi_range(-3, 3), rng.randi_range(-2, 2)), kind)
	for i in info["bushes"]:
		var mid := Vector2i(rng.randi_range(3, size.x - 4), rng.randi_range(3, size.y - 4))
		for k in 3:
			put.call(mid + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2)), "berry")

	# Stromy: hájky podle šumu, nikdy těsně vedle sebe (ať se dá projít).
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 0.075
	var lonely := func(c: Vector2i) -> bool:
		return not [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(s: Vector2i) -> bool: return things.get(c + s, "") == "tree")
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			var grove: bool = noise.get_noise_2d(x, y) > 0.08
			var roll := rng.randf()
			if roll < info["dense" if grove else "sparse"]:
				# Strom je vysoký, nesmí zakrýt skálu ani keř nad sebou.
				if lonely.call(c) and not things.get(c + Vector2i.UP, "") in ["rock", "redrock", "ore", "berry"] and not things.get(c + Vector2i(0, -2), "") in ["berry", "ore"]:
					put.call(c, "tree")
			elif rng.randf() < info["cactus"]:
				put.call(c, "cactus")

	# Lesík a keře u tábora, ať je v každé krajině z čeho začít.
	var placed := 0
	var side := -1 if camp.x > 20 else 1
	for attempt in 200:
		var c := camp + Vector2i(side * rng.randi_range(6, 10), rng.randi_range(-4, 4))
		if placed >= 7:
			break
		if lonely.call(c) and not things.has(c) and put.call(c, "tree"):
			placed += 1
	placed = 0
	for attempt in 200:
		var c := camp + Vector2i(-side * rng.randi_range(6, 9), rng.randi_range(-4, 4))
		if placed >= 4:
			break
		if inside.call(c) and things.get(c, "") != "water":
			things[c] = "berry"
			things.erase(c + Vector2i.DOWN)
			things.erase(c + Vector2i(0, 2))
			placed += 1

	# Zvířata ve stádech, dravci daleko od tábora.
	var animals: Array = []
	for group: Array in info["animals"]:
		var home := camp
		for attempt in 60:
			home = Vector2i(rng.randi_range(3, size.x - 4), rng.randi_range(3, size.y - 4))
			if far.call(home, 17.0) and things.get(home, "") != "water":
				break
		var count := 0
		for attempt in 80:
			var c := home + Vector2i(rng.randi_range(-4, 4), rng.randi_range(-3, 3))
			if count >= group[1]:
				break
			if inside.call(c) and not things.has(c):
				animals.append([group[0], c])
				count += 1
	return {"things": things, "fords": fords, "camp": camp, "animals": animals}


## Malý obrázek mapy pro výběr krajiny (3 body na pole).
static func preview(biome: String, seed_: int, size: Vector2i) -> Image:
	var info: Dictionary = BIOMES[biome]
	var map := generate(biome, seed_, size)
	var image := Image.create(size.x * 3, size.y * 3, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_ + 1
	noise.frequency = 0.03
	for y in image.get_height():
		for x in image.get_width():
			var n := noise.get_noise_2d(x, y)
			var color: Color = info["ground"][0]
			color = color.lerp(info["ground"][1 if n > 0.0 else 2], clampf(absf(n) * 2.2, 0.0, 1.0))
			image.set_pixel(x, y, color)
	var tree: Color = Color(info["ground"][2]).darkened(0.35) if biome != "tundra" else Color(0.18, 0.33, 0.27)
	var colors := {"water": Color(0.29, 0.56, 0.75), "tree": tree, "rock": Color(0.62, 0.62, 0.6), "redrock": Color(0.69, 0.42, 0.28),
		"ore": Color(0.9, 0.6, 0.25), "mountain": Color(0.45, 0.44, 0.42), "berry": Color(0.8, 0.22, 0.27), "cactus": Color(0.25, 0.5, 0.22)}
	for cell: Vector2i in map["things"]:
		var kind: String = map["things"][cell]
		var rect := Rect2i(cell * 3, Vector2i(3, 3))
		if kind == "mountain":
			rect = rect.grow(2)
		elif kind != "water" and kind != "tree":
			rect = Rect2i(cell * 3 + Vector2i.ONE, Vector2i(2, 2))
		image.fill_rect(rect, colors[kind])
	var camp: Vector2i = map["camp"] * 3
	# Stan: tmavý obrys a světlá plachta s otvorem.
	for row in 18:
		var half := int(row * 0.62) + 1
		_dot_row(image, camp + Vector2i(1 - half - 2, row - 10), half * 2 + 4, Color(0.12, 0.08, 0.04))
	for row in 14:
		var half := int(row * 0.62) + 1
		_dot_row(image, camp + Vector2i(1 - half, row - 7), half * 2, Color(1.0, 0.85, 0.45))
	for row in 6:
		_dot_row(image, camp + Vector2i(1 - row / 2 - 1, row + 1), row / 2 * 2 + 2, Color(0.35, 0.2, 0.08))
	return image


static func _dot_row(image: Image, at: Vector2i, width: int, color: Color) -> void:
	image.fill_rect(Rect2i(at, Vector2i(width, 1)), color)
