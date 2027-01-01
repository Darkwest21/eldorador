extends Control
## Čísla přímo ve spodní liště: poškození, rychlost útoku a dosah. Zeleně (červeně) jen to, co vylepšení přidá (ubere).
## Úroveň a hvězdy tu nejsou, ty ukazují hodnosti nad jednotkou.

const Art := preload("res://scripts/art.gd")
const CREAM := Color(0.96, 0.93, 0.84)
const GREEN := Color(0.55, 0.9, 0.35)
const GOLD := Color(1.0, 0.8, 0.27)
const RED := Color(1.0, 0.45, 0.38)
const WOOD := Color(0.75, 0.55, 0.28)
const SIZE := 30

## Skupiny [ikonka, hodnota teď, hodnota potom (nebo ""), jestli klesne].
var _groups: Array = []
## Obrázek toho, na co se jednotka nebo past změní (null = zůstane).
var _becomes: Texture2D


func _ready() -> void:
	custom_minimum_size = Vector2(0, 64)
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
	_becomes = null
	var now := stats(unit)
	var damage := unit.damage() * salvo(data)
	_groups = [[0, now[0], "", false], [2, now[2], "", false], [1, now[1], "", false]]
	if unit.can_upgrade() and not (evolving and next != null):
		# Kolik to bude po dalším vylepšení (i s tím, co vyzkoumala knihovna).
		var factor := damage / Unit.power_of(data, unit.steps())
		_groups[0][2] = number(factor * Unit.power_of(data, unit.steps() + 1))
		if data.projectile_speed <= 0.0:
			# Zblízka: šipka i hvězda přidají i rychlost, ne dosah.
			var level := 1 if unit.star_next() else unit.level + 1
			var rank := unit.stars + 1 if unit.star_next() else unit.stars
			_groups[1][2] = speed_number(data.cooldown / Unit.haste_of(data, level, rank))
			if unit.star_next():
				_groups[2][2] = reach_number(unit.attack_range() + Unit.STAR_REACH * Unit.boost_of(data))
		elif unit.stars == 0 and not unit.star_next():
			_groups[2][2] = reach_number(unit.attack_range() + data.range_per_level * Unit.boost_of(data))
	elif next != null and unit.stars == 0:
		# Vývoj (nebo už není co vylepšit): tohle bude mít po něm. Co klesne, je červeně.
		var bonus := unit.damage() / (data.damage * Unit.power_of(data, unit.steps()))
		var after := next.damage * bonus * salvo(next)
		var reach := next.attack_range * Unit.boost_of(next)
		_groups[0][2] = number(after)
		_groups[0][3] = after < damage - 0.05
		_groups[2][2] = reach_number(reach)
		_groups[2][3] = reach < unit.attack_range() - 0.05
		var pause: float = next.cooldown / Unit.haste_of(next, 1, unit.stars)
		var before := data.cooldown / Unit.haste_of(data, unit.level, unit.stars)
		_groups[1][2] = speed_number(pause)
		_groups[1][3] = pause > before
	# Kde se nic nezmění, šipka není.
	for group: Array in _groups:
		if group[2] == group[1]:
			group[2] = ""
	custom_minimum_size.x = _lay_out(false)
	size.x = custom_minimum_size.x
	queue_redraw()


## Po velkém vylepšení: čísla teď a na konci všech kroků, obrázek toho, co z jednotky bude.
func show_plan(who: Node2D, plan: Dictionary) -> void:
	var kind: Resource = plan["data"]
	var same: bool = kind == who.data
	_becomes = null if same else Art.of(kind)
	if who is Trap:
		var slows: bool = who.data.slow > 0.0
		var before: Array = who.data.slows if slows else who.data.share
		var after: Array = kind.slows if slows else kind.share
		_groups = [[3 if slows else 0, _trap_number(slows, before[who.level - 1]), _trap_number(slows, after[plan["level"] - 1]), false]]
	else:
		var end := Unit.new()
		end.data = kind
		end.level = plan["level"]
		end.stars = plan["stars"]
		var now := stats(who)
		var then := stats(end)
		_groups = [[0, now[0], then[0], end.damage() * salvo(kind) < who.damage() * salvo(who.data) - 0.05],
			[2, now[2], then[2], kind.cooldown / Unit.haste_of(kind, end.level, end.stars) > who.data.cooldown / Unit.haste_of(who.data, who.level, who.stars)],
			[1, now[1], then[1], end.attack_range() < who.attack_range() - 0.05]]
		end.free()
	for group: Array in _groups:
		if group[2] == group[1]:
			group[2] = ""
	custom_minimum_size.x = _lay_out(false)
	size.x = custom_minimum_size.x
	queue_redraw()


## Past: kůl ukazuje, kolik života ubere, bahno, jak dlouho zpomalí.
func show_trap(trap: Trap) -> void:
	var data := trap.data
	var slows := data.slow > 0.0
	var values: Array = data.slows if slows else data.share
	_becomes = null
	var kind := 3 if slows else 0
	_groups = [[kind, _trap_number(slows, values[trap.level - 1]), "", false]]
	if trap.can_upgrade():
		_groups[0][2] = _trap_number(slows, values[trap.level])
	elif data.evolves_to != null:
		var next := data.evolves_to as TrapData
		_groups[0][2] = _trap_number(slows, next.share[0])
	custom_minimum_size.x = _lay_out(false)
	size.x = custom_minimum_size.x
	queue_redraw()


static func _trap_number(slows: bool, value: float) -> String:
	return ("−%d %%" if slows else "%d %%") % roundi(value * 100.0)


## O kolik se číslo změní ("+137", "−0,2"); "" = nic.
static func change(now: String, then: String) -> String:
	if then == "" or then == now:
		return ""
	var difference := absf(_value(then)) - absf(_value(now))
	if is_zero_approx(difference):
		return ""
	return ("+" if difference > 0.0 else "−") + reach_number(absf(difference))


static func _value(text: String) -> float:
	return text.trim_suffix("/s").trim_suffix(" %").trim_prefix("−").replace(",", ".").to_float()


## Poskládá skupiny za sebe (nic se nepřekrývá) a vrátí šířku; draw = i nakreslit.
func _lay_out(draw: bool) -> float:
	var font := ThemeDB.fallback_font
	var mid := 32.0
	var x := 0.0
	if _becomes != null:
		if draw:
			draw_texture_rect(_becomes, Rect2(x, mid - 28, 56, 56), false)
		x += 68.0
	for group: Array in _groups:
		if draw:
			icon(self, group[0], Vector2(x + 13, mid))
		# Tlapa je širší než ostatní ikonky.
		x += 44.0 if group[0] == 3 else 36.0
		# Rychlost je tu bez "/s", ať je lišta krátká.
		var now: String = String(group[1]).trim_suffix("/s")
		if draw:
			draw_string(font, Vector2(x, mid + 11), now, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, CREAM)
		x += font.get_string_size(now, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		var more := change(group[1], group[2])
		if more != "":
			x += 8.0
			if draw:
				draw_string(font, Vector2(x, mid + 11), more, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, RED if group[3] else GREEN)
			x += font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		x += 24.0
	return x - 24.0


func _draw() -> void:
	_lay_out(true)
