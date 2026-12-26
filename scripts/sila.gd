extends Control
## Proužek vedle tlačítek: poškození a dosah teď a po vylepšení, tečky = úroveň.
## Rychlost útoku se ukáže, jen když se mění (po vývoji).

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


func _ready() -> void:
	custom_minimum_size = Vector2(360, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Kolik střel letí najednou v průměru (síť, rakety).
static func salvo(data: UnitData) -> float:
	var count := float(data.volley_min)
	for i in data.volley_chances.size():
		count += i * data.volley_chances[i]
	return count


## Poškození celým číslem, od 0,4 se zaokrouhluje nahoru.
static func number(value: float) -> String:
	return str(floori(value + 0.6001))


static func reach_number(tiles: float) -> String:
	return ("%.1f" % tiles).trim_suffix(".0").replace(".", ",")


static func speed_number(cooldown: float) -> String:
	return reach_number(1.0 / cooldown) + "/s"


## [poškození, dosah, rychlost útoku] jednotky na bojišti.
static func stats(unit: Unit) -> Array:
	return [number(unit.damage() * salvo(unit.data)), reach_number(unit.attack_range()), speed_number(unit.data.cooldown)]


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
		# Přesýpací hodiny: jak dlouho bahno drží.
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(-10, -13), at + Vector2(10, -13), at]), GOLD)
		on.draw_colored_polygon(PackedVector2Array([at, at + Vector2(10, 13), at + Vector2(-10, 13)]), GOLD)
		on.draw_line(at + Vector2(-12, -14), at + Vector2(12, -14), CREAM, 3.0, true)
		on.draw_line(at + Vector2(-12, 14), at + Vector2(12, 14), CREAM, 3.0, true)
	else:
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(3, -15), at + Vector2(-10, 3), at + Vector2(-1, 3),
			at + Vector2(-4, 15), at + Vector2(10, -4), at + Vector2(1, -4)]), GOLD)


func show_unit(unit: Unit) -> void:
	var data := unit.data
	var next := data.evolves_to as UnitData
	_level = unit.level
	_max = data.max_level
	_stars = unit.stars
	var now := stats(unit)
	var damage := unit.damage() * salvo(data)
	_groups = [[0, now[0], "", false], [1, now[1], "", false]]
	if unit.can_upgrade():
		# Kolik to bude po dalším vylepšení (i s tím, co vyzkoumala knihovna).
		var factor := damage / Unit.power_of(data, unit.steps())
		_groups[0][2] = number(factor * Unit.power_of(data, unit.steps() + 1))
		if unit.stars == 0 and not unit.star_next():
			_groups[1][2] = reach_number(unit.attack_range() + data.range_per_level * Unit.boost_of(data))
	elif next != null:
		# Vylepšená naplno: tohle bude mít po vývoji. Co klesne, je červeně.
		var bonus := unit.damage() / (data.damage * Unit.power_of(data, unit.steps()))
		var after := next.damage * bonus * salvo(next)
		var reach := next.attack_range * Unit.boost_of(next)
		_groups[0][2] = number(after)
		_groups[0][3] = after < damage - 0.05
		_groups[1][2] = reach_number(reach)
		_groups[1][3] = reach < unit.attack_range() - 0.05
		if not is_equal_approx(next.cooldown, data.cooldown):
			_groups.append([2, now[2], speed_number(next.cooldown), next.cooldown > data.cooldown])
	# Kde se nic nezmění, šipka není.
	for group: Array in _groups:
		if group[2] == group[1]:
			group[2] = ""
	custom_minimum_size.x = _lay_out(false)
	queue_redraw()


## Past: kůl ukazuje, kolik života ubere, bahno, jak dlouho zpomalí.
func show_trap(trap: Trap) -> void:
	var data := trap.data
	var slows := data.slow > 0.0
	var values: Array = data.slow_times if slows else data.share
	_level = trap.level
	_max = Trap.MAX_LEVEL
	_stars = 0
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
	return reach_number(value) + " s" if slows else "%d %%" % roundi(value * 100.0)


## Poskládá skupiny za sebe (nic se nepřekrývá) a vrátí šířku; draw = i nakreslit.
func _lay_out(draw: bool) -> float:
	var font := ThemeDB.fallback_font
	var mid := size.y / 2.0
	var x := 16.0
	for group: Array in _groups:
		if draw:
			icon(self, group[0], Vector2(x + 13, mid))
		x += 36.0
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
	return x + (_max + _stars) * 20.0 + 8.0


func _draw() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.165, 0.188, 0.172)
	style.border_color = Color(0.35, 0.38, 0.34)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	_lay_out(true)
	for i in _max:
		var color := GOLD if i < _level else (GREEN if i == _level else Color(0.31, 0.33, 0.31))
		draw_circle(Vector2(size.x - 20 - (_max - 1 - i) * 20, size.y / 2.0), 7, color)
	for i in _stars:
		var at := Vector2(size.x - 20 - (_max + i) * 20, size.y / 2.0)
		var points := PackedVector2Array()
		for k in 10:
			points.append(at + Vector2.from_angle(-PI / 2.0 + k * PI / 5.0) * (10.0 if k % 2 == 0 else 4.5))
		draw_colored_polygon(points, GOLD)
