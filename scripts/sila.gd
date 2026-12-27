extends Control
## Proužek vedle tlačítek: poškození a dosah teď a po vylepšení, tečky = úroveň.
## Rychlost útoku se ukáže, jen když se mění (po vývoji).

const Art := preload("res://scripts/art.gd")
const CREAM := Color(0.96, 0.93, 0.84)
const GREEN := Color(0.55, 0.9, 0.35)
const GOLD := Color(1.0, 0.8, 0.27)
const RED := Color(1.0, 0.45, 0.38)
const WOOD := Color(0.75, 0.55, 0.28)
const SIZE := 30

## Skupiny [ikonka, hodnota teď, hodnota potom (nebo ""), jestli klesne].
var _groups: Array = []
var _level := 1
var _max := 4
var _stars := 0
## Do které tečky je zeleně (kolik přibude).
var _green := 0
## Obrázek toho, na co se jednotka nebo past změní (null = zůstane).
var _becomes: Texture2D


func _ready() -> void:
	custom_minimum_size = Vector2(360, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Kolik střel letí najednou v průměru (síť, rakety).
static func salvo(data: UnitData) -> float:
	return Unit.salvo_of(data)


## Poškození celým číslem, od 0,4 se zaokrouhluje nahoru.
static func number(value: float) -> String:
	return str(floori(value + 0.6001))


static func reach_number(tiles: float) -> String:
	return ("%.1f" % tiles).trim_suffix(".0").replace(".", ",")


static func speed_number(cooldown: float) -> String:
	return reach_number(1.0 / cooldown) + "/s"


## [poškození, dosah, rychlost útoku] jednotky na bojišti.
static func stats(unit: Unit) -> Array:
	return [number(unit.damage() * salvo(unit.data)), reach_number(unit.attack_range()), speed_number(unit.data.cooldown / Unit.haste_of(unit.data, unit.level, unit.stars))]


## Totéž pro jednotku, která se teprve bude stavět.
static func stats_of(data: UnitData) -> Array:
	var unit := Unit.new()
	unit.data = data
	var result := stats(unit)
	unit.free()
	return result


## 0 = meč (poškození), 1 = kruh se středem (dosah), 2 = blesk (rychlost útoku).
static func icon(on: CanvasItem, kind: int, at: Vector2) -> void:
	if kind == 0:
		on.draw_line(at + Vector2(-12, 11), at + Vector2(11, -12), Color(0.85, 0.86, 0.87), 6.0, true)
		on.draw_line(at + Vector2(-12, 1), at + Vector2(-2, 11), WOOD, 5.0, true)
		on.draw_circle(at + Vector2(-13, 12), 3.5, WOOD)
	elif kind == 1:
		on.draw_arc(at, 13, 0, TAU, 32, CREAM, 3.0, true)
		on.draw_circle(at, 4, CREAM)
	elif kind == 3:
		# Tlapa v bahně: o kolik zvíře zpomalí.
		on.draw_texture_rect(Art.named("ico_paw"), Rect2(at - Vector2(21, 21), Vector2(42, 42)), false)
	else:
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(3, -15), at + Vector2(-10, 3), at + Vector2(-1, 3),
			at + Vector2(-4, 15), at + Vector2(10, -4), at + Vector2(1, -4)]), GOLD)


func show_unit(unit: Unit, evolving: bool = false) -> void:
	var data := unit.data
	var next := data.evolves_to as UnitData
	_level = unit.level
	_max = data.max_level
	_stars = unit.stars
	_green = unit.level + 1
	_becomes = null
	var now := stats(unit)
	var damage := unit.damage() * salvo(data)
	_groups = [[0, now[0], "", false], [1, now[1], "", false]]
	if unit.can_upgrade() and not (evolving and next != null):
		# Kolik to bude po dalším vylepšení (i s tím, co vyzkoumala knihovna).
		var factor := damage / Unit.power_of(data, unit.steps())
		_groups[0][2] = number(factor * Unit.power_of(data, unit.steps() + 1))
		if data.projectile_speed <= 0.0:
			# Zblízka: šipka i hvězda přidají i rychlost, ne dosah.
			var level := 1 if unit.star_next() else unit.level + 1
			var rank := unit.stars + 1 if unit.star_next() else unit.stars
			_groups.append([2, now[2], speed_number(data.cooldown / Unit.haste_of(data, level, rank)), false])
			if unit.star_next():
				_groups[1][2] = reach_number(unit.attack_range() + Unit.STAR_REACH * Unit.boost_of(data))
		elif unit.stars == 0 and not unit.star_next():
			_groups[1][2] = reach_number(unit.attack_range() + data.range_per_level * Unit.boost_of(data))
	elif next != null and unit.stars == 0:
		# Vývoj (nebo už není co vylepšit): tohle bude mít po něm. Co klesne, je červeně.
		var bonus := unit.damage() / (data.damage * Unit.power_of(data, unit.steps()))
		var after := next.damage * bonus * salvo(next)
		var reach := next.attack_range * Unit.boost_of(next)
		_groups[0][2] = number(after)
		_groups[0][3] = after < damage - 0.05
		_groups[1][2] = reach_number(reach)
		_groups[1][3] = reach < unit.attack_range() - 0.05
		var pause: float = next.cooldown / Unit.haste_of(next, 1, unit.stars)
		var before := data.cooldown / Unit.haste_of(data, unit.level, unit.stars)
		if not is_equal_approx(pause, before):
			_groups.append([2, now[2], speed_number(pause), pause > before])
	# Zblízka je na vrcholu vidět i rychlost útoku.
	if _groups.size() == 2 and not unit.can_upgrade() and data.projectile_speed <= 0.0:
		_groups.append([2, now[2], "", false])
	# Kde se nic nezmění, šipka není.
	for group: Array in _groups:
		if group[2] == group[1]:
			group[2] = ""
	custom_minimum_size.x = _lay_out(false)
	queue_redraw()


## Po velkém vylepšení: čísla teď a na konci všech kroků, obrázek toho, co z jednotky bude.
func show_plan(who: Node2D, plan: Dictionary) -> void:
	var kind: Resource = plan["data"]
	var same: bool = kind == who.data
	_becomes = null if same else Art.of(kind)
	# Zlaté tečky jsou ty, které už má; zelené přibudou.
	_level = who.level if same and (not who is Unit or plan["stars"] == who.stars) else 0
	_green = plan["level"]
	_stars = plan["stars"]
	if who is Trap:
		_max = Trap.MAX_LEVEL
		var slows: bool = who.data.slow > 0.0
		var before: Array = who.data.slows if slows else who.data.share
		var after: Array = kind.slows if slows else kind.share
		_groups = [[3 if slows else 0, _trap_number(slows, before[who.level - 1]), _trap_number(slows, after[plan["level"] - 1]), false]]
	else:
		_max = kind.max_level
		var end := Unit.new()
		end.data = kind
		end.level = plan["level"]
		end.stars = plan["stars"]
		var now := stats(who)
		var then := stats(end)
		_groups = [[0, now[0], then[0], end.damage() * salvo(kind) < who.damage() * salvo(who.data) - 0.05],
			[1, now[1], then[1], end.attack_range() < who.attack_range() - 0.05]]
		if now[2] != then[2]:
			_groups.append([2, now[2], then[2], kind.cooldown / Unit.haste_of(kind, end.level, end.stars) > who.data.cooldown / Unit.haste_of(who.data, who.level, who.stars)])
		end.free()
	for group: Array in _groups:
		if group[2] == group[1]:
			group[2] = ""
	custom_minimum_size.x = _lay_out(false)
	queue_redraw()


## Past: kůl ukazuje, kolik života ubere, bahno, jak dlouho zpomalí.
func show_trap(trap: Trap) -> void:
	var data := trap.data
	var slows := data.slow > 0.0
	var values: Array = data.slows if slows else data.share
	_level = trap.level
	_max = Trap.MAX_LEVEL
	_stars = 0
	_green = trap.level + 1
	_becomes = null
	var kind := 3 if slows else 0
	_groups = [[kind, _trap_number(slows, values[_level - 1]), "", false]]
	if trap.can_upgrade():
		_groups[0][2] = _trap_number(slows, values[_level])
	elif data.evolves_to != null:
		var next := data.evolves_to as TrapData
		_groups[0][2] = _trap_number(slows, next.share[0])
	custom_minimum_size.x = _lay_out(false)
	queue_redraw()


static func _trap_number(slows: bool, value: float) -> String:
	return ("−%d %%" if slows else "%d %%") % roundi(value * 100.0)


## Poskládá skupiny za sebe (nic se nepřekrývá) a vrátí šířku; draw = i nakreslit.
func _lay_out(draw: bool) -> float:
	var font := ThemeDB.fallback_font
	var mid := size.y / 2.0
	var x := 16.0
	if _becomes != null:
		if draw:
			draw_texture_rect(_becomes, Rect2(x - 4, mid - 28, 56, 56), false)
		x += 68.0
	for group: Array in _groups:
		if draw:
			icon(self, group[0], Vector2(x + 13, mid))
		# Tlapa je širší než ostatní ikonky.
		x += 44.0 if group[0] == 3 else 36.0
		if draw:
			draw_string(font, Vector2(x, mid + 11), group[1], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, CREAM)
		x += font.get_string_size(group[1], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		if group[2] != "":
			var color := RED if group[3] else GREEN
			x += 8.0
			if draw:
				draw_line(Vector2(x, mid + 1), Vector2(x + 22, mid + 1), color, 4.0, true)
				draw_polyline(PackedVector2Array([Vector2(x + 14, mid - 7), Vector2(x + 23, mid + 1), Vector2(x + 14, mid + 9)]), color, 4.0, true)
			x += 32.0
			if draw:
				draw_string(font, Vector2(x, mid + 11), group[2], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, color)
			x += font.get_string_size(group[2], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		x += 24.0
	return x + _marks() * 20.0 + 8.0


func _draw() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.165, 0.188, 0.172)
	style.border_color = Color(0.35, 0.38, 0.34)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	_lay_out(true)
	var dark := Color(0.31, 0.33, 0.31)
	var mid := size.y / 2.0
	if _stars >= Unit.STARS:
		_draw_star(Vector2(size.x - 24, mid), 15.0, Unit.SILVER)
		return
	# Vpravo tečky za šipky (po hvězdě stříbrné), vlevo od nich hvězdy.
	for i in _max:
		var full := Unit.SILVER if _stars > 0 else GOLD
		var color := full if i < _level else (GREEN if i < _green else dark)
		draw_circle(Vector2(size.x - 20 - (_max - 1 - i) * 20, mid), 7, color)
	for i in _shown_stars():
		var at := Vector2(size.x - 24 - (_max + _shown_stars() - 1 - i) * 20, mid)
		_draw_star(at, 10.0, Unit.SILVER if i < _stars else GREEN)


## Kolik hvězd se ukazuje: ty, co má, a ta další, když je na řadě.
func _shown_stars() -> int:
	return _stars + 1 if _level >= _max and _green > _max else _stars


func _marks() -> int:
	if _stars >= Unit.STARS:
		return 2
	return _max + _shown_stars()


func _draw_star(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 10:
		points.append(at + Vector2.from_angle(-PI / 2.0 + k * PI / 5.0) * (radius if k % 2 == 0 else radius * 0.45))
	draw_colored_polygon(points, color)
