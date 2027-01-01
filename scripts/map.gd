class_name GameMap
extends Node2D
## Mřížka, cesta a obsazenost dlaždic. Kterou mapu kreslí, říká id (scripts/mapy.gd).

const Art := preload("res://scripts/art.gd")
const Zem := preload("res://scripts/zem.gd")
const Mapy := preload("res://scripts/mapy.gd")
const Fx := preload("res://scripts/fx.gd")
const Castice := preload("res://scripts/castice.gd")
const Zvuk := preload("res://scripts/zvuk.gd")

const TILE := 64
const COLS := 20
const ROWS := 9
## Jak dlouho trvá jeden rozmach sekerou nebo krumpáčem.
const SWING := 0.75
const GEYSER_EVERY := 9.0
const GEYSER_WARN := 1.6
const GEYSER_REACH := 1.3

## Překážka je pryč; kind = "wood", "stone" nebo "ore".
signal cleared_obstacle(kind: String, at: Vector2)
## Překážka se právě rozpadá: kresba a kde stála.
signal broke(kind: String, picture: Texture2D, box: Rect2)
## Gejzír vystříkl.
signal erupted(at: Vector2, reach: float)

var id: String = "udoli"
## Podoba mapy pro tuhle obranu (0 = základní).
var variant: int = 0
var info: Dictionary = Mapy.MAPS["udoli"]
var camp := Rect2()
## Při prohře kreslí stan animace porážky.
var camp_torn := false
var path_tiles: Dictionary = {}
var occupied: Dictionary = {}
## Překážky, které se zrovna zmenšují, aby nelezly přes sousední jednotku (0 až 1).
var _snug: Dictionary = {}
const NEAR := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0)]
## Pole -> obrázek překážky.
var obstacles: Dictionary = {}
## Odstraňované překážky: pole -> kolik sekund ještě zbývá.
var digging: Dictionary = {}
var removed: Array[Vector2i] = []
## Stromy a kameny z výzdoby, které jdou taky odstranit: pole -> velikost kresby.
var _planted: Dictionary = {}
## Zapnutý krumpáč: u překážek je vidět, co stojí.
var marking := false:
	set(value):
		marking = value
		queue_redraw()
var flooded := false

var _water: Dictionary = {}
var _ford: Dictionary = {}
var _bridge: Dictionary = {}
## Osa plynulé řeky v bodech (prázdná = voda po políčkách).
var river := PackedVector2Array()
## Žába zrovna skočila do vody.
var frog_gone := false
var _tunnel: Dictionary = {}
var _tar: Dictionary = {}
var _blocked: Dictionary = {}
## Pod výzdobou se nestaví (uložené jednotky tam ale zůstanou).
var _scenery: Dictionary = {}
var _land: ArrayMesh
## Řeka: pod vodou země, nad ní drobnosti v řečišti. Vodu kreslí shader.
var _top: ArrayMesh
var _over: RefCounted
var _bed: Node2D
var _water_face: MeshInstance2D
var _flow := 0.0
var _flood_shown := 0.0
const RIVER := """
shader_type canvas_item;
uniform sampler2D grain : repeat_enable, filter_linear;
// Posuny vzoru se počítají ve hře a točí se dokola, ať ani po hodině neztratí přesnost.
uniform float warp_a = 0.0;
uniform float warp_b = 0.0;
uniform float long_a = 0.0;
uniform float long_b = 0.0;
uniform float foam_way = 0.0;
uniform float flood = 0.0;
varying float shallow;
float noise(vec2 p) { return texture(grain, p / 64.0).r; }
void vertex() { shallow = COLOR.r; }
void fragment() {
	float x = UV.x;
	float y = UV.y;
	vec2 px = vec2(x * 58.0, y);
	float edge = 1.0 - abs(x);
	float depth = smoothstep(0.0, 0.85, edge + (noise(vec2(x * 3.0, y / 22.0 - warp_a)) - 0.5) * 0.08);
	vec3 col = mix(vec3(0.44, 0.69, 0.72), vec3(0.13, 0.37, 0.59), depth);
	vec2 warp = vec2(noise(px / 38.0 - vec2(0.0, warp_a)), noise(px / 38.0 + vec2(9.0, -warp_b))) * 16.0;
	float n1 = noise(vec2((px.x + warp.x) / 13.0, (y + warp.y) / 52.0 - long_a));
	float n2 = noise(vec2((px.x - warp.x) / 21.0 + 5.0, (y - warp.y) / 80.0 - long_b));
	col += (n1 - 0.5) * 0.10 + (n2 - 0.5) * 0.08;
	col = mix(col, vec3(0.80, 0.94, 0.98), smoothstep(0.66, 0.86, n1 * 0.6 + n2 * 0.5) * 0.55);
	col = mix(col, vec3(0.62, 0.76, 0.70), shallow * 0.45 * (1.0 - flood));
	// Povodeň: brod potemní a zpění se.
	col = mix(col, vec3(0.17, 0.38, 0.55), shallow * flood * 0.7);
	float rush = smoothstep(0.55, 0.8, noise(vec2(x * 5.0, y / 14.0 - foam_way))) * shallow * flood;
	float foam = (1.0 - smoothstep(0.03, 0.17, edge)) * smoothstep(0.35, 0.65, noise(vec2(x * 9.0, y / 11.0 - foam_way)));
	col = mix(col, vec3(0.95, 0.98, 0.97), max(foam, rush * 0.7));
	COLOR = vec4(col, smoothstep(0.0, 0.03, edge));
}
"""
static var _grain: ImageTexture
var _roof: Node2D
## Zvíře ve skále není vidět vůbec, ať je sebevětší: co z něj (i z pruhu životů) zasahuje do tunelu, se nekreslí.
var rock_cover: ShaderMaterial
const COVER := """shader_type canvas_item;
uniform vec4 hole;
uniform float feather = 26.0;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
// Zvíře se u vjezdu plynule ztratí ve tmě, ne uříznuté jako nožem.
void fragment() {
	if (at.y > hole.y && at.y < hole.w) {
		float deep = min(at.x - hole.x, hole.z - at.x);
		COLOR.rgb *= 1.0 - 0.85 * smoothstep(-feather, 0.0, deep);
		COLOR.a *= 1.0 - smoothstep(-feather * 0.5, feather * 0.5, deep);
	}
}
"""
## Překážky, které zrovna kreslí hříčka (naklonění, třesení).
var tucked: Dictionary = {}
## 1..0 po zásahu základny, tábor se třese.
var _shake: float = 0.0
var _clock: float = 0.0
var _redraw_in: float = 0.0
var _geyser_in: float = GEYSER_EVERY


func _init() -> void:
	load_map("udoli")


func load_map(map_id: String, seed_: int = 0) -> void:
	id = map_id if Mapy.MAPS.has(map_id) else "udoli"
	variant = seed_
	info = Mapy.variant(id, seed_)
	var wide := float(info.get("camp_size", 1.5)) * TILE
	camp = Rect2(Vector2(info["camp"][0], info["camp"][1]) * TILE, Vector2(wide, wide))
	path_tiles.clear()
	for route: Array in info["routes"].values():
		for i in range(route.size() - 1):
			var a := Vector2(route[i][0], route[i][1])
			var b := Vector2(route[i + 1][0], route[i + 1][1])
			var from := Vector2i(int(minf(a.x, b.x)) - 1, int(minf(a.y, b.y)) - 1)
			var to := Vector2i(int(maxf(a.x, b.x)) + 1, int(maxf(a.y, b.y)) + 1)
			for x in range(maxi(from.x, 0), mini(to.x, COLS)):
				for y in range(maxi(from.y, 0), mini(to.y, ROWS)):
					path_tiles[Vector2i(x, y)] = true
	_water = Mapy.cells(info, "water")
	_ford = Mapy.cells(info, "ford")
	_bridge = Mapy.cells(info, "bridge")
	river = _spline(info.get("river", []))
	frog_gone = false
	_tunnel = Mapy.cells(info, "tunnel")
	_tar = Mapy.cells(info, "tar")
	_blocked = Mapy.cells(info, "blocked")
	_blocked.merge(Mapy.cells(info, "swamp"))
	_scenery = Mapy.cells(info, "pond_cells")
	for item: Array in info.get("scenery", []):
		_scenery[Vector2i(item[1], item[2])] = true
	_snug.clear()
	obstacles.clear()
	for item: Array in info.get("obstacles", []):
		obstacles[Vector2i(item[1], item[2])] = item[0]
	_planted.clear()
	for item: Array in info.get("scenery", []):
		if Mapy.KIND.has(item[0]):
			obstacles[Vector2i(item[1], item[2])] = item[0]
			_planted[Vector2i(item[1], item[2])] = float(item[3])
	digging.clear()
	removed.clear()
	flooded = false
	if is_inside_tree():
		_build()


func _ready() -> void:
	_build()


func _build() -> void:
	_top = null
	_over = null
	for old: Node in [_bed, _water_face]:
		if old != null:
			old.queue_free()
	_bed = null
	_water_face = null
	_land = _build_land()
	if not river.is_empty():
		_build_water()
	if _roof != null:
		_roof.queue_free()
		_roof = null
	tucked.clear()
	rock_cover = null
	if not _tunnel.is_empty():
		var shader := Shader.new()
		shader.code = COVER
		rock_cover = ShaderMaterial.new()
		rock_cover.shader = shader
		_update_cover()
		# Střecha tunelu se kreslí nad zvířaty, která jím jdou.
		_roof = Node2D.new()
		_roof.draw.connect(_draw_roof)
		add_child(_roof)
	queue_redraw()


func _draw_roof() -> void:
	var low := Vector2i(COLS, ROWS)
	var high := Vector2i.ZERO
	for cell: Vector2i in _tunnel:
		low = low.min(cell)
		high = high.max(cell + Vector2i.ONE)
	var middle := Vector2(low + high) * TILE / 2.0
	var size := Vector2(high - low) * TILE
	if not info.get("tight", false):
		size += Vector2(30, 20)
	_roof.draw_texture_rect(Art.named("tunnel"), Rect2(middle - size / 2.0, size), false)


## Trasa jednoho ze dvou pruhů cesty (lane 0 nebo 1) v lokálních pixelech.
## jitter = o kolik polí ke straně od středu řady, ať nejdou jako po šňůrce.
func lane_points(lane: int, route: String = "main", jitter: float = 0.0) -> PackedVector2Array:
	var list: Array = info["routes"].get(route, info["routes"]["main"])
	var way: Array[Vector2] = []
	for point: Array in list:
		way.append(Vector2(point[0], point[1]))
	var offset := (-0.5 if lane == 0 else 0.5) + jitter
	var points := PackedVector2Array()
	for i in way.size():
		var shift := Vector2.ZERO
		if i > 0:
			shift += (way[i] - way[i - 1]).normalized().orthogonal()
		if i < way.size() - 1:
			var normal := (way[i + 1] - way[i]).normalized().orthogonal()
			# Na rovných koncích se normála nepřičítá dvakrát.
			if not shift.is_equal_approx(normal):
				shift += normal
		points.append((way[i] + shift * offset) * TILE)
	return points


## Kudy půjde další zvíře.
func pick_route(wave: int, flying: bool) -> String:
	var routes: Dictionary = info["routes"]
	# Dva vchody: zvířata se rozdělí.
	if routes.has("second"):
		return "second" if randf() < 0.5 else "main"
	if routes.has("cave") and wave >= 10 and not flying and randf() < 0.2:
		return "cave"
	if routes.has("bridge") and (flooded or randf() < 0.3):
		return "bridge"
	return "main"


## Zvíře vstoupilo na pole: brod a dehet brzdí, v tunelu na něj nikdo nedosáhne.
func apply_terrain(enemy: Enemy, cell: Vector2i) -> void:
	if enemy.data.flying:
		return
	var wet := _ford.has(cell)
	enemy.pace = (enemy.data.water_speed if enemy.data.water_speed > 0.0 else 0.6) if wet else 0.5 if _tar.has(cell) else 1.0
	if enemy.data.dives:
		enemy.dive(wet)
	enemy.covered = _tunnel.has(cell)


func flood(wave: int) -> void:
	flooded = info["routes"].has("bridge") and wave > 0 and wave % 4 == 0
	queue_redraw()


func cell_at(local_pos: Vector2) -> Vector2i:
	return Vector2i((local_pos / TILE).floor())


func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < COLS and cell.y < ROWS


func can_place_unit(cell: Vector2i, saved: bool = false) -> bool:
	return is_inside(cell) and not path_tiles.has(cell) and not occupied.has(cell) \
		and not _water.has(cell) and not _blocked.has(cell) and not obstacles.has(cell) and (saved or not _scenery.has(cell))


func can_place_trap(cell: Vector2i) -> bool:
	return is_inside(cell) and path_tiles.has(cell) and not occupied.has(cell) \
		and not _tunnel.has(cell) and not _blocked.has(cell) and not _tar.has(cell)


# --- Odstraňování překážek ---

func clearing_of(cell: Vector2i) -> Dictionary:
	return Mapy.CLEARING[Mapy.KIND[obstacles[cell]]] if obstacles.has(cell) else {}


func start_clearing(cell: Vector2i) -> void:
	digging[cell] = float(clearing_of(cell)["time"])
	queue_redraw()


## Už odstraněné překážky z uložené hry.
func restore(cleared: Array, running: Array) -> void:
	for item: Variant in cleared:
		if item is Array and item.size() == 2:
			var cell := Vector2i(int(item[0]), int(item[1]))
			if obstacles.erase(cell):
				_scenery.erase(cell)
				removed.append(cell)
	for item: Variant in running:
		if item is Array and item.size() == 3:
			var cell := Vector2i(int(item[0]), int(item[1]))
			if obstacles.has(cell):
				digging[cell] = float(item[2])
	queue_redraw()


func to_save() -> Dictionary:
	var running: Array = []
	for cell: Vector2i in digging:
		running.append([cell.x, cell.y, digging[cell]])
	return {"map": id, "seed": variant, "cleared": removed.map(func(c: Vector2i) -> Array: return [c.x, c.y]), "digging": running}


func _tick_clearing(delta: float) -> void:
	for cell: Vector2i in digging.keys():
		var work: Dictionary = clearing_of(cell)
		var before: float = digging[cell]
		var left := before - delta
		var at := cell_center(cell)
		# Rána jednou za rozmach: třísky, prach nebo jiskry.
		if int(before / SWING) != int(left / SWING) and left > 0.0:
			var kind: String = Mapy.KIND[obstacles[cell]]
			Castice.in_battle({"wood": "chips", "stone": "dust", "ore": "spark", "bush": "leaves"}[kind], at + Vector2(-8, 6), 0.8)
			if kind == "stone":
				Castice.in_battle("hit", at, 0.6)
			Zvuk.play({"wood": "chop", "stone": "knap", "ore": "stake", "bush": "rustle"}[kind], -4.0)
		if left > 0.0:
			digging[cell] = left
			continue
		var done: String = Mapy.KIND[obstacles[cell]]
		digging.erase(cell)
		var look := obstacle_picture(cell)
		broke.emit(done, look[0], look[1])
		obstacles.erase(cell)
		_scenery.erase(cell)
		removed.append(cell)
		# Klidná mapa se sama nepřekresluje.
		queue_redraw()
		Castice.in_battle("dust", at, 1.6)
		Zvuk.play("rustle" if done == "bush" else "fall" if work["tool"] == "axe" else "boom", -6.0)
		cleared_obstacle.emit(done, at)


## Zvíře došlo do tábora.
## Co se právě chvěje po ťuknutí: klíč -> [úhel, posun, měřítko]. Překážka má za klíč své pole,
## ozdoba "d<číslo>", výzdoba "s<číslo>", stan "camp".
var wobbles: Dictionary = {}


## Nakreslí rozhýbanou kresbu (kolem spodku). Vrací false, když se nehýbe.
func _swayed(key: Variant, picture: Texture2D, box: Rect2, tint: Color = Color.WHITE) -> bool:
	if not wobbles.has(key):
		return false
	var move: Array = wobbles[key]
	var pivot := Vector2(box.get_center().x, box.end.y - box.size.y * 0.08)
	draw_set_transform(pivot + move[1], move[0], move[2])
	draw_texture_rect(picture, Rect2(box.position - pivot, box.size), false, tint)
	draw_set_transform(Vector2.ZERO)
	return true


## Co je na poli za povrch: "water", "bridge", "tar", "swamp", "tunnel" nebo "".
func surface(cell: Vector2i) -> String:
	if _water.has(cell) or _ford.has(cell) or Mapy.cells(info, "pond_cells").has(cell):
		return "water"
	if _bridge.has(cell):
		return "bridge"
	if _tar.has(cell):
		return "tar"
	if Mapy.cells(info, "swamp").has(cell):
		return "swamp"
	return "tunnel" if _tunnel.has(cell) else ""


func hit_camp() -> void:
	_shake = 1.0


## Kde na obrazovce skála zrovna je (bojiště se dá posouvat a přibližovat). Nahoře a dole s rezervou,
## ať nevykukuje hlava obra ani jeho životy.
func _update_cover() -> void:
	var low := Vector2i(COLS, ROWS)
	var high := Vector2i.ZERO
	for cell: Vector2i in _tunnel:
		low = low.min(cell)
		high = high.max(cell + Vector2i.ONE)
	var space := get_global_transform() if is_inside_tree() else transform
	var from := space * (Vector2(low) * TILE - Vector2(0, 100))
	var to := space * (Vector2(high) * TILE + Vector2(0, 100))
	rock_cover.set_shader_parameter("hole", Vector4(from.x, from.y, to.x, to.y))
	rock_cover.set_shader_parameter("feather", 26.0 * space.get_scale().x)


func _process(delta: float) -> void:
	if rock_cover != null:
		_update_cover()
	_clock += delta
	_fit_obstacles(delta)
	_run_water(delta)
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 2.0, 0.0)
		queue_redraw()
	if not digging.is_empty():
		_tick_clearing(delta)
	if info.has("geyser"):
		var before := _geyser_in
		_geyser_in -= delta
		var at := Vector2(info["geyser"][0], info["geyser"][1]) * TILE
		if before > GEYSER_WARN and _geyser_in <= GEYSER_WARN:
			Castice.in_battle("splash", at, 0.8)
		if _geyser_in <= 0.0:
			_geyser_in = GEYSER_EVERY
			for k in 3:
				Castice.in_battle("splash", at + Vector2(0, -18.0 * k), 2.0 - k * 0.4)
			Castice.in_battle("smoke", at, 1.6)
			erupted.emit(at, GEYSER_REACH * TILE)
	# Voda, dým a dělníci se hýbou; stačí 15× za sekundu.
	_redraw_in -= delta
	if _redraw_in <= 0.0 and (id != "udoli" or not digging.is_empty()):
		_redraw_in = 0.066
		queue_redraw()


## Kolem stojí jednotka: velký strom se plynule stáhne do svého políčka.
func _fit_obstacles(delta: float) -> void:
	for cell: Vector2i in obstacles:
		var want := 0.0
		for side: Vector2i in NEAR:
			if occupied.has(cell + side):
				want = 1.0
				break
		var now: float = _snug.get(cell, 0.0)
		if now != want:
			_snug[cell] = move_toward(now, want, delta * 5.0)
			queue_redraw()


func _draw() -> void:
	# U řeky leží země a voda v potomcích pod mapou, tady jen to, co je nad hladinou.
	if _top != null:
		draw_mesh(_top, Art.SHEET)
	else:
		draw_mesh(_land, Art.SHEET)
	_draw_water()
	var shift := Vector2(sin(_shake * 40.0) * 5.0 * _shake, 0)
	if not camp_torn:
		var tint := Color.WHITE.lerp(Color(1.8, 0.8, 0.7), _shake)
		if not _swayed("camp", Art.named("camp"), Rect2(camp.position + shift, camp.size), tint):
			draw_texture_rect(Art.named("camp"), Rect2(camp.position + shift, camp.size), false, tint)
	var decor: Array = info.get("decor", [])
	for d in decor.size():
		var item: Array = decor[d]
		var size: float = item[3]
		var area := Rect2(Vector2(item[1], item[2]) * TILE - Vector2(size, size) / 2.0, Vector2(size, size))
		if not _swayed("d%d" % d, Art.named(item[0]), area):
			draw_texture_rect(Art.named(item[0]), area, false)
		if item[0] == "volcano":
			# Ze sopky stoupá dým.
			for i in 4:
				var t := fposmod(_clock * 0.22 + i * 0.25, 1.0)
				Fx.soft(self, Vector2(item[1], item[2]) * TILE + Vector2(sin(t * 5.0 + i) * 12.0 + t * 30.0, -size * 0.24 - t * 80.0), 12.0 + t * 26.0, Color(0.25, 0.22, 0.2, 0.7 * (1.0 - t)))
	if info.has("geyser") and _geyser_in < GEYSER_WARN:
		var at := Vector2(info["geyser"][0], info["geyser"][1]) * TILE
		var k := 1.0 - _geyser_in / GEYSER_WARN
		Fx.ring(self, at, GEYSER_REACH * TILE * k, Color(0.75, 0.93, 1.0, 0.7 * (1.0 - k * 0.5)))
		for i in 5:
			var t := fposmod(_clock * 2.0 + i * 0.2, 1.0)
			Fx.dot(self, at + Vector2((i - 2) * 6.0, -t * 24.0 * k), 3.0, Color(0.85, 0.96, 1.0, 1.0 - t))
	_draw_scenery()
	_draw_obstacles()
	if info.get("dark", false):
		_draw_gloom()


## Temný les: plíživá mlha a oči, které ve tmě mrkají.
func _draw_gloom() -> void:
	for i in 4:
		var t := fposmod(_clock * (0.012 + i % 3 * 0.004) + i * 0.37, 1.0)
		var at := Vector2(-200.0 + t * (COLS * TILE + 400.0), 50.0 + (i * 223) % (ROWS * TILE - 100) + sin(_clock * 0.3 + i) * 18.0)
		draw_texture_rect(Art.named("fx_soft"), Rect2(at - Vector2(150, 46), Vector2(300, 92)), false, Color(0.62, 0.72, 0.78, 0.1 * sin(PI * t)))
	var rng := RandomNumberGenerator.new()
	rng.seed = info["seed"]
	for i in 4:
		var cell := Vector2i(rng.randi() % COLS, rng.randi() % ROWS)
		if path_tiles.has(cell) or obstacles.has(cell) or obstacles.has(cell + Vector2i.DOWN) or occupied.has(cell):
			continue
		var beat := fposmod(_clock * 0.16 + rng.randf(), 1.0)
		if beat > 0.45 or (beat > 0.2 and beat < 0.23):
			continue
		var at := cell_center(cell) + Vector2(rng.randf_range(-14, 14), rng.randf_range(-14, 14))
		var color := Color(1.0, 0.25, 0.18) if i % 3 else Color(0.55, 1.0, 0.45)
		for side in [-1, 1]:
			Fx.soft(self, at + Vector2(side * 5.0, 0), 6.0, Color(color, 0.55))
			Fx.dot(self, at + Vector2(side * 5.0, 0), 2.0, color)


## Stromy a drobnosti v koutech, každá uprostřed svého políčka.
func _draw_scenery() -> void:
	var scenery: Array = info.get("scenery", [])
	for i in scenery.size():
		var item: Array = scenery[i]
		if Mapy.KIND.has(item[0]):
			# Ty, co jdou odstranit, se kreslí s překážkami.
			continue
		var size: float = item[3]
		var at := cell_center(Vector2i(item[1], item[2]))
		if not item[0] in ["deco_lily", "deco_log"]:
			Fx.soft(self, at + Vector2(0, size * 0.36), size * 0.34, Color(0, 0, 0, 0.3))
		var area := Rect2(at - Vector2.ONE * size / 2.0, Vector2.ONE * size)
		if not _swayed("s%d" % i, Art.named(item[0]), area):
			draw_texture_rect(Art.named(item[0]), area, false)


## Nejbližší pole, kam se smí stavět (pro jednotku uloženou tam, kde dnes roste strom).
func free_near(cell: Vector2i) -> Vector2i:
	if not _scenery.has(cell):
		return cell
	for ring in range(1, 6):
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var at := cell + Vector2i(x, y)
				if can_place_unit(at):
					return at
	return cell


## Nejbližší volné pole pro jednotku; (-1, -1) = žádné.
func nearest_free(cell: Vector2i) -> Vector2i:
	for ring in range(1, COLS):
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if can_place_unit(cell + Vector2i(x, y)):
					return cell + Vector2i(x, y)
	return Vector2i(-1, -1)


## Hladká křivka přes body řeky, vzorek po pár bodech.
static func _spline(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	if points.size() < 2:
		return out
	var p := PackedVector2Array()
	for item: Array in points:
		p.append(Vector2(item[0], item[1]) * TILE)
	for i in p.size() - 1:
		var a := p[maxi(i - 1, 0)]
		var d := p[mini(i + 2, p.size() - 1)]
		var steps := maxi(int(p[i].distance_to(p[i + 1]) / 5.0), 1)
		for k in steps:
			out.append(p[i].cubic_interpolate(p[i + 1], a, d, float(k) / steps))
	out.append(p[p.size() - 1])
	return out


## Jak moc je v téhle výšce brod (0 až 1), s pozvolným přechodem.
func _shallow(y: float) -> float:
	if _ford.is_empty():
		return 0.0
	var top := 1e9
	var bottom := -1e9
	for cell: Vector2i in _ford:
		top = minf(top, cell.y * TILE)
		bottom = maxf(bottom, (cell.y + 1) * TILE)
	return smoothstep(top - 26.0, top + 14.0, y) * (1.0 - smoothstep(bottom - 14.0, bottom + 26.0, y))


func _build_river(zem: RefCounted, rng: RandomNumberGenerator) -> void:
	# Břeh a mokrý písek: každá vrstva jeden hladký pás. Vodu nad nimi kreslí shader.
	for layer: Array in [[140.0, Color(0.82, 0.71, 0.46), Color(0.86, 0.76, 0.52)], [126.0, Color(0.66, 0.57, 0.38), Color(0.72, 0.64, 0.45)]]:
		for i in river.size():
			var wide: float = layer[0] + sin(i * 0.21) * 5.0 + sin(i * 0.077 + 2.0) * 4.0
			zem.put("fx_dot", river[i], Vector2(wide, wide), (layer[1] as Color).lerp(layer[2], _shallow(river[i].y)))
	var top := Zem.new()
	for i in range(3, river.size() - 3, 2):
		var side := (river[i + 1] - river[i - 1]).normalized().orthogonal()
		var shallow := _shallow(river[i].y)
		if shallow > 0.5:
			# Brod: kameny pod hladinou.
			if rng.randf() < 0.75:
				var size := rng.randf_range(9, 19)
				top.put("fx_pebble%d" % (i % 2), river[i] + side * rng.randf_range(-48, 48), Vector2(size, size * 0.72), Color(1, 1, 1, 0.85))
		elif i % 16 == 5 and not _bridge.has(cell_at(river[i])):
			var out := 1.0 if (i / 16) % 2 == 0 else -1.0
			top.put("deco_reed", river[i] + side * out * 55.0 + Vector2(0, -12), Vector2(56, 56))
		elif i % 14 == 1:
			var size := rng.randf_range(10, 17)
			top.put("fx_pebble%d" % (i % 2), river[i] + side * (63.0 if i % 28 == 1 else -63.0), Vector2(size, size * 0.75))
	for spot: Array in [[0.34, -27.0, 56.0], [0.40, 25.0, 46.0], [0.47, -20.0, 40.0], [0.90, 22.0, 52.0]]:
		var i := int(river.size() * spot[0])
		if i < river.size() and _shallow(river[i].y) < 0.3:
			top.put("deco_lily", river[i] + Vector2(spot[1], 0), Vector2(spot[2], spot[2]))
	_over = top


## Nahodilý, ale navazující vzor pro vodu: 64 × 64 polí šumu.
static func _noise_grain() -> ImageTexture:
	if _grain != null:
		return _grain
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var knots := PackedFloat32Array()
	for i in 64 * 64:
		knots.append(rng.randf())
	var image := Image.create(256, 256, false, Image.FORMAT_L8)
	for py in 256:
		for px in 256:
			var x := px / 4.0
			var y := py / 4.0
			var ix := int(x)
			var iy := int(y)
			var fx := smoothstep(0.0, 1.0, x - ix)
			var fy := smoothstep(0.0, 1.0, y - iy)
			var v := lerpf(lerpf(knots[iy * 64 + ix], knots[iy * 64 + (ix + 1) % 64], fx),
					lerpf(knots[(iy + 1) % 64 * 64 + ix], knots[(iy + 1) % 64 * 64 + (ix + 1) % 64], fx), fy)
			image.set_pixel(px, py, Color(v, v, v))
	_grain = ImageTexture.create_from_image(image)
	return _grain


func _build_water() -> void:
	_bed = Node2D.new()
	_bed.show_behind_parent = true
	var ground := _land
	var bed := _bed
	bed.draw.connect(func() -> void: bed.draw_mesh(ground, Art.SHEET))
	add_child(_bed)
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var along := 0.0
	for i in river.size():
		if i > 0:
			along += river[i].distance_to(river[i - 1])
		var side := (river[mini(i + 2, river.size() - 1)] - river[maxi(i - 2, 0)]).normalized().orthogonal()
		var half := (114.0 + sin(i * 0.21) * 5.0 + sin(i * 0.077 + 2.0) * 4.0) * 0.5
		for k: float in [-1.0, 1.0]:
			verts.append(river[i] + side * k * half)
			uvs.append(Vector2(k, along))
			colors.append(Color(_shallow(river[i].y), 0, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	var shader := Shader.new()
	shader.code = RIVER
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("grain", _noise_grain())
	_water_face = MeshInstance2D.new()
	_water_face.mesh = mesh
	_water_face.material = paint
	_water_face.show_behind_parent = true
	add_child(_water_face)
	_flood_shown = 1.0 if flooded else 0.0
	_run_water(0.0)


## Posuv vody: za povodně teče rychleji a brod se plynule zavře.
func _run_water(delta: float) -> void:
	if _water_face == null:
		return
	_flow += delta * (1.7 if flooded else 1.0)
	_flood_shown = move_toward(_flood_shown, 1.0 if flooded else 0.0, delta * 0.7)
	var paint := _water_face.material as ShaderMaterial
	for item: Array in [["warp_a", 0.8], ["warp_b", 0.6], ["long_a", 48.0 / 52.0], ["long_b", 27.0 / 80.0], ["foam_way", 20.0 / 11.0]]:
		paint.set_shader_parameter(item[0], fposmod(_flow * float(item[1]), 64.0))
	paint.set_shader_parameter("flood", _flood_shown)


## Tůňka, ve které číhá aligátor: kalnější než řeka, s rákosím.
func _build_lair(zem: RefCounted, middle: Vector2) -> void:
	var blobs := [[Vector2(-1, -14), Vector2(98, 130)], [Vector2(1, 2), Vector2(106, 140)], [Vector2(0, 20), Vector2(104, 132)]]
	for pass_: Array in [[1.13, Color(0.6, 0.45, 0.26)], [1.02, Color(0.84, 0.74, 0.5)], [0.9, Color(0.4, 0.61, 0.62)], [0.62, Color(0.19, 0.41, 0.52)]]:
		for blob: Array in blobs:
			zem.put("fx_dot", middle + blob[0], (blob[1] as Vector2) * float(pass_[0]), pass_[1])
	for blob: Array in blobs:
		zem.put("fx_soft", middle + blob[0], (blob[1] as Vector2) * 0.6, Color(0.05, 0.14, 0.2, 0.55))
	for spot: Array in [[Vector2(-40, 48), 46.0], [Vector2(36, 62), 40.0], [Vector2(-40, -34), 38.0]]:
		zem.put("deco_reed", middle + spot[0], Vector2(spot[1], spot[1]))
	zem.put("deco_lily", middle + Vector2(20, 34), Vector2(28, 28))


## Drobnosti na zemi: suchá tráva, hrstky kamínků, klacíky a kvítky.
func _build_litter(zem: RefCounted, rng: RandomNumberGenerator, full: Rect2) -> void:
	for i in 70:
		var at := Vector2(rng.randf() * full.size.x, rng.randf() * full.size.y)
		var cell := cell_at(at)
		if path_tiles.has(cell) or _water.has(cell) or _ford.has(cell) or _bridge.has(cell) or _water.has(cell_at(at + Vector2(40, 0))) or _water.has(cell_at(at - Vector2(40, 0))):
			continue
		match i % 3:
			0:
				for k in 3:
					zem.put("fx_tuft%d" % (k % 3), at + Vector2(k * 9 - 9, (k % 2) * 4), Vector2(20, 15), Color(1.0, 0.86, 0.45))
			1:
				for k in 4:
					var size := rng.randf_range(5, 10)
					zem.put("fx_pebble%d" % (k % 2), at + Vector2(rng.randf_range(-13, 13), rng.randf_range(-8, 8)), Vector2(size, size * 0.75))
			2:
				for k in 4:
					zem.put("fx_dot", at + Vector2(rng.randf_range(-12, 12), rng.randf_range(-8, 8)), Vector2(5, 5), Color(0.98, 0.93, 0.7) if k % 2 else Color(0.93, 0.55, 0.3))


## Co plave nad hladinou. Samotný proud i povodeň kreslí shader.
func _draw_river() -> void:
	if info.has("frog") and not frog_gone:
		var at := Vector2(info["frog"][0], info["frog"][1]) * TILE
		draw_texture_rect(Art.named("deco_lily"), Rect2(at - Vector2(19, 13), Vector2(38, 38)), false)
		draw_frog(self, at, 1.0, 1.0 + 0.08 * maxf(sin(_clock * 2.6), 0.0))


static func draw_frog(on: CanvasItem, at: Vector2, grow: float, puff: float) -> void:
	var green := Color(0.36, 0.62, 0.2)
	var dark := Color(0.12, 0.2, 0.08)
	for side in [-1.0, 1.0]:
		on.draw_circle(at + Vector2(side * 9.0, 5.0) * grow, 5.5 * grow, dark)
		on.draw_circle(at + Vector2(side * 9.0, 5.0) * grow, 4.0 * grow, green)
	on.draw_circle(at, 10.5 * grow, dark)
	on.draw_circle(at, 9.0 * grow, green)
	on.draw_circle(at + Vector2(0, 4.0) * grow, 4.5 * grow * puff, Color(0.82, 0.85, 0.5))
	for side in [-1.0, 1.0]:
		var eye: Vector2 = at + Vector2(side * 5.0, -7.0) * grow
		on.draw_circle(eye, 4.6 * grow, dark)
		on.draw_circle(eye, 3.4 * grow, Color(0.95, 0.9, 0.55))
		on.draw_circle(eye, 1.7 * grow, dark)


func _draw_water() -> void:
	var square := Vector2(TILE, TILE)
	if not river.is_empty():
		_draw_river()
	for cell: Vector2i in _water if river.is_empty() else {}:
		var at := Vector2(cell) * TILE
		var wave := sin(_clock * 1.6 + cell.x * 1.3 + cell.y * 0.9)
		draw_line(at + Vector2(14 + wave * 6.0, 22), at + Vector2(30 + wave * 6.0, 22), Color(0.82, 0.94, 1.0, 0.55), 2.5)
		draw_line(at + Vector2(36 - wave * 6.0, 46), at + Vector2(50 - wave * 6.0, 46), Color(0.82, 0.94, 1.0, 0.4), 2.0)
	for cell: Vector2i in _ford if river.is_empty() else {}:
		var at := Vector2(cell) * TILE
		if flooded:
			draw_rect(Rect2(at, square), Color(0.2, 0.43, 0.62, 0.88))
		for i in 3:
			var t := fposmod(_clock * (1.4 if flooded else 0.5) + i * 0.33 + cell.x * 0.2, 1.0)
			var y := 10.0 + i * 20.0
			draw_line(at + Vector2(6 + sin(t * TAU) * 5.0, y + t * 8.0), at + Vector2(30 + sin(t * TAU) * 5.0, y + t * 8.0), Color(0.9, 0.97, 1.0, 0.7 * sin(PI * t)), 2.0)
	for cell: Vector2i in _tar:
		var t := fposmod(_clock * 0.45 + cell.x * 0.37 + cell.y * 0.61, 1.0)
		var at := Vector2(cell) * TILE + Vector2(16 + (cell.x * 23 + cell.y * 11) % 32, 16 + (cell.x * 7 + cell.y * 29) % 32)
		Fx.dot(self, at, 2.0 + 6.0 * t, Color(0.28, 0.23, 0.2, 1.0 - t * t))
		Fx.dot(self, at + Vector2(-2, -2) * t, 1.0 + 1.5 * t, Color(0.75, 0.7, 0.8, 0.8 * (1.0 - t)))


## [obrázek, obdélník, posun stínu] překážky na poli.
const ROCK_LOOKS := ["rock", "rock_b", "rock_c", "kamen_a", "kamen_b", "kamen_c"]


func obstacle_picture(cell: Vector2i) -> Array:
	var art: String = obstacles[cell]
	var planted := _planted.has(cell)
	var size: float = _planted[cell] if planted else Mapy.SIZE[art]
	# U kraje mapy menší, ať koruna nezmizí pod lištou ani za okrajem.
	var edge := cell.x == 0 or cell.x == COLS - 1 or cell.y == 0 or cell.y == ROWS - 1
	if edge:
		size = minf(size, 70.0)
	# Kde má všechno sedět do čtverců, nesmí kresba z políčka přečnívat.
	var tight: bool = info.get("tight", false)
	if tight:
		size = minf(size, float(TILE))
	# Spodek kresby sedí u spodku pole, koruny stromů přesahují nahoru.
	# Stromy z výzdoby zůstávají uprostřed políčka, ať nepřečnívají přes okraj.
	var corner := Vector2(-size / 2.0, -size / 2.0 if planted or tight else 30.0 - size * 0.88)
	if edge and cell.y == ROWS - 1:
		corner.y = minf(corner.y, 34.0 - size)
	var shade := Vector2(0, size * 0.36) if planted or tight else Vector2(0, 22)
	var look := art if planted else Art.varied(art, cell)
	# V Brodě je holý strom vždy ten s dutinou.
	if art == "drytree" and id == "brod":
		look = "drytree_c"
	var snug: float = _snug.get(cell, 0.0)
	if snug > 0.0 and size > TILE:
		var small := float(TILE)
		corner = corner.lerp(Vector2(-small / 2.0, -small / 2.0), snug)
		shade = shade.lerp(Vector2(0, small * 0.36), snug)
		size = lerpf(size, small, snug)
	# Balvan má na bojišti šest podob, pořád stejnou na stejném místě; počet balvanů se nemění.
	if art == "rock":
		look = ROCK_LOOKS[posmod(hash(Vector3i(cell.x, cell.y, int(info["seed"]))), ROCK_LOOKS.size())]
	return [Art.named(look), Rect2(cell_center(cell) + corner, Vector2(size, size)), shade]


func _draw_obstacles() -> void:
	var order: Array = obstacles.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y)
	var font := ThemeDB.fallback_font
	for cell: Vector2i in order:
		var at := cell_center(cell)
		var busy := digging.has(cell)
		if not tucked.has(cell):
			var shake := 0.0
			if busy:
				var phase := fposmod(float(digging[cell]) / SWING, 1.0)
				shake = sin(phase * 40.0) * 3.0 * maxf(0.0, 1.0 - (1.0 - phase) * 5.0)
			var picture := obstacle_picture(cell)
			var box: Rect2 = picture[1]
			Fx.soft(self, at + picture[2], box.size.x * 0.32, Color(0, 0, 0, 0.3))
			box.position.x += shake
			if not _swayed(cell, picture[0], box):
				draw_texture_rect(picture[0], box, false)
		if busy:
			var work: Dictionary = clearing_of(cell)
			var step := fposmod(1.0 - float(digging[cell]) / SWING, 1.0)
			var frame := 0 if step < 0.45 else 1 if step < 0.65 else 2
			# Seká jen nářadí a celé se vejde do políčka, ať neleze do jednotky vedle.
			draw_texture_rect(Art.named("dig_%s_%d" % [work["tool"], frame]), Rect2(at - Vector2(32, 32), Vector2(64, 64)), false)
		elif marking:
			var work: Dictionary = clearing_of(cell)
			draw_circle(at + Vector2(17, -17), 13.0, Color(0.08, 0.09, 0.08, 0.9))
			draw_texture_rect(Art.named("ico_axe" if work["tool"] == "axe" else "ico_pickaxe"), Rect2(at + Vector2(7, -27), Vector2(20, 20)), false)
			var price := str(work["cost"])
			draw_string_outline(font, at + Vector2(-27, 27), price, HORIZONTAL_ALIGNMENT_RIGHT, 30, 19, 8, Color(0.06, 0.06, 0.05))
			draw_string(font, at + Vector2(-27, 27), price, HORIZONTAL_ALIGNMENT_RIGHT, 30, 19, Color(1.0, 0.9, 0.55))
			draw_texture_rect(Art.named("ico_food"), Rect2(at + Vector2(5, 11), Vector2(18, 18)), false)


## Země, cesta a drobnosti; nemění se, proto jedna síť.
func _build_land() -> ArrayMesh:
	var zem := Zem.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = info["seed"]
	var full := Rect2(0, 0, COLS * TILE, ROWS * TILE)
	var blots: Array = []
	for i in 46:
		var at := Vector2(rng.randf() * full.size.x, rng.randf() * full.size.y)
		var size := rng.randf_range(120, 300)
		blots.append([at, Vector2(size, size * 0.7), Color(Color(info["blot"][i % 2]), 0.3)])
	zem.cover(full, Color(info["ground"]), blots)
	# Vyšlapaný, světlejší střed cesty.
	var worn: Array = []
	for route: Array in info["routes"].values():
		for i in route.size() - 1:
			var a := Vector2(route[i][0], route[i][1])
			var b := Vector2(route[i + 1][0], route[i + 1][1])
			var length := a.distance_to(b)
			for k in int(length * 1.5):
				worn.append([a.lerp(b, k / (length * 1.5)) * TILE, Vector2(150, 150), Color(Color(info["worn"]), 0.16)])
	var edge := Color(info["edge"])
	for cell: Vector2i in path_tiles:
		var rect := Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))
		zem.cover(rect, Color(info["path"]), worn)
		# Okraj cesty tam, kde sousedí zem.
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if is_inside(cell + side) and not path_tiles.has(cell + side):
				var along := Vector2(6, TILE) if side.x != 0 else Vector2(TILE, 6)
				zem.box(Rect2(rect.get_center() + Vector2(side) * (TILE / 2.0 - 3.0) - along / 2.0, along), edge)
		# Vnitřní roh: okraje sousedních dlaždic se tu jinak nepotkají.
		for corner: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			if path_tiles.has(cell + Vector2i(corner.x, 0)) and path_tiles.has(cell + Vector2i(0, corner.y)) and is_inside(cell + corner) and not path_tiles.has(cell + corner):
				zem.box(Rect2(rect.get_center() + Vector2(corner) * (TILE / 2.0 - 3.0) - Vector2(3, 3), Vector2(6, 6)), edge)
	# Voda s pískovým břehem.
	var square := Vector2(TILE, TILE)
	if not river.is_empty():
		_build_litter(zem, rng, full)
		_build_river(zem, rng)
	for cell: Vector2i in _water if river.is_empty() else {}:
		var rect := Rect2(Vector2(cell) * TILE, square)
		zem.box(rect, Color(0.27, 0.56, 0.75))
		zem.put("fx_soft", rect.get_center(), Vector2(96, 96), Color(0.14, 0.36, 0.6, 0.5))
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + side
			if is_inside(next) and not (_water.has(next) or _ford.has(next) or _bridge.has(next)):
				var along := Vector2(9, TILE) if side.x != 0 else Vector2(TILE, 9)
				zem.box(Rect2(rect.get_center() + Vector2(side) * (TILE / 2.0 - 4.5) - along / 2.0, along), Color(0.82, 0.72, 0.46))
		for corner: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			var wet := func(at: Vector2i) -> bool: return _water.has(at) or _ford.has(at) or _bridge.has(at)
			if wet.call(cell + Vector2i(corner.x, 0)) and wet.call(cell + Vector2i(0, corner.y)) and is_inside(cell + corner) and not wet.call(cell + corner):
				zem.box(Rect2(rect.get_center() + Vector2(corner) * (TILE / 2.0 - 4.5) - Vector2(4.5, 4.5), Vector2(9, 9)), Color(0.82, 0.72, 0.46))
	# Brod: mělká voda s oblázky.
	for cell: Vector2i in _ford if river.is_empty() else {}:
		var rect := Rect2(Vector2(cell) * TILE, square)
		zem.box(rect, Color(0.36, 0.6, 0.72, 0.72))
		for i in 7:
			var at := rect.position + Vector2(rng.randf_range(8, 56), rng.randf_range(8, 56))
			var size := rng.randf_range(12, 20)
			zem.put("fx_pebble%d" % (i % 2), at, Vector2(size, size * 0.75))
	# Most z prken. Nad řekou patří nad vodu.
	var deck: RefCounted = _over if _over != null else zem
	for cell: Vector2i in _bridge:
		var rect := Rect2(Vector2(cell) * TILE, square)
		deck.box(rect, Color(0.4, 0.26, 0.14))
		for i in 5:
			deck.box(Rect2(rect.position + Vector2(i * 13 + 1, 0), Vector2(10, TILE)), Color(0.63, 0.44, 0.24) if i % 2 else Color(0.57, 0.39, 0.21))
		for side in [-1, 1]:
			if not _bridge.has(cell + Vector2i(0, side)):
				deck.box(Rect2(Vector2(rect.position.x, rect.get_center().y + side * (TILE / 2.0 - 3.0) - 3.0), Vector2(TILE, 6)), Color(0.32, 0.2, 0.1))
	if not _tar.is_empty():
		var pit := Vector2.ZERO
		for cell: Vector2i in _tar:
			pit += cell_center(cell) / _tar.size()
		zem.put("fx_soft", pit, Vector2(210, 196), Color(0.08, 0.06, 0.05, 0.85))
		for blob: Array in [[Vector2(0, 0), Vector2(128, 116)], [Vector2(-30, -26), Vector2(70, 62)], [Vector2(32, -18), Vector2(66, 70)],
				[Vector2(24, 34), Vector2(74, 56)], [Vector2(-34, 28), Vector2(62, 58)]]:
			zem.put("fx_dot", pit + blob[0], blob[1], Color(0.1, 0.075, 0.06))
		zem.put("fx_soft", pit + Vector2(-18, -22), Vector2(70, 40), Color(0.55, 0.5, 0.62, 0.55))
	if not _tunnel.is_empty():
		# Kde střecha sedí přesně do políček, tmavá plocha pod ní jen přesahovala.
		if not info.get("tight", false):
			for cell: Vector2i in _tunnel:
				zem.box(Rect2(Vector2(cell) * TILE, square), Color(0.08, 0.06, 0.05, 0.55))
	for cell: Vector2i in Mapy.cells(info, "swamp"):
		var middle := cell_center(cell)
		zem.put("fx_soft", middle, Vector2(116, 116), Color(0.05, 0.13, 0.11, 0.95))
		zem.put("fx_dot", middle + Vector2(2, 3), Vector2(54, 44), Color(0.07, 0.17, 0.13))
		for i in 3:
			var at := middle + Vector2(rng.randf_range(-18, 18), rng.randf_range(-14, 14))
			var size := rng.randf_range(5, 10)
			zem.put("fx_dot", at, Vector2(size, size * 0.8), Color(0.36, 0.55, 0.3, 0.8))
	if info.get("murky", false):
		var middle := Vector2.ZERO
		for spot: Array in info["pond_cells"]:
			middle += (Vector2(spot[0], spot[1]) + Vector2(0.5, 0.5)) * TILE / info["pond_cells"].size()
		zem.put("pond_mud", middle + Vector2(0, -2) * 0.92, Vector2(147, 147), Color.WHITE)
	elif info.has("pond"):
		var murky := false
		var shades := [Color(0.5, 0.42, 0.24), Color(0.34, 0.4, 0.19), Color(0.25, 0.38, 0.17)] if murky else [Color(0.82, 0.72, 0.46), Color(0.5, 0.7, 0.72), Color(0.27, 0.56, 0.75)]
		for pass_: Array in [[1.22, shades[0]], [1.06, shades[1]], [0.92, shades[2]]]:
			for blob: Array in info["pond"]:
				zem.put("fx_dot", Vector2(blob[0], blob[1]) * TILE, Vector2(blob[2], blob[3]) * pass_[0], pass_[1])
		for blob: Array in info["pond"]:
			zem.put("fx_soft", Vector2(blob[0], blob[1]) * TILE, Vector2(blob[2], blob[3]) * 0.8, Color(0.1, 0.18, 0.08, 0.7) if murky else Color(0.14, 0.36, 0.6, 0.6))
	# Trsy květin na louce.
	if info.has("scenery"):
		for i in 34:
			var middle := Vector2(rng.randf() * full.size.x, rng.randf() * full.size.y)
			var color: Color = [Color(0.98, 0.95, 0.85), Color(1.0, 0.84, 0.3), Color(0.93, 0.5, 0.55), Color(0.65, 0.6, 0.95)][i % 4]
			for k in 6:
				var at := middle + Vector2(rng.randf_range(-24, 24), rng.randf_range(-15, 15))
				var cell := cell_at(at)
				if path_tiles.has(cell) or _scenery.has(cell) or not is_inside(cell):
					continue
				zem.put("fx_dot", at + Vector2(0, 3), Vector2(3, 6), Color(0.2, 0.36, 0.14))
				zem.put("fx_dot", at, Vector2(8, 7), color)
				zem.put("fx_dot", at, Vector2(3, 3), Color(0.85, 0.6, 0.15))
	if info.get("dark", false):
		# Ztemnělé okraje.
		for x in 11:
			for y in [-20.0, full.size.y + 20.0]:
				zem.put("fx_soft", Vector2(x * full.size.x / 10.0, y), Vector2(280, 190), Color(0.02, 0.01, 0.04, 0.75))
		for y in 5:
			for x in [-20.0, full.size.x + 20.0]:
				zem.put("fx_soft", Vector2(x, y * full.size.y / 4.0), Vector2(190, 280), Color(0.02, 0.01, 0.04, 0.75))
	# Slabá mřížka, ať je vidět, kam se staví.
	for x in range(1, COLS):
		zem.box(Rect2(x * TILE - 0.5, 0, 1, full.size.y), Color(0, 0, 0, 0.07))
	for y in range(1, ROWS):
		zem.box(Rect2(0, y * TILE - 0.5, full.size.x, 1), Color(0, 0, 0, 0.07))
	if info.has("lair"):
		_build_lair(zem, Vector2(info["lair"][0], info["lair"][1]) * TILE)
	var wet := func(at: Vector2) -> bool:
		var cell := cell_at(at)
		return path_tiles.has(cell) or _water.has(cell) or _blocked.has(cell) or _bridge.has(cell) or (info.has("pond") and Mapy.cells(info, "pond_cells").has(cell))
	for i in 150:
		var at := Vector2(rng.randf() * full.size.x, rng.randf() * full.size.y)
		if path_tiles.has(cell_at(at)):
			if not (info.get("dark", false) or _ford.has(cell_at(at)) or _bridge.has(cell_at(at)) or _tar.has(cell_at(at))):
				var size := rng.randf_range(7, 12)
				zem.put("fx_pebble%d" % (i % 2), at, Vector2(size, size * 0.8))
		elif info["tufts"] and not wet.call(at) and not wet.call(at + Vector2(0, 14)):
			var size := rng.randf_range(15, 23)
			zem.put("fx_tuft%d" % (i % 3), at, Vector2(size, size * 0.76), Color.WHITE, i % 4 < 2)
			if i % 6 == 0 and not wet.call(at + Vector2(28, 14)):
				zem.put("fx_flower%d" % (i % 3), at + Vector2(16, 4), Vector2(15, 14))
	# Odkud zvířata přicházejí: tma na kraji.
	for route: Array in info["routes"].values():
		if route[0][0] == 0:
			zem.put("fx_soft", Vector2(-6, route[0][1] * TILE), Vector2(90, 210), Color(0.05, 0.05, 0.04, 0.95))
	if _over != null:
		_top = _over.mesh()
	return zem.mesh()
