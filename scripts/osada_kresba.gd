extends Node2D
## Kreslí osadu: zem, stromy ve větru, budovy, pole a lidi. Pravidla osady jsou v eko.gd.
## Nehybné věci se skládají jen při změně mapy, každý snímek se řadí jen to, co se hýbe.

const Zvuk := preload("res://scripts/zvuk.gd")
const Eko := preload("res://scripts/eko.gd")
const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")
const Zem := preload("res://scripts/zem.gd")
const Plus := preload("res://scripts/popup.gd")
const Krajiny := preload("res://scripts/krajiny.gd")
const Zvirata := preload("res://scripts/zvirata.gd")

const TILE := 64
const DARK := Color(0.17, 0.11, 0.07)
## Kolik místa kolem mapy ještě pokrývá tráva.
const EDGE := 260.0
## Kus země, po kterém se losují ozdoby (8 polí).
const CHUNK := 512.0
const BLOCK := 1024.0
## Jak dlouho se mlha rozplývá.
const CLEAR_TIME := 4.5
## Jak dlouho se rozplývá stará mlha, když přibude kus mapy.
const MIST_TIME := 8.0
const FOG_EDGE := 5
## Jak hluboko od kraje sahá bílá mlha (v polích).
const MIST_DEPTH := 4.5
## Stavba roste po šesti částech.
const PARTS := 6
const APPLE_TREES := [Vector2(31, 45), Vector2(31, 78), Vector2(53, 52), Vector2(75, 52), Vector2(97, 45), Vector2(97, 78)]
## Osm kukuřic na poli (stejná místa jako v nastroje/art_pole.py).
const CORN := [Vector2(36, 58), Vector2(57, 58), Vector2(78, 58), Vector2(99, 58), Vector2(36, 91), Vector2(57, 91), Vector2(78, 91), Vector2(99, 91)]
## Kdy nese nářadí na zádech.
const ON_BACK := ["idle", "walk", "to_tree", "to_saw", "to_site", "to_farm", "to_rock"]
## Čím stavitel mává v každé ze šesti částí stavby (muž a žena).
const WORK := {"dig": ["dig_builder_", 1.25], "saw": ["saw_builder_", 0.8], "hammer": ["hammer_", 0.95],
	"stones": ["knap_builder_", 1.3], "bind": ["bind_builder_", 1.6], "sow": ["sower_builder_", 1.7]}
const WORK_WOMAN := {"dig": ["knap_builder_woman_", 1.3], "saw": ["hammer_woman_", 0.95], "hammer": ["hammer_woman_", 0.95],
	"stones": ["knap_builder_woman_", 1.3], "bind": ["bind_builder_woman_", 1.6], "sow": ["sower_builder_woman_", 1.7]}
const PERSON := Rect2(-50.0, -80.0, 100.0, 100.0)
## Výška boků v osmi snímcích chůze (z nastroje/art.py, gait); 64 bodů kresby = 100 bodů hry.
const HIP := [34.57, 34.45, 33.71, 33.98, 34.95, 34.8, 33.83, 33.81]
const SIZES := {"rock": 70.0, "redrock": 72.0, "ore": 70.0, "mountain": 190.0, "berry": 58.0, "cactus": 96.0, "pebbles": 42.0, "stick": 56.0, "tar": 80.0, "poison": 62.0, "sandstone": 74.0}
## Šířka a výška stromů jiných krajin.
const TREE_SIZES := {"birch": 150.0, "palm": 150.0, "jungle": 170.0, "acacia": 165.0, "baobab": 170.0, "pine_snow": 120.0, "drytree": 110.0}
## Snímky ženy při sklizni a za kolik sekund se pohyb zopakuje.
const HARVEST := {"apples": ["picker_", 2.2], "wheat": ["reaper_", 1.5], "corn": ["cobber_", 2.2], "pigs": ["feeder_", 2.0], "chickens": ["sower_", 1.7], "cows": ["milker_", 2.4]}
## Krávy ve výběhu: stejně jako PIGS.
const COWS := [[48, 53, 0.72, false, "cow"], [90.5, 53, 0.72, false, "cow"], [48, 81, 0.72, false, "cow"], [90.5, 81, 0.72, false, "cow"]]
## Zvířata ve výběhu: místo v obrázku pole (mřížka 128), velikost, kouká doleva, obrázek.
const PIGS := [[72, 46, 0.55, true, "pig"], [96, 52, 0.5, true, "pig"], [55, 75, 0.6, false, "pig"], [96, 78, 0.6, true, "pig"],
	[34, 82, 0.55, false, "pig"], [60, 90, 0.36, false, "pig"], [72, 87, 0.36, true, "pig"]]
const HENS := [[68, 45, 0.5, false, "hen_white"], [94, 48, 0.5, true, "hen_black"], [72, 68, 0.55, false, "hen_brown"],
	[92, 66, 0.55, true, "hen_white"], [34, 87, 0.5, false, "hen_black"], [64, 87, 0.55, false, "hen_white"],
	[76, 62, 0.3, false, "chick"], [82, 68, 0.3, true, "chick"], [75, 75, 0.3, false, "chick"]]
## Jeden dílek obrázku pole (mřížka 128) v pixelech mapy.
const FIELD_UNIT := Vector2(1.875, 1.64)

enum {FIELD, HERD, FENCE, BUILDING, SITE, FALLEN, SAPLING, STUMP, MAN, BEAST, DEAD, HEAP, RING, PICK}

var eko: Eko

## Stromy, skály, keře a zvěř odzadu dopředu: [y, druh, místo, obrázek, velikost, pole].
var _still: Array = []
var _drawn_version: int = -1
var _still_area := Rect2()
## Hýbe se nebo mění: [y, co to je, na co ukazuje].
var _heaps: Dictionary = {}
var _moving: Array = []
var _view := Rect2()
var _smoke_in: float = 0.0
## Ptáci nad osadou: [místo, rychlost].
var _birds: Array = []
var _bird_in: float = 6.0
var _song_in: float = 2.0
var _ground: Node2D
var _floor: Node2D
var _floor_area := Rect2()
var _soil_noise: Image
var _soil_limit := 0.6
## Blok země -> [ozdoby, břeh, pěna, voda]; vzniká, až je poprvé vidět.
var _blocks: Dictionary = {}
var _shown := Rect2i()
var _full := Rect2()
var _land_version: int = -1
var _fog: Sprite2D
var _veil_key: Array = []
var _painted := 0
var _fog_wait := 0.0
var _fog_slept := 0.0
var _fog_image: Image
var _fog_texture: ImageTexture
var _mist: Sprite2D
var _top: Node2D
## Kam právě kreslí funkce pro praporky a šipky.
var _pen: CanvasItem
var _mist_image: Image
var _mist_texture: ImageTexture
## Pole, nad kterými se mlha právě rozplývá: kolik jí ještě zbývá.
var _clearing: Dictionary = {}
var _corner := Vector2i.ZERO
var _blend := 1.0


func _ready() -> void:
	# Zem se nemění: jedna síť pod vším ostatním, nová jen s novou mapou.
	_make_floor()
	_ground = Node2D.new()
	_ground.show_behind_parent = true
	_ground.draw.connect(func() -> void:
		for layer in 4:
			for y in range(_shown.position.y, _shown.end.y):
				for x in range(_shown.position.x, _shown.end.x):
					var mesh: ArrayMesh = _blocks.get(Vector2i(x, y), [null, null, null, null])[layer]
					if mesh != null:
						_ground.draw_mesh(mesh, Art.SHEET))
	add_child(_ground)
	# Nad vším leží tma neprozkoumané země a nad ní bílá mlha na konci mapy.
	# Obě jsou obrázek 1 bod na pole, vyhlazením dostanou měkké okraje.
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.018
	noise.fractal_octaves = 4
	var clouds := ImageTexture.create_from_image(noise.get_seamless_image(256, 256))
	_fog = _veil(preload("res://shaders/tma.gdshader"), clouds)
	_mist = _veil(preload("res://shaders/mlha.gdshader"), clouds)
	# Kam se posílá, je vidět i nad tmou a mlhou.
	_pen = self
	_top = Node2D.new()
	_top.draw.connect(_draw_top)
	add_child(_top)


## Podklad (tráva a hlína) kreslí shader, ozdoby na něm jsou v síti _land.
func _make_floor() -> void:
	var source := FastNoiseLite.new()
	source.seed = 11
	source.frequency = 0.0165
	source.fractal_octaves = 3
	_soil_noise = source.get_seamless_image(512, 512)
	var material_ := ShaderMaterial.new()
	material_.shader = preload("res://shaders/zem.gdshader")
	material_.set_shader_parameter("noise", ImageTexture.create_from_image(_soil_noise))
	_floor = Node2D.new()
	_floor.show_behind_parent = true
	_floor.material = material_
	_floor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_floor.draw.connect(func() -> void: _floor.draw_rect(_floor_area, Color.WHITE))
	add_child(_floor)
	# Práh hlíny tak, aby jí byla zhruba čtvrtina.
	var values: Array = []
	for i in 2000:
		values.append(_soil_value(Vector2(i * 97 % 4096, i * 61 % 5000)))
	values.sort()
	_soil_limit = values[int(values.size() * 0.76)]
	material_.set_shader_parameter("limit", _soil_limit)


func _noise_at(uv: Vector2) -> float:
	return _soil_noise.get_pixel(posmod(int(floor(uv.x * 512.0)), 512), posmod(int(floor(uv.y * 512.0)), 512)).r


## Nad _soil_limit je v tom místě hlína (stejný výpočet jako v shaderu).
func _soil_value(at: Vector2) -> float:
	return _noise_at(at / 2048.0) * 0.74 + _noise_at(Vector2(at.y, at.x) / 3100.0 + Vector2(0.37, 0.11)) * 0.26 \
		+ (_noise_at(at / 430.0) - 0.5) * 0.07


func _veil(shader: Shader, clouds: Texture2D) -> Sprite2D:
	var veil := Sprite2D.new()
	veil.centered = false
	veil.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var material_ := ShaderMaterial.new()
	material_.shader = shader
	material_.set_shader_parameter("clouds", clouds)
	veil.material = material_
	add_child(veil)
	return veil


func _process(delta: float) -> void:
	if _land_version != eko.land_version:
		_new_land()
	_update_fog(delta)
	for person in eko.people:
		_work_beats(person, delta)
	if not eko.visible:
		return
	_smoke_in -= delta
	if _smoke_in <= 0.0:
		_smoke_in = 0.8
		_chimneys()
	_fly(delta)
	_sing(delta)
	_show_land()
	_show_veils()
	queue_redraw()
	_top.queue_redraw()


## Celá obrazovka prozkoumaná a bez mlhy = obě vrstvy se vůbec nekreslí (na telefonu nejdražší).
func _show_veils() -> void:
	if _fog_image == null:
		return
	var view := eko.view_rect().grow(TILE * 2.0)
	var from := Vector2i((view.position / float(TILE)).floor())
	var to := Vector2i((view.end / float(TILE)).ceil())
	var corner := eko.ORIGIN - Vector2i(FOG_EDGE, FOG_EDGE)
	var size := _fog_image.get_size()
	var key := [from, to, _land_version, _painted, _blend >= 1.0]
	if key == _veil_key:
		return
	_veil_key = key
	var dark := false
	var misty := false
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var at := Vector2i(x, y) - corner
			if at.x < 0 or at.y < 0 or at.x >= size.x or at.y >= size.y:
				dark = true
				continue
			dark = dark or _fog_image.get_pixelv(at).a > 0.0
			misty = misty or _mist_image.get_pixelv(at).a > 0.0
	_fog.visible = dark or _blend < 1.0
	_mist.visible = misty or _blend < 1.0


func _new_land() -> void:
	_land_version = eko.land_version
	_drawn_version = -1
	_prepare_land()
	# Pět polí navíc dokola, ať tma sahá i za okraj mapy.
	var area := eko.bounds().grow(FOG_EDGE)
	var old := [_fog_texture, _mist_texture]
	var old_corner := _corner
	_corner = area.position
	_fog_image = Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	_fog_image.fill(Color(1, 1, 1, 1))
	_mist_image = Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	_mist_image.fill(Color(1, 1, 1, 0))
	# Neprozkoumaná pole už tmavá jsou, malují se jen ta odkrytá.
	var inside := eko.bounds()
	for y in range(inside.position.y, inside.end.y):
		for x in range(inside.position.x, inside.end.x):
			if eko.is_seen(Vector2i(x, y)):
				_paint_veil(Vector2i(x, y), 0.0)
	eko.seen_new.clear()
	_clearing.clear()
	_fog_texture = ImageTexture.create_from_image(_fog_image)
	_mist_texture = ImageTexture.create_from_image(_mist_image)
	_fog.texture = _fog_texture
	_mist.texture = _mist_texture
	# Po rozšíření mapy se stará mlha do nové prolne, ne aby zmizela naráz.
	# Druhé překreslení hned po rozšíření (třeba nález suroviny) nesmí prolnutí ukončit.
	var grew := eko.just_grew and old[0] != null
	eko.just_grew = false
	if grew:
		_blend = 0.0
	elif _corner != old_corner or old[0] == null or (old[0] as ImageTexture).get_size() != Vector2(area.size):
		_blend = 1.0
	for i in 2:
		var material_ := ([_fog, _mist][i] as Sprite2D).material as ShaderMaterial
		material_.set_shader_parameter("blend", _blend)
		if grew:
			material_.set_shader_parameter("before", old[i])
			material_.set_shader_parameter("before_cells", (old[i] as ImageTexture).get_size())
			material_.set_shader_parameter("shift", Vector2(_corner - old_corner))
	for veil: Sprite2D in [_fog, _mist]:
		veil.scale = Vector2(TILE, TILE)
		veil.position = Vector2(area.position * TILE)
		(veil.material as ShaderMaterial).set_shader_parameter("cells", Vector2(area.size))


## Jak hustá je na poli mlha: nejvíc u kraje, za kterým mapa může pokračovat.
func _mist_at(cell: Vector2i) -> float:
	var area := eko.bounds()
	var gap := 1000
	if eko.can_grow(Vector2i.LEFT):
		gap = mini(gap, cell.x - area.position.x)
	if eko.can_grow(Vector2i.RIGHT):
		gap = mini(gap, area.end.x - 1 - cell.x)
	if eko.can_grow(Vector2i.UP):
		gap = mini(gap, cell.y - area.position.y)
	if eko.can_grow(Vector2i.DOWN):
		gap = mini(gap, area.end.y - 1 - cell.y)
	return clampf((MIST_DEPTH - gap) / (MIST_DEPTH - 1.0), 0.0, 1.0)


## Zapíše pole do obou obrázků (dark: 1 = neprozkoumané). Krajní pole se zopakuje i za okraj,
## ať na kraji obrazovky nevznikne šedý lem.
func _paint_veil(cell: Vector2i, dark: float) -> void:
	var area := eko.bounds()
	var corner := eko.ORIGIN - Vector2i(FOG_EDGE, FOG_EDGE)
	var mist := _mist_at(cell) * (1.0 - dark)
	var across := [0]
	var down := [0]
	if cell.x == area.position.x:
		across.append(-1)
	if cell.x == area.end.x - 1:
		across.append(1)
	if cell.y == area.position.y:
		down.append(-1)
	if cell.y == area.end.y - 1:
		down.append(1)
	for dx: int in across:
		for dy: int in down:
			var at := cell + Vector2i(dx, dy) - corner
			_fog_image.set_pixel(at.x, at.y, Color(1, 1, 1, dark))
			_mist_image.set_pixel(at.x, at.y, Color(1, 1, 1, mist))


## Nově objevená pole: tma se nad nimi pomalu rozplyne.
func _update_fog(delta: float) -> void:
	if _fog_image == null:
		return
	if _blend < 1.0:
		_blend = minf(_blend + delta / MIST_TIME, 1.0)
		for veil: Sprite2D in [_fog, _mist]:
			(veil.material as ShaderMaterial).set_shader_parameter("blend", _blend)
	for cell: Vector2i in eko.seen_new:
		_clearing[cell] = 1.0
	eko.seen_new.clear()
	if _clearing.is_empty():
		return
	_fog_wait -= delta
	if _fog_wait > 0.0:
		_fog_slept += delta
		return
	_fog_wait = 0.08
	delta += _fog_slept
	_fog_slept = 0.0
	_painted += 1
	for cell: Vector2i in _clearing.keys():
		var left: float = _clearing[cell] - delta / CLEAR_TIME
		_paint_veil(cell, maxf(left, 0.0))
		if left <= 0.0:
			_clearing.erase(cell)
		else:
			_clearing[cell] = left
	_fog_texture.update(_fog_image)
	_mist_texture.update(_mist_image)


# --- Zem ---

func _prepare_land() -> void:
	var info: Dictionary = Krajiny.BIOMES[eko.biome]
	var colors: Array = info["ground"]
	var tundra: bool = eko.biome == "tundra"
	_full = Rect2(Vector2(eko.ORIGIN * TILE), Vector2(eko.SIZE * TILE)).grow(EDGE)
	# Zem se plynule mění podle šumu: ostrůvky trávy na hlíně, květnaté louky a místa s vysokou trávou.
	# Šum záleží jen na místě, takže když mapa přibude, stará zem zůstane, jak byla.
	var soil: Color = {"polopoust": Color(0.81, 0.63, 0.42), "tundra": Color(0.57, 0.5, 0.39), "savana": Color(0.7, 0.53, 0.31),
		"prales": Color(0.5, 0.39, 0.24), "tajga": Color(0.55, 0.44, 0.3)}.get(eko.biome, Color(0.71, 0.57, 0.38))
	_floor_area = _full
	var floor_material := _floor.material as ShaderMaterial
	for i in 3:
		var grass: Color = colors[i]
		if tundra and i == 1:
			grass = grass.lerp(colors[0], 0.35)
		floor_material.set_shader_parameter(["grass_main", "grass_light", "grass_dark"][i], Vector3(grass.r, grass.g, grass.b))
	floor_material.set_shader_parameter("soil", Vector3(soil.r, soil.g, soil.b))
	floor_material.set_shader_parameter("camp", eko.center(eko.camp))
	_floor.queue_redraw()
	_blocks.clear()
	_shown = Rect2i()
	_show_land()


## Které bloky jsou vidět; chybějící se postaví.
func _show_land() -> void:
	if not eko.visible:
		return
	var view := eko.view_rect().grow(220.0).intersection(_full)
	var from := Vector2i((view.position / BLOCK).floor())
	var need := Rect2i(from, Vector2i((view.end / BLOCK).ceil()) - from)
	if need == _shown:
		return
	_shown = need
	for y in range(need.position.y, need.end.y):
		for x in range(need.position.x, need.end.x):
			if not _blocks.has(Vector2i(x, y)):
				_blocks[Vector2i(x, y)] = _build_block(Vector2i(x, y))
	_ground.queue_redraw()


func _build_block(block: Vector2i) -> Array:
	var zem := Zem.new()
	var rng := RandomNumberGenerator.new()
	var info: Dictionary = Krajiny.BIOMES[eko.biome]
	var colors: Array = info["ground"]
	var full := _full
	var meadow := _noise(37, 0.0013)
	var wild := _noise(53, 0.0013)
	var soil: Color = {"polopoust": Color(0.81, 0.63, 0.42), "tundra": Color(0.57, 0.5, 0.39), "savana": Color(0.7, 0.53, 0.31),
		"prales": Color(0.5, 0.39, 0.24), "tajga": Color(0.55, 0.44, 0.3)}.get(eko.biome, Color(0.71, 0.57, 0.38))
	var camp_at := eko.center(eko.camp)
	var bare := func(at: Vector2) -> float:
		# Nad nulou je hlína, pod nulou tráva.
		return _soil_value(at) - _soil_limit
	var is_water := func(at: Vector2) -> bool: return eko.things.get(Vector2i((at / TILE).floor()), "") == "water"
	# Ozdoby nezasahují do vody ani na břeh.
	var dry := func(at: Vector2) -> bool:
		return not [Vector2.ZERO, Vector2(40, 0), Vector2(-40, 0), Vector2(0, 40), Vector2(0, -40)].any(func(s: Vector2) -> bool: return is_water.call(at + s))
	# Ozdoby se losují po kusech 8×8 polí.
	var chunks: Array = []
	var side := int(BLOCK / CHUNK)
	for y in side:
		for x in side:
			chunks.append(block * side + Vector2i(x, y))
	var spot := func(chunk: Vector2i) -> Vector2: return (Vector2(chunk) + Vector2(rng.randf(), rng.randf())) * CHUNK
	var tuft: Color = info["tuft"]
	var blade: Color = (colors[0] as Color).darkened(0.28)
	var light: Color = (colors[1] as Color).lightened(0.18)
	var flowers: int = {"les": 9, "prales": 8, "step": 6, "savana": 4, "tajga": 3, "polopoust": 1, "tundra": 2}[eko.biome]
	# Drobná stébla, trsy a zrnka na hlíně.
	for chunk: Vector2i in chunks:
		rng.seed = hash(Vector3i(chunk.x, chunk.y, 2))
		for i in 70:
			var at: Vector2 = spot.call(chunk)
			var size := rng.randf()
			if not full.has_point(at) or not dry.call(at):
				continue
			if bare.call(at) > 0.01:
				zem.put("fx_dot", at, Vector2.ONE * (2.5 + size * 4.0), soil.darkened(0.22) if i % 2 else soil.lightened(0.2))
			elif i % 3 == 0:
				zem.put("fx_tuft%d" % (i % 3), at, Vector2(12.0 + size * 8.0, 9.0 + size * 6.0), Color(tuft, 0.9), i % 2 == 0)
			else:
				zem.box(Rect2(at, Vector2(1.6, 4.0 + size * 4.0)), Color(light if i % 2 else blade, 0.6))
	for chunk: Vector2i in chunks:
		rng.seed = hash(Vector3i(chunk.x, chunk.y, 3))
		for i in (9 if eko.biome == "polopoust" else 5):
			var at: Vector2 = spot.call(chunk)
			var wide := rng.randf_range(8, 14)
			if full.has_point(at) and dry.call(at):
				zem.put("fx_pebble%d" % (i % 2), at, Vector2(wide, wide * 0.8), Color(0.9, 0.95, 0.9))
		# Květy a zvláštnosti krajiny ve shlucích, hlavně na loukách.
		for i in 14:
			var at: Vector2 = spot.call(chunk)
			var chance := rng.randf()
			var kind := rng.randi() % 3
			if chance > 0.25 + meadow.get_noise_2dv(at) * 2.5 or not full.has_point(at) or not dry.call(at) or bare.call(at) > -0.04:
				continue
			for k in flowers:
				var near := at + Vector2(rng.randf_range(-34, 34), rng.randf_range(-20, 20))
				zem.put("fx_flower%d" % kind, near, Vector2(15, 14))
			match eko.biome:
				"prales":
					if i % 2 == 0:
						zem.put("deco_fern", at, Vector2(58, 58), Color.WHITE, i % 4 == 0)
				"tajga":
					for k in 6:
						zem.put("fx_dot", at + Vector2(rng.randf_range(-26, 26), rng.randf_range(-14, 14)), Vector2(6, 5), Color(0.62, 0.26, 0.18))
				"tundra":
					zem.put("fx_soft", at, Vector2(110, 56), Color(0.96, 0.98, 1.0, 0.95))
		# Vysoká tráva a občas starý kmen s houbami.
		for i in 16:
			var at: Vector2 = spot.call(chunk)
			var chance := rng.randf()
			var size := rng.randf_range(34, 56)
			if chance > wild.get_noise_2dv(at) * 2.6 or not full.has_point(at) or not dry.call(at) or at.distance_to(camp_at) < 260.0:
				continue
			zem.put("fx_soft", at + Vector2(0, size * 0.3), Vector2(size, size * 0.4), Color(0.05, 0.1, 0.0, 0.3))
			zem.put("deco_tall", at, Vector2(size, size), tuft * light if i % 3 == 0 else tuft * blade.lightened(0.18), i % 2 == 0)
		var log_at: Vector2 = spot.call(chunk)
		if rng.randf() < 0.3 and eko.biome != "polopoust" and full.has_point(log_at) and dry.call(log_at) and log_at.distance_to(camp_at) > 320.0:
			zem.put("deco_log", log_at, Vector2(72, 72), Color.WHITE, rng.randf() < 0.5)
	var water: Array = []
	var cells := int(BLOCK / TILE)
	for y in cells:
		for x in cells:
			var cell := block * cells + Vector2i(x, y)
			if eko.things.get(cell, "") == "water":
				water.append(cell)
	var layers: Array = [zem.mesh()]
	var fords: Array = eko.fords.filter(func(f: Vector2i) -> bool: return Vector2i((Vector2(f) / cells).floor()) == block)
	layers.append_array(_shores(water, is_water, rng, fords))
	return layers


func _noise(seed_: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = frequency
	noise.fractal_octaves = 3
	return noise


## Voda: hliněný okraj, pěna (v tundře led), hladina s hlubinou; na březích kamínky a rákos, na hladině lekníny.
func _shores(water: Array, is_water: Callable, rng: RandomNumberGenerator, fords: Array) -> Array:
	var tundra: bool = eko.biome == "tundra"
	var sides := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	var sand: bool = eko.biome in ["savana", "polopoust", "step"]
	var out: Array = []
	for layer: Array in [[Vector2(140, 134), Color(0.8, 0.7, 0.45) if sand else Color(0.52, 0.41, 0.27)],
			[Vector2(116, 110), Color(0.88, 0.95, 0.98)], [Vector2(106, 100), Color(0.29, 0.56, 0.75)]]:
		var ring := Zem.new()
		for cell: Vector2i in water:
			var shift := Vector2(posmod(hash(cell), 13) - 6, posmod(hash(cell) / 13, 11) - 5)
			ring.put("bio_blob", eko.center(cell) + shift, layer[0], layer[1])
		# Poslední vrstva je hladina, na ni přijdou i podrobnosti.
		out.append(ring)
	var zem: Zem = out[2]
	for cell: Vector2i in water:
		var middle := eko.center(cell)
		rng.seed = hash(Vector3i(cell.x, cell.y, 4))
		var open: Array = sides.filter(func(s: Vector2i) -> bool: return not is_water.call(middle + Vector2(s * TILE)))
		if open.is_empty():
			zem.put("fx_soft", middle, Vector2(150, 140), Color(0.13, 0.32, 0.54, 0.75))
		if rng.randf() < 0.35:
			var at := middle + Vector2(rng.randf_range(-22, 0), rng.randf_range(-16, 16))
			zem.box(Rect2(at, Vector2(24, 3)), Color(0.75, 0.9, 0.96, 0.9))
			zem.box(Rect2(at + Vector2(8, 6), Vector2(14, 2)), Color(0.75, 0.9, 0.96, 0.6))
		if rng.randf() < 0.22:
			var at := middle + Vector2(rng.randf_range(-18, 18), rng.randf_range(-14, 14))
			if tundra:
				zem.put("fx_pebble0", at, Vector2(26, 18), Color(2.0, 2.4, 2.8))
			else:
				zem.put("deco_lily", at, Vector2(32, 32), Color.WHITE, rng.randf() < 0.5)
		for side: Vector2i in open:
			var shore := middle + Vector2(side) * 58.0 + Vector2(side.y, side.x) * rng.randf_range(-24, 24)
			var pick := rng.randf()
			if pick < 0.4:
				var wide := rng.randf_range(13, 22)
				zem.put("fx_pebble%d" % rng.randi_range(0, 1), shore, Vector2(wide, wide * 0.75), Color(1.0, 1.05, 1.0))
			elif pick < 0.62 and not tundra and side != Vector2i.DOWN:
				zem.put("deco_reed", shore + Vector2(0, -16), Vector2(58, 58), Color.WHITE, rng.randf() < 0.5)
	# Brody: kameny ve směru přechodu.
	for ford: Vector2i in fords:
		rng.seed = hash(ford)
		for i in 14:
			var at := eko.center(ford) + Vector2(rng.randf_range(-110, 110), rng.randf_range(-90, 90))
			var wide := rng.randf_range(15, 26)
			zem.put("fx_pebble%d" % (i % 2), at, Vector2(wide, wide * 0.75), Color(0.85, 0.83, 0.78))
	return out.map(func(z: Zem) -> ArrayMesh: return z.mesh())


# --- Co se děje kolem ---

## Kouř z komínů domečků, které jsou vidět.
func _chimneys() -> void:
	for cell: Vector2i in eko.buildings:
		if eko.buildings[cell] == "house" and _view.grow(100.0).has_point(eko.center(cell)):
			eko.air.burst("smoke", eko.center(cell) + Vector2(40, -114))


func _fly(delta: float) -> void:
	_bird_in -= delta
	if _bird_in <= 0.0:
		_bird_in = randf_range(16.0, 34.0)
		var way := 1.0 if randf() < 0.5 else -1.0
		var from := Vector2(_view.get_center().x - way * 760.0, _view.position.y + randf_range(90, 420))
		for i in randi_range(1, 4):
			_birds.append([from + Vector2(-way * 34.0 * i, absf(i - 1.5) * 18.0), Vector2(way * randf_range(118, 126), randf_range(-8, 8))])
	for bird in _birds:
		bird[0] += bird[1] * delta
	_birds = _birds.filter(func(bird: Array) -> bool: return absf(bird[0].x - _view.get_center().x) < 1400.0)


## Sem tam zazpívá pták.
func _sing(delta: float) -> void:
	_song_in -= delta
	if _song_in <= 0.0:
		_song_in = randf_range(4.0, 11.0)
		Zvuk.play("bird1" if randf() < 0.5 else "bird2", randf_range(-6.0, 0.0))


## Kolikátá část pohybu 0..1 a jestli právě teď došlo na okamžik "at" (dopad sekery, hod zrní).
func _beat(person: Eko.Person, period: float, at: float) -> bool:
	var now := fposmod((eko._clock + person.phase) / period, 1.0)
	var before := person.beat
	person.beat = now
	return before < at and now >= at or before > now and at <= now


func _phase(person: Eko.Person, period: float) -> float:
	return fposmod((eko._clock + person.phase) / period, 1.0)


## Třísky, piliny, zrní a listí ve chvíli, kdy se to opravdu stane.
func _work_beats(person: Eko.Person, _delta: float) -> void:
	if person.change > 0.0 or not eko.visible or not _view.grow(80.0).has_point(person.pos):
		return
	var side := Vector2(person.facing, 0)
	match person.state:
		"chop":
			if _beat(person, 0.95, 0.56):
				eko.air.burst("chips", person.pos + Vector2(44.0 * person.look, -28), 1.0, side)
				Zvuk.play("chop")
				if randf() < 0.6:
					eko.air.burst("leaves", eko.spot(person.tree) + Vector2(0, -90), 0.5)
		"building":
			if person.pos != person.target or person.job in ["", "fetch", "drop", "carry"]:
				return
			var work := _work_of(person)
			if not _beat(person, work[1], 0.56):
				return
			var tip := person.pos + Vector2(40.0 * person.look, -30)
			match person.job if not (person.job == "saw" and eko._is_woman(person)) else "hammer":
				"dig":
					eko.air.burst("dust", person.pos + Vector2(30.0 * person.look, 0), 0.6)
					Zvuk.play("rustle", -4.0)
				"saw":
					eko.air.burst("sawdust", tip, 1.0, side)
					Zvuk.play("saw")
				"stones":
					eko.air.burst("hit", person.pos + Vector2(32.0 * person.look, -6), 0.5, side)
					Zvuk.play("knap", -4.0)
				"bind":
					Zvuk.play("rustle", -10.0)
				"sow":
					eko.air.burst("grain", tip, 1.0, side)
					Zvuk.play("rustle", -8.0)
				_:
					eko.air.burst("chips", tip + Vector2(0, -8), 0.8, side)
					Zvuk.play("hammer")
		"mining", "dressing":
			if person.pos == person.target or person.state == "mining":
				if _beat(person, 0.95, 0.56):
					eko.air.burst("dust", person.pos + Vector2(40.0 * person.look, -22), 0.7)
					Zvuk.play("hammer2", -3.0)
		"carving", "crafting":
			if _inspecting(person):
				pass
			elif _binding(person):
				if _beat(person, 1.6, 0.5):
					Zvuk.play("rustle", -8.0)
			elif _beat(person, 1.3, 0.56):
				var spot := person.pos + Vector2(36.0 * person.look, -8)
				eko.air.burst("hit" if _making(person)[0] != "bow" else "chips", spot, 0.55, side)
				Zvuk.play("knap", -3.0)
		"sawing":
			if _beat(person, 0.25, 0.5) and person.pos == person.target:
				eko.air.burst("sawdust", person.pos + Vector2(34.0 * person.look, -26), 1.0, side)
				Zvuk.play("saw")
		"planting", "tending":
			if _beat(person, 1.25, 0.4):
				eko.air.burst("dust", person.pos + Vector2(28.0 * person.look, 0), 0.45)
				Zvuk.play("rustle", -6.0)
		"gather":
			if _beat(person, 1.1, 0.5):
				eko.air.burst("leaves", eko.spot(person.tree) + Vector2(0, -20), 0.3)
				Zvuk.play("rustle", -4.0)
		"farming":
			if person.pos != person.target:
				return
			var crop: String = eko._field(person.farm)["crop"]
			if not _beat(person, HARVEST[crop][1], 0.45):
				return
			var hand := person.pos + Vector2(26.0 * person.look, -34)
			Zvuk.play({"apples": "apple", "pigs": "pig", "chickens": "chicken", "cows": "cow"}.get(crop, "rustle"))
			match crop:
				"apples":
					eko.air.burst("leaves", person.pos + Vector2(18.0 * person.look, -78), 0.35)
				"wheat":
					eko.air.burst("straw", hand + Vector2(6.0 * person.look, 20), 1.0, side)
				"pigs", "chickens":
					eko.air.burst("grain", hand + Vector2(8.0 * person.look, 0), 1.0, side)


# --- Kreslení ---

## Kreslí se odzadu dopředu, ať stromy a domy správně zakrývají to za sebou.
func _draw() -> void:
	_view = eko.view_rect()
	if _drawn_version != eko.version or not _still_area.encloses(_view.grow(200.0)):
		_drawn_version = eko.version
		_still_area = _view.grow(700.0)
		_collect_still()
	_collect_moving()
	var hits := _hit_trees()
	var left := _view.position.x - 90.0
	var right := _view.end.x + 90.0
	var bottom := _view.end.y + 140.0
	var next := 0
	for i in range(_first_visible(_view.position.y - 40.0), _still.size()):
		var thing: Array = _still[i]
		if thing[0] > bottom:
			break
		while next < _moving.size() and _moving[next][0] <= thing[0]:
			_draw_moving(_moving[next])
			next += 1
		var at: Vector2 = thing[2]
		if at.x > left and at.x < right:
			_draw_still(thing, hits)
	while next < _moving.size():
		_draw_moving(_moving[next])
		next += 1
	draw_set_transform(Vector2.ZERO)
	_draw_ghost()
	_draw_marks()
	_draw_waiting()
	for popup in eko.popups:
		Plus.paint(self, popup[0], popup[2], popup[3], popup[1], 1.6)
	for bird in _birds:
		var at: Vector2 = bird[0]
		var wing := Art.named("fx_bird%d" % (int(eko._clock * 5.0 + absf(bird[1].x) * 3.0) % 2))
		Fx.soft(self, at + Vector2(20, 130), 10.0, Color(0, 0, 0, 0.2))
		draw_texture_rect(wing, Rect2(at, Vector2(28, 18)), false)


func _collect_still() -> void:
	_still.clear()
	var from := Vector2i((_still_area.position / float(TILE)).floor())
	var to := Vector2i((_still_area.end / float(TILE)).ceil())
	var cells: Array[Vector2i] = []
	if (to - from).x * (to - from).y < eko.things.size():
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				if eko.things.has(Vector2i(x, y)):
					cells.append(Vector2i(x, y))
	else:
		cells.assign(eko.things.keys())
	for cell: Vector2i in cells:
		var kind: String = eko.things[cell]
		if kind == "fallen" or kind == "sapling" or kind == "water" or not _still_area.has_point(eko.center(cell)):
			continue
		var at := eko.spot(cell)
		if kind == "tree":
			_still.append([at.y, kind, at, Art.named(_tree_file(cell)), _tree_size(cell), cell])
		else:
			var file := kind
			if kind == "berry":
				file = ["berry_empty", "berry_half", "berry"][clampi(eko.bush_left(cell), 0, 2)]
			var size: float = SIZES[kind]
			if eko.rocks.has(cell):
				# Vytěžená skála se zmenšuje.
				size *= 0.55 + 0.45 * eko.rocks[cell] / float(Eko.ROCK_STONE)
			_still.append([at.y - (30.0 if kind in Eko.LOOSE else 0.0), kind, at, Art.named(Art.varied(file, cell)), size, cell])
	_still.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## První věc, která ještě může být vidět (půlením, řada je seřazená).
func _first_visible(y: float) -> int:
	var low := 0
	var high := _still.size()
	while low < high:
		var middle := (low + high) / 2
		if _still[middle][0] < y:
			low = middle + 1
		else:
			high = middle
	return low


func _collect_moving() -> void:
	_moving.clear()
	var near := _view.grow(190.0)
	for cell: Vector2i in eko.buildings:
		var at := eko.center(cell)
		if not near.has_point(at):
			continue
		if eko.buildings[cell] == "farm":
			# Zem a zadní plot jsou pod lidmi, přední plot před nimi.
			_moving.append([at.y - 100.0, FIELD, cell])
			_moving.append([at.y - 30.0, HERD, cell])
			_moving.append([at.y + 39.0, FENCE, cell])
		else:
			_moving.append([at.y + 16.0, BUILDING, cell])
	for cell: Vector2i in eko.sites:
		# Základy leží na zemi, stavitelé stojí před nimi.
		if near.has_point(eko.center(cell)):
			_moving.append([eko.center(cell).y - 40.0, SITE, cell])
			var heap := _heap_spot(cell)
			if heap != Vector2.ZERO:
				_moving.append([heap.y, HEAP, heap])
	for cell: Vector2i in eko._fallen:
		if near.has_point(eko.center(cell)):
			_moving.append([eko.spot(cell).y, FALLEN, cell])
	for cell: Vector2i in eko._saplings:
		if near.has_point(eko.center(cell)):
			_moving.append([eko.spot(cell).y, SAPLING, cell])
	if eko.mark_left > 0.0 and eko.mark_kind == "ring" and eko.things.has(eko.mark_cell):
		# Zadní půlka kroužku jde před věc, ta ji pak překryje.
		var kind: String = eko.things[eko.mark_cell]
		_moving.append([eko.spot(eko.mark_cell).y - (30.0 if kind in Eko.LOOSE else 0.0) - 0.5, RING, null])
	var chosen: Vector2i = eko.picked
	if chosen != Eko.NONE and eko.selected == null and (eko.buildings.has(chosen) or eko.sites.has(chosen)):
		var mid := eko.center(chosen).y
		if eko.buildings.get(chosen, "") == "farm":
			_moving.append([mid + 39.5, PICK, 2])
		else:
			var base := mid - 40.0 if eko.sites.has(chosen) else mid + 16.0
			_moving.append([base - 0.5, PICK, 0])
			_moving.append([base + 0.5, PICK, 1])
	for stump in eko.stumps:
		_moving.append([eko.spot(stump[0]).y, STUMP, stump[0]])
	for person in eko.people:
		if near.has_point(person.pos) and person.born <= 1.0:
			# Kdo leze dovnitř, je před domem, i když je nohama výš.
			var depth: float = eko.center(person.home).y + 17.0 if person.state in ["entering", "leaving"] else person.pos.y + 1.0
			_moving.append([depth, MAN, person])
	for beast in eko.beasts:
		if near.has_point(beast.pos) and eko.is_seen(Vector2i((beast.pos / TILE).floor())):
			_moving.append([beast.pos.y, BEAST, beast])
	for d: Dictionary in eko.dead:
		if near.has_point(d["at"]):
			_moving.append([d["at"].y - 1.0, DEAD, d])
	_moving.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


func _draw_moving(item: Array) -> void:
	match item[1]:
		BEAST:
			_draw_beast(item[2])
		DEAD:
			_draw_dead(item[2])
		MAN:
			_draw_person(item[2])
		BUILDING:
			_draw_building(item[2])
		FIELD:
			_draw_field(item[2])
		HERD:
			_draw_herd(item[2])
		FENCE:
			draw_set_transform(Vector2.ZERO)
			draw_texture_rect(Art.named("field_front"), field_rect(eko.center(item[2])), false)
		SITE:
			_draw_site(item[2])
		RING:
			_draw_ring(true)
		PICK:
			_draw_picked(item[2])
		HEAP:
			draw_set_transform(Vector2.ZERO)
			draw_texture_rect(Art.named("heap"), Rect2(item[2] - Vector2(36, 58), Vector2(72, 72)), false)
		FALLEN:
			_draw_fallen(item[2])
		SAPLING:
			_draw_sapling(item[2])
		STUMP:
			_sprite("stump", eko.spot(item[2]) + Vector2(0, 6), 56.0)


## Obrázek postavený na zemi: at je střed spodku, tam kde věc stojí.
func _sprite(file: String, at: Vector2, size: float, mirror: float = 1.0, alpha: float = 1.0) -> void:
	draw_set_transform(at, 0.0, Vector2(mirror, 1.0))
	draw_texture_rect(Art.named(file), Rect2(-size / 2.0, -size * 0.8, size, size), false, Color(1, 1, 1, alpha))


# --- Stromy a věci na mapě ---

func _tree_file(cell: Vector2i) -> String:
	return Art.varied(_tree_kind(cell), cell)


func _tree_kind(cell: Vector2i) -> String:
	var trees: Array = Krajiny.BIOMES[eko.biome]["trees"]
	return trees[absi(hash(cell)) % trees.size()]


func _tree_size(cell: Vector2i) -> float:
	return TREE_SIZES.get(_tree_kind(cell), 150.0) + absi(hash(cell)) % 30 - 12


## Stromy, do kterých právě teď někdo sekl.
func _hit_trees() -> Dictionary:
	var hits: Dictionary = {}
	for person in eko.people:
		if person.state == "chop" and person.change <= 0.0:
			var t := _phase(person, 0.95)
			if t > 0.56 and t < 0.82:
				hits[person.tree] = (0.82 - t) / 0.26 * person.look
	return hits


## Vítr: strom se kloní podle místa na mapě, takže poryvy procházejí lesem.
func _wind(at: Vector2, clock: float) -> float:
	return (sin(clock * 1.25 + at.x * 0.011 + at.y * 0.007) + 0.5 * sin(clock * 2.7 + at.x * 0.03)) * (0.013 + 0.009 * sin(clock * 0.31 + at.x * 0.002))


func _draw_still(thing: Array, hits: Dictionary) -> void:
	var at: Vector2 = thing[2]
	var size: float = thing[4]
	var texture: Texture2D = thing[3]
	var lean := 0.0
	if thing[1] == "tree":
		# Kaktus a baobab se ve větru nehýbou tolik.
		lean = _wind(at, eko._clock) * (0.25 if _tree_kind(thing[5]) in ["baobab", "drytree"] else 1.0)
		if hits.has(thing[5]):
			lean -= sin(eko._clock * 55.0) * 0.035 * float(hits[thing[5]])
		draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(lean, 1), at))
	else:
		draw_set_transform(at)
	draw_texture_rect(texture, Rect2(-size / 2.0, -size * 0.8, size, size), false)


## Zvíře: tři snímky z boku (stojí, dva kroky); v klidu se lehce nadechuje, v boji se cuká.
func _draw_beast(beast: Zvirata.Beast) -> void:
	var size: float = Zvirata.SIZE[beast.kind]
	var frame := 0
	var squash := Vector2.ONE
	var at := beast.pos
	var clock := eko._clock + beast.phase
	if beast.state == "held":
		at += Vector2(sin(clock * 31.0) * 4.0, -absf(sin(clock * 13.0)) * 5.0)
		frame = 1 + int(clock * 8.0) % 2
	elif beast.moving:
		var fast := 7.0 if beast.state in ["flee", "attack"] else 3.5
		frame = 1 + int(clock * fast) % 2
		at.y -= absf(sin(clock * fast * PI)) * 3.0
	else:
		squash.y = 1.0 + sin(clock * 2.0) * 0.015
	if beast.bite > 0.0:
		# Vrhá se na oběť a cuká s ní.
		at += (beast.bite_at - beast.pos).limit_length(30.0) * absf(sin(beast.bite * 9.0))
		at.y -= absf(sin(beast.bite * 9.0)) * 8.0
		frame = 1 + int(clock * 9.0) % 2
	Fx.soft(self, at + Vector2(0, 4), size * 0.28, Color(0, 0, 0, 0.25))
	draw_set_transform(at, 0.0, Vector2(beast.look * squash.x, squash.y))
	draw_texture_rect(Art.named("an_%s_%d" % [beast.kind, frame]), Rect2(-size / 2.0, -size * 0.8, size, size), false)
	draw_set_transform(Vector2.ZERO)
	if beast.state == "attack":
		_sign(at + Vector2(0, -size * 0.75), "!", Color(1.0, 0.35, 0.25))


## Louže krve, padající tělo a po chvíli lebka.
func _draw_dead(d: Dictionary) -> void:
	var t: float = d["t"]
	var at: Vector2 = d["at"]
	var is_beast: bool = d["beast"]
	var look: float = d["look"] if d["look"] != 0.0 else 1.0
	var fade := clampf((Eko.DEAD_TIME - t) / 5.0, 0.0, 1.0)
	var pool := clampf((t - 0.3) / 2.5, 0.0, 1.0)
	if pool > 0.0:
		var wide: float = (Zvirata.SIZE[d["art"]] * 0.34 if is_beast else 28.0) * (0.4 + 0.6 * pool)
		var red := Color(0.45, 0.02, 0.02, 0.75 * fade)
		draw_set_transform(at + Vector2(0, 4), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, wide, red)
		for i in 6:
			var way := Vector2.from_angle(i * 1.1 + at.x)
			draw_circle(way * wide * (0.9 + 0.25 * (i % 3)), wide * (0.16 + 0.06 * (i % 2)), red)
	var bones := clampf((t - 3.0) / 1.0, 0.0, 1.0)
	if bones < 1.0:
		var fall := ease(clampf((t - Eko.STRUGGLE) / 0.35, 0.0, 1.0), 2.0)
		var shake := sin(t * 38.0) * 3.5 if t < Eko.STRUGGLE else 0.0
		var hurt := 0.4 if t < Eko.STRUGGLE and fmod(t, 0.3) < 0.15 else 0.0
		var tint := Color(1.0 - 0.15 * fall, 1.0 - hurt - 0.3 * fall, 1.0 - hurt - 0.3 * fall, 1.0 - bones)
		if is_beast:
			var size: float = Zvirata.SIZE[d["art"]]
			draw_set_transform(at + Vector2(shake, fall * 6.0), fall * 0.16 * look, Vector2(look * (1.0 + 0.06 * fall), 1.0 - 0.45 * fall))
			draw_texture_rect(Art.named("an_%s_0" % d["art"]), Rect2(-size / 2.0, -size * 0.8, size, size), false, tint)
		else:
			# Člověk se skácí naznak.
			draw_set_transform(at + Vector2(shake, -fall * 8.0), -fall * PI * 0.47 * look, Vector2(look, 1.0))
			draw_texture_rect(Art.named(d["art"]), PERSON, false, tint)
	if bones > 0.0:
		var skull := "skull_man"
		var wide := 36.0
		if is_beast:
			skull = "skull_horns" if d["art"] in ["bizon", "jelen", "los", "sob", "pizmon", "antilopa", "gazela"] else "skull_beast"
			wide = clampf(Zvirata.SIZE[d["art"]] * 0.62, 40.0, 88.0)
		draw_set_transform(at)
		draw_texture_rect(Art.named(skull), Rect2(-wide / 2.0, -wide * 0.72, wide, wide), false, Color(1, 1, 1, bones * fade))
	draw_set_transform(Vector2.ZERO)


## Kruh kolem vybrané budovy: zadní půlku zakryje budova.
func _draw_picked(half: int) -> void:
	var cell: Vector2i = eko.picked
	var kind: String = eko.buildings.get(cell, eko.sites.get(cell, {}).get("kind", ""))
	var wide := 140.0 if kind == "farm" else 112.0 if kind == "townhall" else 70.0 if kind == "tent" else 92.0
	draw_set_transform(eko.center(cell) + Vector2(0, 2.0 if kind == "farm" else 20.0), 0.0, Vector2(1.0, 0.55 if kind == "farm" else 0.34))
	var from := PI if half == 0 else 0.0
	var span := TAU if half == 2 else PI
	draw_arc(Vector2.ZERO, wide, from, from + span, 48, Color(0.1, 0.07, 0.05), 11.0, true)
	draw_arc(Vector2.ZERO, wide, from, from + span, 48, Color(1, 0.85, 0.3), 6.0, true)
	draw_set_transform(Vector2.ZERO)


## Odpočet všude, kde se na něco čeká: malé kolečko na střeše budovy.
func _draw_waiting() -> void:
	draw_set_transform(Vector2.ZERO)
	for cell: Vector2i in eko.training:
		var total: float = Eko.RECRUIT[eko.buildings[cell]]["time"]
		_wait_ring(cell, float(eko.training[cell]["left"]), total)
	for cell: Vector2i in eko.carving:
		if eko.buildings.get(cell, "") == "carver" and not eko.carving[cell]["queue"].is_empty():
			_wait_ring(cell, float(eko.carving[cell]["left"]), Eko.CARVE_TIME)
	for cell: Vector2i in eko.milling:
		_wait_ring(cell, float(eko.milling[cell]), Eko.MILL_TIME)
	if not eko.research.is_empty():
		for cell: Vector2i in eko.buildings:
			if eko.buildings[cell] == "library":
				_wait_ring(cell, float(eko.research["left"]), float(Eko.RESEARCH[eko.research["what"]]["time"]))
				break


func _wait_ring(cell: Vector2i, left: float, total: float) -> void:
	var up := -138.0 if eko.buildings.get(cell, "") == "townhall" else -84.0
	var at := eko.center(cell) + Vector2(0, up)
	var done := clampf(1.0 - left / total, 0.0, 1.0)
	Fx.dot(self, at, 17.0, Color(0.12, 0.09, 0.05, 0.6))
	draw_arc(at, 15.0, -PI / 2.0, -PI / 2.0 + TAU * done, 32, Color(1.0, 0.82, 0.35, 0.92), 4.0, true)
	draw_string(ThemeDB.fallback_font, at + Vector2(-20, 5.5), str(ceili(left)), HORIZONTAL_ALIGNMENT_CENTER, 40, 15, Color(1.0, 0.97, 0.9))


func _sign(at: Vector2, text: String, color: Color) -> void:
	draw_string_outline(ThemeDB.fallback_font, at + Vector2(-60, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 26, 8, DARK)
	draw_string(ThemeDB.fallback_font, at + Vector2(-60, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 26, color)


func _draw_sapling(cell: Vector2i) -> void:
	var grow: float = eko._saplings[cell]["grow"]
	var at := eko.spot(cell)
	var size := 44.0 + grow * 70.0 if grow < 0.6 else _tree_size(cell) * (0.35 + 0.65 * grow)
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(_wind(at, eko._clock) * 1.6, 1), at))
	draw_texture_rect(Art.named("sapling_" + _tree_kind(cell) if grow < 0.6 else _tree_file(cell)), Rect2(-size / 2.0, -size * 0.8, size, size), false)


## Padající strom, pak ležící kmen s řezy a nakonec čtyři kmeny a větve.
func _draw_fallen(cell: Vector2i) -> void:
	var data: Dictionary = eko._fallen[cell]
	var dir: float = data["dir"]
	var at := eko.spot(cell)
	var foot := at + Vector2(0, 6)
	if data["loose"]:
		for i in int(data["logs"]):
			_sprite("log", foot + Vector2((i % 2) * 16.0 - 6.0, 12.0 - i * 8.0), 72.0)
		return
	_sprite("stump", foot, 56.0)
	var age: float = data["t"] - Eko.FALL_TIME
	if data["logs"] < 0:
		# Zrychluje, dopadne, trochu odskočí a pak leží tentýž strom.
		var size := _tree_size(cell)
		var fall := pow(minf(data["t"] / Eko.FALL_TIME, 1.0), 2.4)
		if age > 0.0:
			fall -= 0.05 * sin(minf(age / 0.3, 1.0) * PI)
		# Sjede z pařezu a na zemi se koruna trochu slehne.
		draw_set_transform(at + Vector2(0, size * 0.1).lerp(Vector2(dir * 15.0, 2.0), fall), dir * PI / 2.0 * fall, Vector2(lerpf(1.0, 0.68, fall), 1.0))
		draw_texture_rect(Art.named(_tree_file(cell) + "_down"), Rect2(-size / 2.0, -size * 0.9, size, size), false)
		if age >= 0.0:
			_draw_cuts(at + Vector2(dir * 15.0, 2.0), dir, data["cut"])
	if data["logs"] < 0:
		return
	_sprite("branches", foot + Vector2(dir * 140.0, 4), 70.0)
	var places := [Vector2(34, -8), Vector2(92, -8), Vector2(34, 16), Vector2(92, 16)]
	for i in int(data["logs"]):
		_sprite("log", foot + Vector2(places[i].x * dir, places[i].y), 72.0)


## Řezy, které přibývají, jak pila postupuje kmenem.
func _draw_cuts(at: Vector2, dir: float, cut: float) -> void:
	draw_set_transform(at)
	for i in [1, 2, 3, 4]:
		# Každý řez jde postupně shora dolů.
		var depth := clampf(cut * 4.0 - (i - 1), 0.0, 1.0)
		if depth > 0.0:
			var x: float = dir * (10.0 + 14.0 * i)
			Fx.box(self, Rect2(x - 2.0, -7.0, 4.0, 14.0 * depth), DARK)
			Fx.box(self, Rect2(x + 1.0, -6.0, 2.0, 12.0 * depth), Color(0.93, 0.8, 0.55))


# --- Budovy ---

func _draw_building(cell: Vector2i) -> void:
	var kind: String = eko.buildings[cell]
	var at := eko.center(cell)
	var size := 270.0 if kind == "townhall" else 150.0 if kind == "tent" else 190.0
	var scale := Vector2.ONE
	if eko.fresh.has(cell):
		# Hotová budova dosedne a trochu se zhoupne.
		var t: float = eko.fresh[cell]
		var bounce := sin(t * 16.0) * exp(-t * 5.0) * 0.09
		scale = Vector2(1.0 - bounce, 1.0 + bounce)
	draw_set_transform(at + Vector2(0, size * 0.12), 0.0, scale)
	draw_texture_rect(Art.named(kind), Rect2(-size / 2.0, -size * 0.92, size, size), false)
	if kind == "house" and eko.hiding(cell, true) > 0:
		_draw_inside(at)
	if kind in ["quarry", "mine"]:
		_draw_quarry(cell)
	elif kind == "carver":
		_draw_shop(cell)
	if eko.shore_due.has(cell) and eko.wood < Eko.SHORE_WOOD:
		_draw_shore(cell)
	if eko.parties.has(cell):
		_draw_party(cell)
	if eko.milling.has(cell):
		# Na pile se řeže donesený kmen; postupně ho ubývá.
		var rest := clampf(float(eko.milling[cell]) / Eko.MILL_TIME, 0.0, 1.0)
		_sprite("log", at + Eko.DROP_PILE + Vector2(0, 14), 72.0 * (0.4 + 0.6 * rest))
		var blade := at + Vector2(-17.8, -24.3)
		draw_set_transform(blade, eko._clock * 16.0)
		draw_texture_rect(Art.named("fx_blade"), Rect2(-22, -22, 44, 44), false)
		if int(eko._clock * 9.0) != int((eko._clock - get_process_delta_time()) * 9.0):
			eko.air.burst("sawdust", blade + Vector2(0, 16), 1.0, Vector2.LEFT)


## Nenápadně: v domečku někdo je, když se svítí v oknech a kouří z komína.
func _draw_inside(at: Vector2) -> void:
	draw_set_transform(Vector2.ZERO)
	var glow := 0.55 + 0.12 * sin(eko._clock * 3.0 + at.x)
	for x: float in [-43.0, 43.0]:
		var window := at + Vector2(x, -20)
		Fx.soft(self, window, 17.0, Color(1.0, 0.78, 0.3, glow * 0.55))
		Fx.box(self, Rect2(window - Vector2(8, 8), Vector2(16, 16)), Color(1.0, 0.82, 0.38, glow))
	for i in 3:
		var t := fmod(eko._clock * 0.35 + i / 3.0, 1.0)
		Fx.soft(self, at + Vector2(40 + sin(t * 5.0) * 5.0, -112 - t * 46.0), 5.0 + t * 9.0, Color(0.85, 0.85, 0.82, (1.0 - t) * 0.5))


## Hromady u kamenolomu: vlevo surový kámen, vpravo opracované kvádry (společná zásoba, u prvního lomu).
func _draw_quarry(cell: Vector2i) -> void:
	draw_set_transform(Vector2.ZERO)
	var at := eko.center(cell)
	for i in mini(eko.raw.get(cell, 0), 9):
		var spot := at + Vector2(-112 + (i % 3) * 17 + (i / 3) * 8, 34 - (i / 3) * 12)
		draw_texture_rect(Art.named("stoneraw"), Rect2(spot, Vector2(26, 26)), false)
	for other: Vector2i in eko.buildings:
		if eko._is_quarry(other):
			if other != cell:
				return
			break
	for i in mini(eko.stone, 12):
		var spot := at + Vector2(62 + (i % 4) * 17, 34 - (i / 4) * 13)
		draw_texture_rect(Art.named("stoneblock"), Rect2(spot, Vector2(26, 26)), false)


## Nad dolem, který čeká na výztuhy, visí cedulka s dřevem.
func _draw_shore(cell: Vector2i) -> void:
	draw_set_transform(Vector2.ZERO)
	var at := eko.center(cell) + Vector2(0, -128 - absf(sin(eko._clock * 3.0)) * 6.0)
	Fx.dot(self, at, 26.0, Color(0.55, 0.14, 0.1, 0.95))
	draw_texture_rect(Art.named("ico_wood"), Rect2(at - Vector2(20, 20), Vector2(40, 40)), false)


## Skládek u řezbáře: co je hotové a kolik.
func _draw_shop(cell: Vector2i) -> void:
	draw_set_transform(Vector2.ZERO)
	# Odložené prosté nářadí; při rozebírání se rozpadá.
	for item: Dictionary in eko.scrap:
		if item["cell"] != cell:
			continue
		var man := eko._worker_at(cell)
		var left := 1.0
		if man != null and man.state == "dismantling" and item == eko.scrap.filter(func(s: Dictionary) -> bool: return s["cell"] == cell).front():
			left = 1.0 - _done(man, Eko.DISMANTLE_TIME) * 0.7
		var lie: Vector2 = item["pos"]
		Fx.soft(self, lie + Vector2(0, 4), 18.0 * left, Color(0, 0, 0, 0.25))
		draw_set_transform(lie, 1.3)
		draw_texture_rect(Art.named("ico_" + item["tool"]), Rect2(-20 * left, -20 * left, 40 * left, 40 * left), false, Color(0.75, 0.65, 0.52))
		draw_set_transform(Vector2.ZERO)
	var at := eko.center(cell) + Vector2(80, -34)
	var row := 0
	for tool: String in Eko.CARVE:
		var count: int = eko.stock.get(tool, 0)
		if count <= 0:
			continue
		var spot := at + Vector2(0, row * 27)
		if row == 0:
			# Stojan, na kterém police drží.
			var ground := eko.center(cell).y + 24.0
			Fx.soft(self, Vector2(spot.x + 26, ground), 30.0, Color(0, 0, 0, 0.25))
			for x: float in [spot.x + 4.0, spot.x + 48.0]:
				draw_line(Vector2(x, spot.y + 4), Vector2(x, ground), DARK, 7.0)
				draw_line(Vector2(x, spot.y + 4), Vector2(x, ground), Color(0.55, 0.36, 0.2), 3.5)
		Fx.box(self, Rect2(spot, Vector2(52, 25)), Color(0.45, 0.3, 0.17))
		Fx.frame(self, Rect2(spot, Vector2(52, 25)), DARK, 2.0)
		draw_texture_rect(Art.named("ico_" + tool), Rect2(spot + Vector2(1, 0), Vector2(25, 25)), false)
		draw_string(ThemeDB.fallback_font, spot + Vector2(28, 19), str(count), HORIZONTAL_ALIGNMENT_LEFT, 24, 18)
		row += 1


## Dostavěno: u domu prach, jiskry a rozsvícená okna s kouřem, u farmy vlna růstu, strašák a ptáci.
func _draw_party(cell: Vector2i) -> void:
	draw_set_transform(Vector2.ZERO)
	var t: float = eko.parties[cell]["t"]
	var at := eko.center(cell)
	var fade := clampf((Eko.PARTY - t) / 1.0, 0.0, 1.0)
	if eko.buildings[cell] == "farm":
		var wave := t / 1.4
		if wave < 1.0:
			for i in 7:
				_star(at + Vector2(-112 + wave * 224, -96 + i * 22), 9.0, 1.0)
		if t > 1.0:
			draw_texture_rect(Art.named("scarecrow"), Rect2(at + Vector2(-40, -92 + maxf(1.4 - t, 0.0) * 60.0), Vector2(80, 80)), false, Color(1, 1, 1, fade))
			var away := t - 1.6
			for i in 5:
				var fly := at + Vector2(-70 + i * 34 + away * (i - 2) * 70.0, -46 - maxf(away, 0.0) * (90 + i * 14))
				var wing := Art.named("fx_bird%d" % (int(eko._clock * 8.0 + i) % 2))
				draw_texture_rect(wing, Rect2(fly, Vector2(24, 16)), false, Color(1, 1, 1, fade))
	else:
		# Teplé světlo z oken a dveří.
		Fx.soft(self, at + Vector2(0, -28), 74.0, Color(1.0, 0.8, 0.3, 0.45 * fade * (0.85 + 0.15 * sin(t * 9.0))))
		if t < 1.2:
			for i in 8:
				var side := -1.0 if i % 2 == 0 else 1.0
				Fx.soft(self, at + Vector2(side * (40 + t * 60 + i * 5), 20 - (i % 3) * 8), 16.0 + t * 10.0, Color(0.85, 0.76, 0.56, 0.8 * (1.2 - t)))
	for i in 9:
		var around := at + Vector2(cos(i * 2.4) * (60 + i * 6), -50 + sin(i * 1.7) * 58 - t * 8.0)
		var glint := maxf(sin(t * 6.0 + i * 1.9), 0.0) * fade
		if glint > 0.05:
			_star(around, 5.0 + i % 3 * 2.0, glint)


func _star(at: Vector2, radius: float, alpha: float) -> void:
	var points := PackedVector2Array()
	for i in 8:
		var r := radius if i % 2 == 0 else radius * 0.3
		points.append(at + Vector2.from_angle(i * PI / 4.0) * r)
	draw_colored_polygon(points, Color(1.0, 0.9, 0.45, alpha))


## Kde u stavby leží hromada hlíny s lopatou: pokaždé trochu jinde, nikdy přes jinou věc.
func _heap_spot(cell: Vector2i) -> Vector2:
	if _heaps.has(cell) and _heaps[cell][1] == eko.version:
		return _heaps[cell][0]
	var at := eko.center(cell)
	var wide := 40.0 if eko.sites[cell]["kind"] == "townhall" else 0.0
	# Vlevo vpředu leží polena, tam hromada nepatří.
	var spots := [Vector2(126, 30), Vector2(122, -6), Vector2(116, -40), Vector2(-122, -24), Vector2(-112, -52)]
	var pick: int = _heaps[cell][2] if _heaps.has(cell) else randi()
	var shift := Vector2(pick % 11 - 5, (pick / 11) % 9 - 4)
	var found := Vector2.ZERO
	for i in spots.size():
		var spot: Vector2 = at + spots[(pick + i) % spots.size()] + shift + Vector2(signf(spots[(pick + i) % spots.size()].x) * wide, 0)
		if _clear_for_heap(spot, cell):
			found = spot
			break
	_heaps[cell] = [found, eko.version, pick]
	return found


func _clear_for_heap(spot: Vector2, own: Vector2i) -> bool:
	for offset: Vector2 in [Vector2(-28, -4), Vector2(28, -4), Vector2(14, -44)]:
		var part := Vector2i(((spot + offset) / Eko.TILE).floor())
		if not eko._inside(part) or (eko.things.has(part) and not eko.things[part] in Eko.LOOSE):
			return false
		# Koruna stromu zasahuje o dvě políčka nahoru.
		if eko.things.get(part + Vector2i(0, 1), "") == "tree" or eko.things.get(part + Vector2i(0, 2), "") == "tree":
			return false
		for taken: Dictionary in [eko.buildings, eko.sites]:
			for other: Vector2i in taken:
				if other != own and absi(part.x - other.x) <= 1 and part.y - other.y >= -2 and part.y - other.y <= 0:
					return false
	return true


## Stavba po krocích: kolíky a výkop, základy, trámy, zdi, krov, střecha (u farmy dřevo, plot, orba, setí).
func _draw_site(cell: Vector2i) -> void:
	draw_set_transform(Vector2.ZERO)
	var at := eko.center(cell)
	var kind: String = eko.sites[cell]["kind"]
	var step := clampi(int(eko.sites[cell]["progress"] * PARTS), 0, PARTS - 1)
	if kind == "farm":
		var crop: String = eko.sites[cell].get("crop", "")
		var file := "stf_5_" + (crop if crop != "" else "wheat") if step == 4 else "stf_%d" % (step + 1)
		draw_texture_rect(Art.named(file), field_rect(at), false)
	else:
		var size := 270.0 if kind == "townhall" else 190.0
		var whole := Rect2(at - Vector2(size / 2.0, size * 0.8), Vector2(size, size))
		draw_texture_rect(Art.named("st_%s_%d" % ["quarry" if kind == "mine" else kind, mini(step + 1, 5)]), whole, false)
		if step == 5:
			# Poslední krok: taška po tašce, řada za řadou od okapu k hřebeni (u lomu a dolu od země).
			var done := clampf(eko.sites[cell]["progress"] * PARTS - 5.0, 0.0, 1.0)
			var rows := ceilf(done * 6.0) / 6.0
			var low := 1.0 if kind in ["quarry", "mine"] else 0.56
			var wide := 0.5 if kind in ["quarry", "mine"] else 1.0
			if rows > 0.0:
				_part(kind, whole, Rect2(0, low * (1.0 - rows), wide, low * rows))
	# Hromada polen, ze které si stavitelé berou.
	for spot: Vector2 in [Vector2(-8, 0), Vector2(8, 3), Vector2(0, -9)]:
		_sprite("log", at + Eko.PILE + spot, 50.0)
	draw_set_transform(Vector2.ZERO)
	# Malá cedulka s obrázkem budovy, která tu bude.
	var foot := at + Vector2(78, 40)
	_beam(foot, foot + Vector2(0, -12), 7.0)
	var board := Rect2(foot + Vector2(-13, -34), Vector2(26, 23))
	Fx.box(self, board, Color(0.86, 0.69, 0.43))
	Fx.frame(self, board, DARK, 2.0)
	draw_texture_rect(Art.named(kind), Rect2(board.position + Vector2(2, 0), Vector2(22, 22)), false)


## Čím zrovna pracuje stavitel: [snímky, délka pohybu].
func _work_of(person: Eko.Person) -> Array:
	if eko._is_woman(person):
		return WORK_WOMAN.get(person.job, ["hammer_woman_", 0.95])
	return WORK.get(person.job, ["hammer_", 0.95])


## Jen část obrázku (share = výřez 0..1) na stejném místě, kde by ležel celý.
func _part(file: String, whole: Rect2, share: Rect2, tint: Color = Color.WHITE) -> void:
	var texture := Art.named(file)
	draw_texture_rect_region(texture, Rect2(whole.position + whole.size * share.position, whole.size * share.size),
		Rect2(texture.get_size() * share.position, texture.get_size() * share.size), tint)


func _beam(from: Vector2, to: Vector2, width: float) -> void:
	Fx.line(self, from, to, DARK, width)
	Fx.line(self, from, to, Color(0.7, 0.5, 0.28), width - 4.0)


## 1 kamenný základ, 2 kostra z trámů, 3 spodek zdí, 4 celé zdi, 5 krovy, 6 střecha (hotovo).
func _draw_parts(kind: String, at: Vector2, size: float, shape: Array, parts: int) -> void:
	if parts < 1:
		return
	var left: float = shape[0]
	var right: float = shape[1]
	var top: float = shape[2]
	var peak: float = shape[3]
	# Bod kresby 64×64 na mapě.
	var point := func(u: float, v: float) -> Vector2: return at + Vector2((u - 32.0) / 64.0 * size, (v / 64.0 - 0.8) * size)
	# Kameny dokola: nejdřív zadní a boční řada, přední nakonec (leží nejblíž).
	var across := maxi(int((right - left) / 6.0), 4)
	for i in across + 1:
		_stone(point.call(lerpf(left, right, i / float(across)), 46.0), i + 3)
	for v: float in [49.5, 53.0]:
		_stone(point.call(left, v), int(v))
		_stone(point.call(right, v), int(v) + 1)
	for i in across + 1:
		_stone(point.call(lerpf(left, right, i / float(across)), 56.0), i)
	if parts >= 2:
		for u in [left, (left + right) / 2.0, right]:
			_beam(point.call(u, 53.0), point.call(u, top), 10.0)
		_beam(point.call(left, top), point.call(right, top), 10.0)
	if parts >= 3:
		var v := (top if parts >= 4 else (top + 57.0) / 2.0) / 64.0
		_part(kind, Rect2(at - Vector2(size / 2.0, size * 0.8), Vector2(size, size)), Rect2(0, v, 1, 1.0 - v))
	if parts >= 5:
		var tip: Vector2 = point.call((left + right) / 2.0, peak)
		for u in [left - 4.0, (left * 3.0 + right) / 4.0, (left + right) / 2.0, (left + right * 3.0) / 4.0, right + 4.0]:
			_beam(point.call(u, top), tip, 8.0)


## Jeden kámen základu; číslo mu dá vlastní velikost a odstín, pořád stejné.
func _stone(at: Vector2, number: int) -> void:
	var radius := 6.0 + (number * 7 % 5) * 0.7
	var shade := 0.56 + (number * 5 % 4) * 0.05
	Fx.dot(self, at, radius + 2.0, DARK)
	Fx.dot(self, at, radius, Color(shade, shade, shade * 0.96))
	Fx.dot(self, at + Vector2(-radius * 0.3, -radius * 0.35), radius * 0.4, Color(1, 1, 1, 0.3))


## Pole po částech: brázdy, plot vzadu, po stranách, vpředu a nakonec první úroda.
func _draw_field_parts(at: Vector2, parts: int) -> void:
	var whole := field_rect(at)
	if parts >= 1 and parts < 5:
		# Zorané hroudy v řádcích.
		for row in 3:
			for i in 11:
				var clod := at + Vector2(-68 + i * 13.6 + (row % 2) * 4.0, -28 + row * 22 + (i * 5 % 3) * 2.0)
				Fx.dot(self, clod, 5.0 + (i + row) % 3, Color(0.34, 0.23, 0.12))
				Fx.dot(self, clod + Vector2(-1, -2), 2.5, Color(0.5, 0.36, 0.2))
	if parts >= 5:
		_part("farm", whole, Rect2(0, 0, 1, 1))
		return
	if parts >= 2:
		_part("farm", whole, Rect2(0, 0, 1, 0.2))
	if parts >= 3:
		_part("farm", whole, Rect2(0, 0.2, 0.14, 0.62))
		_part("farm", whole, Rect2(0.86, 0.2, 0.14, 0.62))
	if parts >= 4:
		_part("farm", whole, Rect2(0, 0.82, 1, 0.18))


# --- Pole ---

func field_rect(at: Vector2) -> Rect2:
	return Rect2(at - Vector2(64, 77.5) * FIELD_UNIT, Vector2(128, 128) * FIELD_UNIT)


## Pole se zemí a plotem vzadu; sklizená část se odkrývá zleva.
func _draw_field(cell: Vector2i) -> void:
	draw_set_transform(Vector2.ZERO)
	var field := eko._field(cell)
	var crop: String = field["crop"]
	var rect := field_rect(eko.center(cell))
	var fade: float = 1.0 - field["fade"] / Eko.CROP_FADE
	if fade < 1.0:
		var before := "field_" + str(field["old"])
		draw_texture_rect(Art.named(before + "_done" if Art.named(before + "_done") != null else before), rect, false)
	draw_texture_rect(Art.named("field_" + crop), rect, false, Color(1, 1, 1, fade))
	if field["done"] > 0 and Art.named("field_" + crop + "_done") != null:
		if crop == "apples":
			# Po jedné jabloni.
			for i in field["done"]:
				var tree: Vector2 = APPLE_TREES[i]
				_part("field_apples_done", rect, Rect2((tree.x - 11.0) / 128.0, (tree.y - 17.0) / 128.0, 22.0 / 128.0, 28.0 / 128.0))
		elif crop == "corn":
			# Po jedné rostlině.
			for i in field["done"]:
				var plant: Vector2 = CORN[i]
				_part("field_corn_done", rect, Rect2((plant.x - 10.5) / 128.0, (plant.y - 30.0) / 128.0, 21.0 / 128.0, 33.0 / 128.0))
		else:
			_part("field_" + crop + "_done", rect, Rect2(0, 0, [14.0, 42.0, 64.0, 86.0, 114.0][field["done"]] / 128.0, 1))


## Prasata a slepice se po výběhu pomalu procházejí a zobou.
func _draw_herd(cell: Vector2i) -> void:
	var field := eko._field(cell)
	var crop: String = field["crop"]
	var pigs: bool = crop == "pigs"
	var cows: bool = crop == "cows"
	if not pigs and not cows and crop != "chickens":
		return
	var clock := eko._clock
	var origin := field_rect(eko.center(cell)).position
	var tint := Color(1, 1, 1, 1.0 - field["fade"] / Eko.CROP_FADE)
	var herd: Array = PIGS if pigs else COWS if cows else HENS
	var box := Rect2(-20, -18, 40, 32) if pigs else Rect2(-27, -24, 58, 44) if cows else Rect2(-13, -16, 28, 26)
	var speed := 0.45 if pigs else 0.8
	for i in herd.size():
		var animal: Array = herd[i]
		var way := cos(clock * speed + i * 2.3)
		var at := origin + Vector2(animal[0] + (0.0 if cows else sin(clock * speed + i * 2.3) * 2.5), animal[1]) * FIELD_UNIT
		var left: bool = animal[3]
		var tilt := 0.0
		var picture: String = animal[4]
		# Když jde, kouká po směru; když stojí, ryje, zobe nebo se pase.
		if absf(way) > 0.55 and not cows:
			left = way < 0.0
			at.y -= absf(sin(clock * 7.0 + i)) * 2.0
		elif cows:
			if fmod(clock * 0.16 + i * 0.29, 1.0) < 0.6:
				picture = "cow_graze"
		elif fmod(clock * 0.7 + i * 0.31, 1.0) < 0.45:
			tilt = 0.22 if pigs else 0.4 * absf(sin(clock * 8.0 + i))
		var size: Vector2 = animal[2] * FIELD_UNIT
		draw_set_transform(at, -tilt if left else tilt, Vector2(-size.x if left else size.x, size.y))
		draw_texture_rect(Art.named(picture), box, false, tint)


# --- Lidé ---

func _draw_person(person: Eko.Person) -> void:
	if person.state == "digging" or person.state == "hidden":
		return
	if person.state in ["entering", "leaving"]:
		_draw_climbing(person)
		return
	if person.state in ["crafting", "carving"] and person.change <= 0.0:
		# Napřed člověk, pak věc na zemi před ním.
		_draw_figure(person)
		_draw_making(person)
		return
	_draw_on_back(person)
	_draw_figure(person)
	_draw_strap(person)
	if person.state == "taking":
		# Nářadí putuje ze skládku na záda.
		var t := _done(person, Eko.TAKE_TIME)
		var from := person.pos + Vector2(-34, -16)
		var to := person.pos + Vector2(-14.0 * person.look, -56)
		draw_set_transform(from.lerp(to, t) + Vector2(0, -sin(t * PI) * 26.0), t * TAU)
		draw_texture_rect(Art.named("ico_" + person.want), Rect2(-17, -17, 34, 34), false)
		draw_set_transform(Vector2.ZERO)


## Co má u sebe a nedrží v ruce, nese na zádech (nejvýš dva kusy, křížem).
func _carried_back(person: Eko.Person) -> Array:
	if not person.state in ON_BACK or person.born > 0.0:
		return []
	var look := _walking_look(person) if person.state != "idle" else person.outfit
	var held: String = "axe" if look == "worker" else "hammer" if look in ["builder", "builder_woman", "miner"] else ""
	return ["axe", "hammer", "hoe", "bow"].filter(func(t: String) -> bool: return t != held and person.tools.get(t, 0) >= 2).slice(0, Eko.CARRIES)


func _draw_on_back(person: Eko.Person) -> void:
	var side := person.look
	var sway := _sway(person) * 0.5
	for tool: String in _carried_back(person):
		draw_set_transform(person.pos + Vector2(-7.0 * side, -58) + sway, -0.55 * side)
		draw_texture_rect(Art.named("ico_" + tool), Rect2(-15, -15, 30, 30), false)
		side = -side
	draw_set_transform(Vector2.ZERO)


## Řemen přes hruď, na kterém nářadí na zádech drží (ať nevisí ve vzduchu).
func _draw_strap(person: Eko.Person) -> void:
	if _carried_back(person).is_empty():
		return
	var top := person.pos + Vector2(-6.0 * person.look, -62) + _sway(person) * 0.5
	var bottom := person.pos + Vector2(5.0 * person.look, -45) + _sway(person) * 0.5
	draw_line(top, bottom, Color(0.17, 0.11, 0.07), 4.6, true)
	draw_line(top, bottom, Color(0.55, 0.36, 0.2), 2.4, true)


## Přes plot: muž se opře a přeskočí, žena opatrně přeleze (nohu nahoru, sednout, slézt).
func _draw_vault(person: Eko.Person) -> void:
	var woman := eko._is_woman(person)
	var p := clampf(1.0 - person.climb / person.climb_time, 0.0, 1.0)
	var frame := 0 if p < 0.22 else 1 if p < 0.52 else 2 if p < 0.8 else 3
	var height := sin(clampf((p - 0.18) / 0.66, 0.0, 1.0) * PI) * (20.0 if woman else 38.0)
	draw_set_transform(person.pos)
	Fx.dot(self, Vector2.ZERO, 9.0, Color(0, 0, 0, 0.22))
	draw_set_transform(person.pos + Vector2(0, -height), 0.0, Vector2(1.0 if person.look >= 0.0 else -1.0, 1.0))
	draw_texture_rect(Art.named("vault_%s_%d" % ["woman" if woman else "man", frame]), PERSON, false)
	draw_set_transform(Vector2.ZERO)


## Vypuštěný šíp letí od tětivy ke zvířeti (poslední čtvrtina výstřelu).
func _draw_arrow(person: Eko.Person) -> void:
	var t := _phase(person, Eko.SHOT_TIME)
	if t < 0.75:
		return
	var from := person.pos + Vector2(22.0 * person.look, -44)
	var to: Vector2 = person.prey.pos + Vector2(0, -26)
	var at := from.lerp(to, (t - 0.75) / 0.25)
	var along := from.direction_to(to)
	draw_set_transform(Vector2.ZERO)
	draw_line(at - along * 24.0, at, DARK, 4.0, true)
	draw_line(at - along * 24.0, at, Color(0.82, 0.64, 0.4), 2.0, true)
	draw_line(at, at + along * 7.0, Color(0.6, 0.62, 0.64), 4.0, true)


## Kapky z kbelíku na stromek.
func _draw_pour(person: Eko.Person) -> void:
	draw_set_transform(Vector2.ZERO)
	for i in 8:
		var t := fmod(eko._clock * 1.7 + i / 8.0, 1.0)
		var at := person.pos + Vector2(person.look * (26.0 + t * 12.0), -34.0 + t * t * 34.0)
		Fx.dot(self, at, 2.4, Color(0.55, 0.8, 1.0, 1.0 - t * 0.4))


## Lesník kouká z okna hájovny: okenice otevřené, hlava se pomalu rozhlíží.
func _draw_at_window(person: Eko.Person) -> void:
	draw_set_transform(Vector2.ZERO)
	# Druhý lesník vyhlíží ze dveří.
	var second := eko.people.any(func(p: Eko.Person) -> bool: return p != person and p.home == person.home and p.state == "window" and p.get_instance_id() < person.get_instance_id())
	var hole := Rect2(eko.center(person.home) + (Vector2(-33, -22) if second else Vector2(2, -23)), Vector2(20, 20))
	draw_rect(hole, Color(0.16, 0.1, 0.06))
	var head := hole.get_center() + Vector2(sin(eko._clock * 0.9) * 3.0, 2.0)
	draw_rect(Rect2(head.x - 8.0, head.y + 5.0, 16.0, hole.end.y - head.y - 5.0), Color(0.3, 0.42, 0.24))
	draw_circle(head, 7.0, Color(0.81, 0.61, 0.45))
	draw_circle(head + Vector2(0, 4.0), 4.6, Color(0.36, 0.22, 0.11))
	draw_rect(Rect2(head.x - 8.0, head.y - 8.5, 16.0, 5.0), Color(0.22, 0.36, 0.2))
	for eye: float in [-2.6, 2.6]:
		draw_circle(head + Vector2(eye, -0.8), 1.1, DARK)
	draw_rect(hole, DARK, false, 2.0)
	if second:
		return
	for leaf: Rect2 in [Rect2(hole.position.x - 7.0, hole.position.y - 1.0, 7.0, 22.0), Rect2(hole.end.x, hole.position.y - 1.0, 7.0, 22.0)]:
		draw_rect(leaf, Color(0.62, 0.43, 0.24))
		draw_rect(leaf, DARK, false, 2.0)


## Do domečku dveřmi, nebo když jsou zastavěné, oknem: otevře, zvedne nohu, vleze a zavře.
func _draw_climbing(person: Eko.Person) -> void:
	var total: float = eko.hide_time(person.home)
	var p := clampf(1.0 - person.timer / total, 0.0, 1.0)
	var leaving: bool = person.state == "leaving"
	var from: Vector2 = eko.entry_point(person.home, "house")
	if not eko.door_blocked(person.home):
		var k := 1.0 - p if leaving else p
		var stand := person.pos
		person.pos = from.lerp(eko.center(person.home) + Vector2(2, 22), k)
		_draw_figure(person)
		person.pos = stand
		return
	var at: Vector2 = eko.center(person.home)
	_draw_window(at, clampf(p / 0.2, 0.0, 1.0) * clampf((1.0 - p) / 0.2, 0.0, 1.0))
	# g = jak daleko je uvnitř (0 stojí pod oknem, 1 pryč).
	var g := clampf((p - 0.2) / 0.6, 0.0, 1.0)
	if leaving:
		g = 1.0 - g
	if g >= 1.0:
		return
	var up := clampf((g - 0.35) / 0.65, 0.0, 1.0)
	var who := "woman" if eko._is_woman(person) else "man"
	var frame := "climb_%s_%d" % [who, 0 if g < 0.35 else 1]
	var size := lerpf(1.0, 0.34, up)
	draw_set_transform(from.lerp(at + Vector2(-43, -10), up), 0.0, Vector2.ONE * size)
	draw_texture_rect(Art.named(frame), PERSON, false, Color(1, 1, 1, clampf((1.0 - up) / 0.3, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO)


## Otevřené okno domečku (open 0..1): tmavý otvor a dvě křídla do stran.
func _draw_window(at: Vector2, open: float) -> void:
	if open <= 0.0:
		return
	draw_set_transform(Vector2.ZERO)
	var hole := Rect2(at + Vector2(-56, -33), Vector2(26, 24))
	draw_rect(hole, Color(0.16, 0.1, 0.06))
	draw_rect(hole, DARK, false, 2.0)
	var wide := 13.0 * open
	for leaf: Rect2 in [Rect2(hole.position.x - wide, hole.position.y - 2.0, wide, 28.0), Rect2(hole.end.x, hole.position.y - 2.0, wide, 28.0)]:
		draw_rect(leaf, Color(0.62, 0.43, 0.24))
		draw_rect(leaf, DARK, false, 2.0)


func _draw_figure(person: Eko.Person) -> void:
	if person.state == "window" and eko.buildings.get(person.home, "") == "lodge":
		_draw_at_window(person)
		return
	if person.state == "tending" and person.art == "forester" and person.pos == person.target and fmod(_phase(person, 2.4), 1.0) > 0.25 and _phase(person, 2.4) < 0.8:
		_draw_pour(person)
	if person.climb > 0.0 and not person.state in Eko.WITH_LOG:
		_draw_vault(person)
		return
	if person == eko.selected or person in eko.group:
		# Kroužek pod vybraným člověkem se jemně nadechuje.
		draw_set_transform(person.pos + Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
		Fx.ring(self, Vector2.ZERO, 30.0 + sin(eko._clock * 4.0) * 1.5, Color(1, 0.9, 0.2))
	# Otočí se naráz: zúžená postava vypadala jako chyba.
	var side := -1.0 if person.facing < 0.0 else 1.0
	if person.change > 0.0:
		_draw_change(person, side)
		return
	var breath := 1.0 + sin(eko._clock * 1.9 + person.phase) * 0.011 if person.state == "idle" else 1.0
	var at := person.pos
	var tilt := 0.0
	if person.born > 0.0:
		# Vyleze ze stanu: nejdřív nízko, pak se narovná.
		breath = 1.0 - person.born * 0.55
		tilt = side * person.born * 0.5
	elif person.state == "fight":
		at.x += maxf(sin(eko._clock * 11.0 + person.phase), 0.0) * 12.0 * person.look
	if _rocking(person):
		# Křeslo se i s řezbářem houpe kolem spodku.
		var pivot := Vector2(0, 12)
		draw_set_transform(at + pivot, sin(eko._clock * 2.3 + person.phase) * 0.075, Vector2(side, 1.0))
		draw_texture_rect(_shot("rocker_woodcarver_", _phase(person, 1.8)), Rect2(PERSON.position - pivot, PERSON.size), false)
		return
	draw_set_transform(at, tilt, Vector2(side, breath))
	draw_texture_rect(_figure(person), PERSON, false)
	if person.state == "fight" and person.prey != null and person.tools.get("bow", 0) > 0:
		_draw_arrow(person)
	if person.state == "unload" and _done(person, Eko.UNLOAD_TIME) >= 0.72 and person.drop != Eko.NONE:
		# Položený kmen na hromadě u pily.
		_sprite("log", eko.center(person.drop) + Eko.DROP_PILE + Vector2(0, 14), 72.0)
	if person.state == "building" and person.job == "carry" and eko._is_woman(person) and person.pos != person.target:
		var carried := _sway(person)
		for i in 3:
			draw_set_transform(person.pos + Vector2((17.0 - i) * side, -38.0 - i * 5.0 + carried.y), 0.0, Vector2(side, 1.0))
			draw_texture_rect(Art.named("stick"), Rect2(-20, -22, 40, 40), false)
	if person.ore > 0:
		# Kámen na rameni.
		draw_set_transform(person.pos + Vector2(2.0 * side, -74.0 + _sway(person).y))
		draw_texture_rect(Art.named("stoneraw"), Rect2(-18, -18, 36, 36), false)
	if not person.load.is_empty() and person.state not in ["picking", "gather"]:
		# Sebrané věci v rukou, nejvýš po dvou od každé. Při ohýbání je nedrží.
		var bob := _sway(person).y
		for i in int(person.load.get("branch", 0)):
			draw_set_transform(person.pos + Vector2((15.0 - i * 3.0) * side, -38.0 - i * 7.0 + bob), 0.0, Vector2(side, 1.0))
			draw_texture_rect(Art.named("stick"), Rect2(-19, -22, 38, 38), false)
		for i in int(person.load.get("stone", 0)):
			draw_set_transform(person.pos + Vector2((12.0 + i * 9.0) * side, -36.0 + bob), 0.0, Vector2(side, 1.0))
			draw_texture_rect(Art.named("pebbles"), Rect2(-13, -17, 26, 26), false)
	if person.bag > 0.02 and not (_walking_look(person) == "gatherer" or (person.state == "idle" and person.outfit == "gatherer")):
		# Košík v ruce; vytahuje ho zpoza zad a zase schovává (sběračka ho už má nakreslený).
		var swing := _sway(person)
		var out := person.bag
		var hand := Vector2((19.0 - swing.x * 4.0) * side, -18.0 + swing.y)
		var back := Vector2(-7.0 * side, -42.0)
		draw_set_transform(person.pos + back.lerp(hand, out) + Vector2(0, -sin(out * PI) * 12.0), 0.0, Vector2.ONE * (0.45 + 0.55 * out))
		draw_texture_rect(Art.named("ico_basket" if person.basket > 0 else "ico_basket_empty"), Rect2(-15, -15, 30, 30), false)
	if person.state in Eko.HURT:
		draw_set_transform(Vector2.ZERO)
		var cross := person.pos + Vector2(0, -92)
		Fx.dot(self, cross, 13.0, Color(0.95, 0.93, 0.88))
		Fx.box(self, Rect2(cross - Vector2(3, 9), Vector2(6, 18)), Color(0.85, 0.2, 0.15))
		Fx.box(self, Rect2(cross - Vector2(9, 3), Vector2(18, 6)), Color(0.85, 0.2, 0.15))


## Řezbář bez práce sedí v houpacím křesle před svou dílnou.
func _rocking(person: Eko.Person) -> bool:
	return person.art == "carver" and person.state == "idle" and person != eko.selected and person.home != Eko.NONE \
		and not eko.carving.has(person.home) and person.pos.distance_to(eko.center(person.home) + Vector2(64, 76)) <= 6.0


## Staré oblečení se prolne do nového a kolem poletují kousky látky.
func _draw_change(person: Eko.Person, side: float) -> void:
	var t := 1.0 - person.change / Eko.CHANGE_TIME
	draw_set_transform(person.pos, 0.0, Vector2(side, 1.0 + sin(t * TAU * 2.0) * 0.02))
	draw_texture_rect(Art.named(person.old_outfit + "_ch"), PERSON, false)
	draw_texture_rect(Art.named(person.outfit + "_ch"), PERSON, false, Color(1, 1, 1, clampf((t - 0.3) / 0.4, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO)
	var middle := person.pos + Vector2(0, -34)
	for i in 6:
		var angle := eko._clock * 3.0 + i * TAU / 6.0
		Fx.dot(self, middle + Vector2(cos(angle) * 22.0, sin(angle) * 9.0 + (i % 3) * 8.0 - 8.0), 2.5 + (i % 2) * 1.5, Color(0.93, 0.85, 0.66, sin(t * PI) * 0.9))


## Jak daleko je s činností, 0..1.
func _done(person: Eko.Person, total: float) -> float:
	return clampf(1.0 - person.timer / total, 0.0, 1.0)


## part = kolikátá část pohybu (0..1) -> snímek.
func _shot(prefix: String, part: float) -> Texture2D:
	var frames := Art.strip(prefix)
	return frames[clampi(int(part * frames.size()), 0, frames.size() - 1)]


func _figure(person: Eko.Person) -> Texture2D:
	match person.state:
		"idle":
			return Art.named(_tooled(person, _wears(person)))
		"chop":
			return _shot("chopflint_" if person.tools.get("axe", 0) == 1 else "chop_", _phase(person, 0.95))
		"building":
			var female: bool = eko._is_woman(person)
			if person.pos != person.target:
				if person.job == "carry":
					return _shot("hold_builder_woman_w" if female else "builder_log_w", _phase(person, 1.0))
				return _shot(_tooled(person, _walking_look(person)) + "_w", _phase(person, 0.8))
			if person.job in ["fetch", "drop", ""]:
				# Zvedne ze země (jednou), na místě totéž pozpátku.
				var part := 0.0 if person.job == "" else _done(person, Eko.FETCH_TIME if person.job == "fetch" else Eko.DROP_TIME)
				return _shot("stoop_builder_woman_" if female else "lift_builder_", 1.0 - part if person.job == "drop" else part)
			var work := _work_of(person)
			var frames: String = work[0]
			if person.tools.get("hammer", 0) == 1 and frames in ["hammer_", "hammer_woman_"]:
				frames = frames.replace("hammer_", "hammerstone_")
			return _shot(frames, _phase(person, work[1]))
		"mining", "dressing":
			return _shot("hammerstone_miner_" if person.tools.get("hammer", 0) == 1 else "hammer_miner_", _phase(person, 0.95))
		"taking":
			return _shot("stoop_%s_" % _wears(person), _done(person, Eko.TAKE_TIME))
		"dismantling":
			return _shot("knap_woodcarver_", _phase(person, 1.3))
		"carving" when _inspecting(person):
			return Art.named("woodcarver")
		"carving", "crafting":
			# Vkleče a rukama: otlouká kamenem, nebo váže řemínkem.
			var who := "woman" if eko._is_woman(person) else "woodcarver" if person.art == "carver" else "man"
			var move := "bind_" if _binding(person) else "knap_"
			return _shot(move + who + "_", _phase(person, 1.3 if move == "knap_" else 1.6))
		"picking":
			return _shot("stoop_%s_" % _wears(person), _done(person, Eko.PICK_TIME))
		"breaking":
			return _shot("break_%s_" % _wears(person), _phase(person, 1.1))
		"sawing":
			if person.pos == person.target:
				return _shot("saw_", _phase(person, 0.8))
		"to_saw":
			# Dokud strom padá, stojí a kouká.
			if eko._fallen.get(person.tree, {"t": Eko.FALL_TIME})["t"] < Eko.FALL_TIME:
				return Art.named("worker")
		"planting", "tending":
			return _shot("dig_", _phase(person, 1.25))
		"lift":
			return _shot("lift_", _done(person, Eko.LIFT_TIME))
		"unload":
			# Totéž pozpátku, pak se narovná.
			var t := _done(person, Eko.UNLOAD_TIME)
			return _shot("lift_", 1.0 - t / 0.72) if t < 0.72 else Art.named("worker")
		"gather":
			return _shot("bushpick_", _phase(person, 2.4))
		"fight":
			if person.tools.get("bow", 0) > 0:
				return _shot("shoot_hunter_", _phase(person, Eko.SHOT_TIME))
			return _shot("chop_hunter_" if person.tools.get("axe", 0) > 0 else "club_hunter_", _phase(person, 0.8))
		"hurt":
			return Art.named(_wears(person))
		"farming":
			if person.pos == person.target:
				# Na poli žena podle plodiny, u zvířat chovatel: krmí prasata, dojí krávy.
				var harvest: Array = HARVEST[eko._field(person.farm)["crop"]]
				return _shot(harvest[0], _phase(person, harvest[1]))
	if person.art == "forester":
		if person.state == "tending" and person.pos == person.target:
			# Nakloní kbelík, lije a zase ho zvedne.
			var t := _phase(person, 2.4)
			return Art.named("water_%d" % [[0, 1, 2, 3, 3, 3, 2, 1][int(t * 8.0) % 8]])
		if person.state in ["to_tend", "tending"]:
			return _shot("forester_b_w", _phase(person, _step_time(person)))
	var look := _tooled(person, _walking_look(person))
	if look == "gatherer" and person.basket <= 0:
		look = "gatherer_e"
	return _shot(look + "_w", _phase(person, _step_time(person)))


func _step_time(person: Eko.Person) -> float:
	return 1.15 if person.state == "carry" else 0.5 if person.state in ["charge", "fleeing"] else 0.68


## O kolik je tělo v tomhle snímku chůze výš nebo níž; stejný snímek jako postava.
func _sway(person: Eko.Person) -> Vector2:
	if person.pos == person.target:
		return Vector2.ZERO
	var period := 1.0 if person.state == "building" else _step_time(person)
	var t := _phase(person, period)
	var frame := clampi(int(t * HIP.size()), 0, HIP.size() - 1)
	return Vector2(cos(TAU * frame / HIP.size()), (HIP[frame] - 34.26) * 1.5625)


## S prvními nástroji nedrží velkou sekeru ani palici, ale pazourek a kamenné kladivo.
func _tooled(person: Eko.Person, look: String) -> String:
	if person.art == "worker" and look == "worker" and person.tools.get("axe", 0) < 2:
		return "worker_p"
	if look in ["builder", "builder_woman", "miner"] and person.tools.get("hammer", 0) == 1:
		return look + "_p"
	return look


# --- Výroba ---

## Co vyrábí a jak daleko je (0..1). Prázdné jméno = nic.
func _making(person: Eko.Person) -> Array:
	if person.state == "crafting":
		return [person.want, _done(person, Eko.CRAFT_TIME)]
	if person.state == "carving" and eko.carving.has(person.home) and not eko.carving[person.home]["queue"].is_empty():
		var shop: Dictionary = eko.carving[person.home]
		return [shop["queue"][0], clampf(1.0 - shop["left"] / Eko.CARVE_TIME, 0.0, 1.0)]
	return ["", 0.0]


## Řezbář po každém kole práce vstane a hotový kus si prohlédne proti světlu (0..1, jinak -1).
const CARVE_ROUND := 6.0


func _look_part(person: Eko.Person) -> float:
	var at := fmod(eko._clock + person.pos.x * 0.01, CARVE_ROUND)
	return (at - 4.2) / (CARVE_ROUND - 4.2) if at > 4.2 else -1.0


func _inspecting(person: Eko.Person) -> bool:
	return person.state == "carving" and _making(person)[0] != "" and _look_part(person) >= 0.0


## Kdy už jen váže (jinak otlouká).
func _binding(person: Eko.Person) -> bool:
	var made := _making(person)
	return made[0] != "flint" and made[1] > (0.3 if made[0] in ["bow", "bow_plus", "sling_plus"] else 0.55)


## Rozdělaná věc na zemi před člověkem: kámen dostává tvar, nasadí se na násadu a omotá řemínkem.
func _draw_making(person: Eko.Person) -> void:
	var made := _making(person)
	var tool: String = made[0]
	if tool == "":
		return
	if _inspecting(person):
		# Zvedne kus k očím, otáčí ho a sfoukne piliny.
		var part := _look_part(person)
		var up := clampf(part / 0.25, 0.0, 1.0) * clampf((1.0 - part) / 0.2, 0.0, 1.0)
		var held := person.pos + Vector2(22.0 * person.look, lerpf(-30.0, -66.0, up))
		draw_set_transform(held, sin(part * TAU * 1.5) * 0.6)
		draw_texture_rect(Art.named("ico_" + tool), Rect2(-18, -18, 36, 36), false)
		draw_set_transform(Vector2.ZERO)
		if part > 0.45 and part < 0.75:
			var puff := (part - 0.45) / 0.3
			for i in 6:
				draw_circle(held + Vector2(person.look * (8.0 + puff * 34.0 + i * 3.0), (i - 2.5) * 5.0 * puff), 2.6 * (1.0 - puff), Color(0.93, 0.82, 0.58, 1.0 - puff))
		if part > 0.75:
			_star(held + Vector2(10, -16), 8.0 * up, up)
		return
	# Řezbáři odlétají zakroucené hobliny.
	if person.state == "carving":
		for i in 3:
			var fly := fmod(eko._clock * 1.1 + i / 3.0, 1.0)
			var curl := person.pos + Vector2(person.look * (30.0 + fly * 26.0), -16.0 - sin(fly * PI) * 26.0 + fly * 14.0)
			draw_set_transform(Vector2.ZERO)
			draw_arc(curl, 5.0, fly * 9.0, fly * 9.0 + 4.6, 10, Color(DARK, 1.0 - fly), 4.0, true)
			draw_arc(curl, 5.0, fly * 9.0, fly * 9.0 + 4.6, 10, Color(0.95, 0.8, 0.5, 1.0 - fly), 2.2, true)
	var t: float = made[1]
	draw_set_transform(person.pos + Vector2(27.0 * person.look, -7), 0.0, Vector2(person.look * 1.15, 1.15))
	Fx.soft(self, Vector2(0, 3), 22.0, Color(0, 0, 0, 0.22))
	var shape := clampf(t / 0.55, 0.0, 1.0)
	var mount := clampf((t - 0.55) / 0.17, 0.0, 1.0)
	var wrap := clampf((t - 0.72) / 0.28, 0.0, 1.0)
	var stone := Color(0.72, 0.71, 0.66)
	var wood := Color(0.6, 0.41, 0.2)
	match tool:
		"flint":
			_morph(_blob(Vector2(0, -6), 9.0), [Vector2(18, -9), Vector2(8, 1), Vector2(-4, 4), Vector2(-12, -1), Vector2(-11, -9), Vector2(-2, -14), Vector2(8, -13), Vector2(14, -12)], Vector2(0, -5), clampf(t / 0.9, 0.0, 1.0), Color(0.56, 0.53, 0.49))
			# Odštípané plošky: s každým úderem přibude jedna.
			var edges := [Vector2(14, -10), Vector2(6, -1), Vector2(-4, 0), Vector2(-8, -8), Vector2(6, -11)]
			for i in int(clampf(t / 0.9, 0.0, 1.0) * edges.size()):
				draw_colored_polygon(PackedVector2Array([Vector2(1, -6), edges[i], edges[(i + 1) % edges.size()]]), Color(0.8, 0.77, 0.7, 0.28 + 0.14 * (i % 2)))
				draw_line(Vector2(1, -6), edges[i], Color(0.93, 0.9, 0.82), 1.0)
			# Nakonec dostane koženou rukojeť.
			var grip := clampf((t - 0.72) / 0.28, 0.0, 1.0)
			if grip > 0.0:
				var leather := PackedVector2Array([Vector2(-13, -10), Vector2(-1, -13), Vector2(1, 2), Vector2(-12, 3)])
				draw_colored_polygon(leather, Color(0.6, 0.35, 0.18, grip))
				leather.append(leather[0])
				draw_polyline(leather, Color(DARK, grip), 2.4)
				for i in int(ceil(grip * 3.0)):
					draw_line(Vector2(-12 + i * 4.5, -10 - i), Vector2(-10 + i * 4.5, 2 - i * 0.3), Color(0.9, 0.77, 0.55), 1.8)
		"bow", "bow_plus":
			var bend := clampf(t / 0.6, 0.0, 1.0)
			var bow := PackedVector2Array()
			for i in 11:
				var u := i / 10.0
				bow.append(Vector2(lerpf(-22.0, 22.0, u), -5.0 - sin(u * PI) * 13.0 * bend))
			draw_polyline(bow, DARK, 6.0)
			draw_polyline(bow, wood if tool == "bow" else Color(0.45, 0.26, 0.14), 3.5)
			if t > 0.6:
				var pull := clampf((t - 0.6) / 0.3, 0.0, 1.0)
				draw_line(bow[0], bow[0].lerp(bow[10], pull), Color(0.95, 0.92, 0.82), 1.8)
			if tool == "bow_plus" and t > 0.8:
				for x: float in [-4.0, 0.0, 4.0]:
					_beam_thin(Vector2(x - 2, -21), Vector2(x + 2, -14), Color(0.55, 0.33, 0.18))
		"sling_plus":
			# Kožená miska, pak dva řemeny.
			_morph(_blob(Vector2(0, -5), 11.0), [Vector2(11, -5), Vector2(8, 0), Vector2(0, 1), Vector2(-8, 0), Vector2(-11, -5), Vector2(-7, -9), Vector2(0, -10), Vector2(7, -9)], Vector2(0, -5), shape, Color(0.6, 0.37, 0.2))
			if t > 0.55:
				var out := clampf((t - 0.55) / 0.35, 0.0, 1.0)
				for side: float in [-1.0, 1.0]:
					_beam_thin(Vector2(11.0 * side, -5), Vector2((11.0 + 16.0 * out) * side, -5 - 10.0 * out), Color(0.45, 0.27, 0.14))
		_:
			var tip := Vector2(14, -8)
			if tool != "flint":
				_beam(Vector2(-20, 0), tip + Vector2(3, -2), 6.0 if tool != "knife" else 5.0)
			var at := Vector2(-8, -16).lerp(tip, mount)
			var head: Array = {
				"mallet": [Vector2(-7, -9), Vector2(1, -12), Vector2(8, -8), Vector2(10, 0), Vector2(7, 9), Vector2(-2, 10), Vector2(-9, 6), Vector2(-10, -2)],
				"hammer": [Vector2(-4, -11), Vector2(4, -10), Vector2(6, 0), Vector2(4, 9), Vector2(-4, 10), Vector2(-7, 0), Vector2(-6, -6), Vector2(-5, -9)],
				"axe": [Vector2(-3, -5), Vector2(4, -13), Vector2(12, -8), Vector2(13, 3), Vector2(5, 4), Vector2(0, 5), Vector2(-4, 2), Vector2(-5, -2)],
				"hoe": [Vector2(-3, -5), Vector2(3, -6), Vector2(4, 2), Vector2(6, 13), Vector2(1, 16), Vector2(-4, 12), Vector2(-3, 4), Vector2(-4, -1)],
				"knife": [Vector2(-3, -3), Vector2(6, -7), Vector2(19, -8), Vector2(12, -1), Vector2(4, 3), Vector2(-1, 4), Vector2(-4, 2), Vector2(-4, -1)],
			}.get(tool, [Vector2(-9, -6), Vector2(-2, -8), Vector2(8, -6), Vector2(10, 0), Vector2(7, 6), Vector2(-1, 8), Vector2(-8, 5), Vector2(-10, 0)])
			var points := []
			for p: Vector2 in head:
				points.append(at + p)
			var ring := _blob(at, 8.0)
			_morph(ring, points, at, shape, Color(0.66, 0.5, 0.28) if tool == "hammer" else stone)
			if tool == "mallet" and wrap > 0.0:
				# Řemen zapadne do drážky.
				var band := PackedVector2Array([at + Vector2(1, -10), at + Vector2(-2, -4), at + Vector2(-2, 3), at + Vector2(1, 10)])
				draw_polyline(band.slice(0, 2 + int(wrap * 2.0)), DARK, 7.0)
				draw_polyline(band.slice(0, 2 + int(wrap * 2.0)), Color(0.66, 0.37, 0.18), 4.0)
			for i in (0 if tool == "mallet" else int(ceil(wrap * 3.0))):
				var x := tip.x - 6.0 + i * 5.0
				_beam_thin(Vector2(x - 3, tip.y - 8), Vector2(x + 3, tip.y + 6), Color(0.86, 0.66, 0.4))
	# Úlomky odletují, dokud se věc teprve tvaruje.
	if t < 0.55:
		var beat := fposmod(eko._clock * 2.2, 1.0)
		for i in 3:
			var fly := Vector2(-6.0 + i * 7.0 + (i - 1) * beat * 14.0, -10.0 - sin(beat * PI) * (9.0 + i * 3.0))
			draw_colored_polygon(PackedVector2Array([fly, fly + Vector2(3, 1), fly + Vector2(1, 3)]), Color(0.85, 0.83, 0.76, 1.0 - beat))
	if t > 0.82:
		_star(Vector2(sin(eko._clock * 6.0) * 14.0, -24), 4.0, clampf((t - 0.82) / 0.1, 0.0, 1.0))


func _blob(at: Vector2, radius: float) -> Array:
	var out := []
	for i in 8:
		out.append(at + Vector2.from_angle(i * TAU / 8.0) * radius * (1.0 if i % 2 else 0.86))
	return out


## Beztvarý kus (from) se postupně mění v hotový tvar (to).
func _morph(from: Array, to: Array, centre: Vector2, k: float, color: Color) -> void:
	var points := PackedVector2Array()
	# Body se párují podle úhlu od středu, ať se tvar cestou nezauzlí.
	var sorted := to.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return fposmod((a - centre).angle(), TAU) < fposmod((b - centre).angle(), TAU))
	for i in 8:
		points.append((from[i] as Vector2).lerp(sorted[i], k))
	# Cestou se obrys může překřížit; takový nejde vyplnit (telefon by hlásil chybu).
	if not Geometry2D.triangulate_polygon(points).is_empty():
		draw_colored_polygon(points, color)
	else:
		draw_colored_polygon(Geometry2D.convex_hull(points).slice(0, -1), color)
	points.append(points[0])
	draw_polyline(points, DARK, 2.4)


func _beam_thin(from: Vector2, to: Vector2, color: Color) -> void:
	draw_line(from, to, DARK, 4.0)
	draw_line(from, to, color, 2.0)


## Hotová věc vyskočí nad hlavu a zazáří.
func _draw_made() -> void:
	draw_set_transform(Vector2.ZERO)
	for item: Array in eko.made:
		var t: float = item[2] / Eko.MADE_TIME
		var up := 1.0 - (1.0 - minf(t * 2.2, 1.0)) * (1.0 - minf(t * 2.2, 1.0))
		var at: Vector2 = item[0] + Vector2(0, -20 - 90.0 * up)
		var size := 30.0 + 22.0 * sin(minf(t * 2.2, 1.0) * PI * 0.75)
		var fade := clampf((1.0 - t) * 3.0, 0.0, 1.0)
		for i in 8:
			var way := Vector2.from_angle(i * TAU / 8.0 + t * 2.0)
			draw_line(at + way * size * 0.62, at + way * size * (0.8 + 0.25 * sin(t * 20.0 + i)), Color(1, 0.9, 0.35, fade), 3.0)
		Fx.soft(self, at, size * 0.8, Color(1, 0.92, 0.5, 0.45 * fade))
		draw_texture_rect(Art.named("ico_" + item[1]), Rect2(at - Vector2(size, size) / 2.0, Vector2(size, size)), false, Color(1, 1, 1, fade))


## V čem a s čím jde: na cestě s novým nástrojem, bez práce v tom, co má na sobě.
func _walking_look(person: Eko.Person) -> String:
	if not person.load.is_empty():
		var who := _wears(person)
		return "hold_" + ("woman" if who == "woman" else "man" if who in ["man", "forester"] else who)
	return person.outfit if person.state == "walk" and person.outfit != "" else eko._clothes(person)


## Co má zrovna na sobě (jméno šatů pro snímky shýbání a podobně).
func _wears(person: Eko.Person) -> String:
	var look := person.outfit
	if look == "" or look == "forester" or look == "sawyer" or look == "carrier":
		return "woman" if eko._is_woman(person) else "man"
	return look


# --- Náhled stavby a verbování ---

## Průhledný dům tam, kde bude stát: zelený = jde to, červený = nejde.
func _draw_ghost() -> void:
	if eko.placing == "" or eko.ghost == Eko.NONE:
		return
	var ok := eko._room_for(eko.ghost)
	var at := eko.center(eko.ghost)
	var size := 270.0 if eko.placing == "townhall" else 190.0
	_draw_grid(ok)
	draw_texture_rect(Art.named(eko.placing), field_rect(at) if eko.placing == "farm" else Rect2(at - Vector2(size / 2.0, size * 0.8), Vector2(size, size)), false,
		Color(1, 1, 1, 0.7) if ok else Color(1.0, 0.55, 0.5, 0.6))


## Jemné čtverečky kolem stavby: zelené pod ní jsou volné, červené brání.
func _draw_grid(ok: bool) -> void:
	var taken: Array[Vector2i] = eko.footprint(eko.ghost)
	var door: Vector2i = eko.door_cell(eko.ghost)
	for y in range(-5, 5):
		for x in range(-6, 7):
			var cell: Vector2i = eko.ghost + Vector2i(x, y)
			if not eko._inside(cell) or not eko.is_seen(cell):
				continue
			var box := Rect2(eko.center(cell) - Vector2.ONE * (Eko.TILE / 2.0 - 2.0), Vector2.ONE * (Eko.TILE - 4.0))
			var busy: bool = eko.cell_trouble(cell) != ""
			if cell in taken:
				var mark := Color(1.0, 0.3, 0.25) if busy else Color(0.35, 1.0, 0.35) if ok else Color(1.0, 0.75, 0.2)
				Fx.box(self, box, Color(mark, 0.3))
				Fx.frame(self, box, Color(mark, 0.8), 2.0)
			elif cell == door and eko.placing != "house" and eko.things.has(door) and not eko.things[door] in Eko.LOOSE:
				# Tady budou dveře a něco v nich stojí.
				Fx.box(self, box, Color(1.0, 0.3, 0.25, 0.4))
				Fx.frame(self, box, Color(1.0, 0.3, 0.25, 0.95), 3.0)
			else:
				var fade := 1.0 - Vector2(x, y).length() / 7.5
				if fade <= 0.0:
					continue
				if busy:
					Fx.box(self, box, Color(1.0, 0.3, 0.25, 0.14 * fade))
				Fx.frame(self, box, Color(1, 1, 1, 0.3 * fade), 1.0)


## Značka cíle, revír hájovny a křížek na bouraných budovách.
## Praporek tam, kde má dřevorubec kácet, a u označeného člověka místa, kam ho lze poslat.
func _draw_targets() -> void:
	var areas: Dictionary = {}
	for person in eko.people:
		# Praporek je vidět jen u označeného.
		if eko.flag_shown(person):
			areas[person.area] = true
	for cell: Vector2i in areas:
		var foot: Vector2 = eko.flag_foot(cell)
		if cell == eko.flag_from:
			foot = eko.flag_at
			# Při tažení je vidět, kde všude se bude pracovat.
			_zone(Vector2i(((foot - Eko.FLAG) / Eko.TILE).floor()))
		_pen.draw_line(foot, foot + Vector2(0, -46), Color(0.1, 0.07, 0.05), 6.0)
		_pen.draw_line(foot, foot + Vector2(0, -46), Color(0.75, 0.55, 0.32), 3.0)
		_pen.draw_colored_polygon(PackedVector2Array([foot + Vector2(1, -46), foot + Vector2(26, -38), foot + Vector2(1, -30)]), Color(0.93, 0.3, 0.2))


## Čtverec pracovní oblasti (kácení i sázení).
func _zone(middle: Vector2i) -> void:
	_pen.draw_set_transform(Vector2.ZERO)
	var half := Vector2.ONE * (Eko.AREA_REACH + 0.5) * Eko.TILE
	var zone := Rect2(eko.center(middle) - half, half * 2.0)
	Fx.box(self, zone, Color(1, 0.85, 0.4, 0.12))
	Fx.frame(self, zone, Color(1, 0.85, 0.4, 0.7), 2.0)


## Vykřičník nad tím, kdo nemá práci; jemně pohupuje.
func _draw_idle() -> void:
	var dark := Color(0.17, 0.11, 0.07)
	var yellow := Color(1.0, 0.82, 0.25)
	for person: Eko.Person in eko.people:
		if person.state != "idle" or person.mode != "" or person.born > 0.0 or person.art in Eko.STAY:
			continue
		var at := person.pos + Vector2(0, -74.0 + sin(eko._clock * 4.0 + person.pos.x) * 2.0)
		var drop := PackedVector2Array([at + Vector2(-5.2, -23), at + Vector2(-4, -26.5), at + Vector2(0, -28),
			at + Vector2(4, -26.5), at + Vector2(5.2, -23), at + Vector2(2.3, -9), at + Vector2(-2.3, -9)])
		var rim := drop.duplicate()
		rim.append(drop[0])
		draw_polyline(rim, dark, 5.6, true)
		draw_colored_polygon(drop, yellow)
		draw_circle(at + Vector2(0, -2.4), 5.4, dark)
		draw_circle(at + Vector2(0, -2.4), 2.8, yellow)


## Kroužek kolem věci: střed a poloměry. Zadní půlku zakryje věc sama.
func _ring_shape() -> Array:
	var cell: Vector2i = eko.mark_cell
	var kind: String = eko.things.get(cell, "")
	var size := 120.0 if kind == "tree" else float(SIZES.get(kind, 60.0))
	var wide := clampf(size * (0.3 if kind == "tree" else 0.58), 22.0, 46.0)
	return [eko.spot(cell) + Vector2(0, 2.0 if kind == "tree" else size * 0.04), wide]


func _draw_ring(back: bool) -> void:
	var shape := _ring_shape()
	var k := clampf(eko.mark_left / Eko.MARK_TIME, 0.0, 1.0)
	var a := clampf(k * 2.0, 0.0, 1.0)
	_pen.draw_set_transform(shape[0], 0.0, Vector2(1.0, 0.45))
	var r: float = shape[1] * (0.85 + 0.25 * k)
	var from := PI if back else 0.0
	_pen.draw_arc(Vector2.ZERO, r, from, from + PI, 20, Color(0.1, 0.07, 0.05, a), 8.0, true)
	_pen.draw_arc(Vector2.ZERO, r, from, from + PI, 20, Color(1, 0.85, 0.3, a), 4.0, true)
	_pen.draw_set_transform(Vector2.ZERO)


func _draw_top() -> void:
	_pen = _top
	_draw_targets()
	if eko.mark_left > 0.0 and eko.mark_kind == "ring" and eko.things.has(eko.mark_cell) and not eko.is_seen(eko.mark_cell):
		_draw_ring(true)
	_draw_order()
	_pen = self


## Značka po povelu: šipka dolů (přesun), kroužek (věc), zkřížená kopí (zvíře). Zmenší se a zmizí.
func _draw_order() -> void:
	if eko.mark_left <= 0.0:
		return
	var k := clampf(eko.mark_left / Eko.MARK_TIME, 0.0, 1.0)
	var dark := Color(0.17, 0.11, 0.07)
	match eko.mark_kind:
		"ring":
			if eko.things.has(eko.mark_cell):
				_draw_ring(false)
		"spear":
			var beast: Zvirata.Beast = eko.mark_beast
			if beast == null or not beast in eko.beasts:
				return
			var s := lerpf(0.4, 0.8, k)
			var at := beast.pos + Vector2(0, -float(Zvirata.SIZE[beast.kind]) * 0.55 - 14.0)
			for lean: float in [PI / 4.0, -PI / 4.0]:
				_pen.draw_set_transform(at, lean, Vector2.ONE * s)
				_pen.draw_line(Vector2(0, 28), Vector2(0, -18), dark, 8.0, true)
				_pen.draw_line(Vector2(0, 27), Vector2(0, -18), Color(0.66, 0.45, 0.25), 4.0, true)
				var tip := PackedVector2Array([Vector2(0, -34), Vector2(8, -20), Vector2(0, -12), Vector2(-8, -20)])
				_pen.draw_colored_polygon(tip, Color(0.55, 0.57, 0.6))
				tip.append(tip[0])
				_pen.draw_polyline(tip, dark, 3.0, true)
		_:
			_pen.draw_set_transform(eko.mark, 0.0, Vector2.ONE * lerpf(0.3, 0.92, k))
			var arrow := PackedVector2Array([Vector2(-8, -38), Vector2(8, -38), Vector2(8, -20), Vector2(18, -20), Vector2(0, 0), Vector2(-18, -20), Vector2(-8, -20)])
			_pen.draw_colored_polygon(arrow, Color(1.0, 0.82, 0.25))
			arrow.append(arrow[0])
			_pen.draw_polyline(arrow, dark, 4.0, true)
	_pen.draw_set_transform(Vector2.ZERO)


func _draw_marks() -> void:
	draw_set_transform(Vector2.ZERO)
	_draw_idle()
	_draw_made()
	if eko._lassoing and not eko.lasso.is_empty():
		var at := eko.lasso[0]
		draw_arc(at, 22.0, 0.0, TAU, 24, Color(1, 0.9, 0.2), 4.0)
		if eko.lasso.size() > 1:
			var line := eko.lasso.duplicate()
			line.append(at)
			draw_polyline(line, Color(0.1, 0.07, 0.05, 0.8), 9.0)
			draw_polyline(line, Color(1, 0.9, 0.2), 4.0)
	# Kde bude lesník sázet: stejný čtverec jako u kácení.
	var lodge := Eko.NONE
	if eko.placing == "lodge":
		lodge = eko.ghost
	elif eko.buildings.get(eko.picked, "") == "lodge":
		lodge = eko.picked
	if lodge != Eko.NONE and eko.flag_from == Eko.NONE:
		var middle := lodge
		for person in eko.people:
			if person.art == "forester" and person.home == lodge and person.area != Eko.NONE and eko.placing == "":
				middle = person.area
		_zone(middle)
	for cell: Vector2i in eko.demolish:
		var at := eko.center(cell) + Vector2(0, -30)
		for line: Array in [[Vector2(-26, -26), Vector2(26, 26)], [Vector2(26, -26), Vector2(-26, 26)]]:
			draw_line(at + line[0], at + line[1], Color(0.1, 0.07, 0.05), 14.0)
			draw_line(at + line[0], at + line[1], Color(0.95, 0.3, 0.2), 8.0)
