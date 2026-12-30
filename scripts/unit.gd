class_name Unit
extends Node2D
## Statická jednotka mimo údolí.

const Zvuk := preload("res://scripts/zvuk.gd")
const Vylepseni := preload("res://scripts/vylepseni.gd")
const PROJECTILE := preload("res://scenes/projectile.tscn")
const Vojak := preload("res://scripts/vojak.gd")
const Castice := preload("res://scripts/castice.gd")
const Fx := preload("res://scripts/fx.gd")
const Art := preload("res://scripts/art.gd")
const Schopnost := preload("res://scripts/schopnost.gd")
const Kartac := preload("res://scripts/kartac.gd")
## Jak často se jednotka rozhlíží po lepším cíli. Před každou ranou se podívá vždy.
const LOOK_EVERY := 0.12
const LOAD_TIME := 0.5

var data: UnitData
var level: int = 1
## Hodnost: po třech šipkách jde místo vývoje vzít stříbrnou hvězdu, za ní zase šipky a další hvězda.
const STARS := 3
## Barva všeho, co patří k cestě s hvězdou.
const SILVER := Color(0.84, 0.89, 0.96)
var stars := 0

## Sekundy do další rány; pod nulu jde jen o zbytek snímku, aby kadence nezávisela na FPS.
var _cooldown: float = 0.0
var _since: float = 99.0
## Nabíjení před hodem (jen jednotky s obrázkem "<jméno>_load").
var _loading: float = 0.0
var _seen: Enemy
var _look_in: float = randf() * LOOK_EVERY
## Kam jednotka kouká (obrázky koukají doprava).
var _angle: float = PI / 2.0
## Zvláštní rána do okolí: kde a jak dlouho je ještě vidět kruh.
var _smash: float = 0.0
var _smash_at := Vector2.ZERO
## 1..0 po postavení, vylepšení nebo vývoji.
var _fresh: float = 0.0
var _moved: bool = true
## Vývoj: 1..0, v první půlce se stará jednotka stáhne, v druhé vyskočí nová.
var _change: float = 0.0
var _old: UnitData
## Schopnosti: počítadlo útoků a zabití, co zbývá z rychlopalby, točení a kreslených efektů.
var _attacks := 0
var _kills := 0
var _frenzy := 0.0
var _whirl := 0.0
var _whirl_hits := 0
var _thrust := 0.0
var _thrust_way := Vector2.RIGHT
var _cross := 0.0
var _cross_at := Vector2.ZERO
var _second: Enemy
var _stab := 0.0
var _stab_at := Vector2.ZERO
## Kreslí efekty schopností nad zvířaty (jinak by je zakryla).
var _over: Node2D
## Jak dlouho ještě drží natočení do směru schopnosti.
var _hold := 0.0
var _over_used := false


func damage() -> float:
	var bonus := 1.2 if data.projectile_speed <= 0.0 and Vylepseni.done.has("sharp") else 1.0
	return data.damage * power_of(data, steps()) * bonus


## Kolik vylepšení (šipek i hvězd) už jednotka dostala.
func steps() -> int:
	return stars * data.max_level + level - 1


## Hvězda je cesta bez vývoje: k-tá hvězda se třemi šipkami má 80 % síly, kterou by měl k-tý další
## stupeň řady naplno vylepšený, a celá stojí 80 % toho, co by ten stupeň stál. Platí se po krocích.
## Poslední (velká) hvězda už šipky nemá, je to jeden krok za celý stupeň.
const STAR_SHARE := 0.8
## Jak se cena stupně dělí mezi hvězdu a první dvě stříbrné šipky (zbytek je třetí šipka).
const STAR_SPLIT: Array[float] = [0.33, 0.18, 0.22]
## Kde už není do čeho se vyvinout, počítá se pomyslný další stupeň: o tolik silnější a dražší.
const BEYOND_POWER := 2.5
const BEYOND_PRICE := 1.5


## Kolik střel letí najednou v průměru (síť, rakety).
static func salvo_of(unit_data: UnitData) -> float:
	var count := float(unit_data.volley_min)
	for i in unit_data.volley_chances.size():
		count += i * unit_data.volley_chances[i]
	return count


## Zranění za sekundu při násobku síly 1, i s tím, co v průměru přidá schopnost.
static func _output(unit_data: UnitData, at_stars: int) -> float:
	var haste := haste_of(unit_data, unit_data.max_level, at_stars)
	return unit_data.damage * salvo_of(unit_data) / unit_data.cooldown * haste * Schopnost.worth(unit_data)


## [výkon naplno vylepšeného k-tého dalšího stupně, cena toho stupně].
static func _stage(unit_data: UnitData, rank: int) -> Array:
	var step := unit_data
	var full := 1.0 + step.damage_per_level * (step.max_level - 1)
	var power := _output(step, 0) * full
	var price := unit_data.upgrade_cost * 10.0
	for i in rank:
		var next := step.evolves_to as UnitData
		if next != null:
			price = next_price(step)
			step = next
			power = _output(step, 0) * (1.0 + step.damage_per_level * (step.max_level - 1))
		else:
			power *= BEYOND_POWER
			if i > 0:
				price *= BEYOND_PRICE
	return [power, price]


## Všechny ceny končí nulou nebo pětkou: 1–3 dolů na 0, 4–7 na 5, 8–9 nahoru na další desítku.
static func nice_price(value: int) -> int:
	if value <= 0:
		return value
	var last := value % 10
	var tens := value - last
	return maxi(tens + (0 if last <= 3 else 5 if last <= 7 else 10), 5)


## Vývoj je o 30 % levnější (verze 142), ale ceny hvězd se dál počítají z původní ceny.
const EVOLVE_CHEAPER := 0.7


static func star_base(unit_data: UnitData) -> int:
	return roundi(unit_data.evolve_cost / EVOLVE_CHEAPER / 5.0) * 5


## Co stojí další stupeň řady: vývoj a všechny jeho šipky.
static func next_price(unit_data: UnitData) -> float:
	var next := unit_data.evolves_to as UnitData
	var sum := float(star_base(unit_data))
	for arrow in next.max_level - 1:
		sum += arrow_price(next, arrow)
	return sum


## Síla naplno vylepšeného k-tého stupně hvězdy (0 = bez hvězdy se třemi šipkami).
static func _rank_power(unit_data: UnitData, rank: int) -> float:
	if rank == 0:
		return 1.0 + unit_data.damage_per_level * (unit_data.max_level - 1)
	return STAR_SHARE * float(_stage(unit_data, rank)[0]) / _output(unit_data, rank)


## Kolikrát silnější je po daném počtu vylepšení. Po hvězdě se k cíli stupně jde po čtvrtinách.
static func power_of(unit_data: UnitData, count: int) -> float:
	var size := unit_data.max_level
	if count < size:
		return 1.0 + unit_data.damage_per_level * count
	var rank := count / size
	if rank >= STARS:
		return _rank_power(unit_data, STARS)
	return lerpf(_rank_power(unit_data, rank - 1), _rank_power(unit_data, rank), float(count % size + 1) / size)


## Vylepšení z osady: jméno jednotky -> kolikrát delší dostřel.
static var boosts: Dictionary = {}
## Tma v Temném lese: dosah na půl (zblízka bojující to nepocítí).
static var dark := false


static func boost_of(unit_data: UnitData) -> float:
	return boosts.get(unit_data.resource_path.get_file().get_basename(), 1.0)


## Zblízka bojující dosáhnou pořád jen na sousední pole, šipky jim místo dosahu zrychlují útok.
const MELEE_HASTE := 0.1
## Nepatrně delší dosah za každou hvězdu, jen zblízka.
const STAR_REACH := 0.1


static func _arrows_of(unit_data: UnitData, at_level: int, at_stars: int) -> int:
	# Počítají se jen první tři šipky a s hvězdou už nezmizí.
	return (unit_data.max_level if at_stars > 0 else at_level) - 1


static func reach_of(unit_data: UnitData, at_level: int, at_stars: int) -> float:
	var extra := STAR_REACH * at_stars if unit_data.projectile_speed <= 0.0 else unit_data.range_per_level * _arrows_of(unit_data, at_level, at_stars)
	return (unit_data.attack_range + extra) * boost_of(unit_data)


## Kolikrát rychleji útočí díky šipkám.
static func haste_of(unit_data: UnitData, at_level: int, at_stars: int) -> float:
	if unit_data.projectile_speed > 0.0:
		return 1.0
	# První tři šipky a každá hvězda po 10 %.
	return 1.0 + MELEE_HASTE * (_arrows_of(unit_data, at_level, at_stars) + at_stars)


func attack_range() -> float:
	var reach := reach_of(data, level, stars)
	return maxf(reach * 0.5, minf(reach, 1.5)) if dark else reach


func can_upgrade() -> bool:
	return data.max_level > 1 and stars < STARS


## Šipky jsou plné a další vylepšení je hvězda.
func star_next() -> bool:
	return can_upgrade() and level >= data.max_level


## Jakou část ceny jednotky stojí první šipka.
const ARROW_SHARE := 0.3


## Každé další vylepšení je dražší.
func upgrade_price() -> int:
	return price_of(data, steps())


## Šipka stojí asi třetinu ceny jednotky, ať se vylepšování vyplatí víc než kupovat další.
static func arrow_price(unit_data: UnitData, arrow: int) -> int:
	return ceili(build_price(unit_data) * ARROW_SHARE * (1.0 + 0.25 * arrow) / 5.0 - 0.001) * 5


## Cena vylepšení, když už jich jednotka má "count".
## Stříbrné šipky (mezi hvězdami) jsou dražší, u kyje nejvíc: s hvězdami byl moc silný.
const SILVER_PRICE := 1.15
const SILVER_CLUB := 2.6


static func price_of(unit_data: UnitData, count: int) -> int:
	var size := unit_data.max_level
	if count < size - 1:
		return arrow_price(unit_data, count)
	var rank := (count + 1) / size
	var part := (count + 1) % size
	var total := ceili(STAR_SHARE * float(_stage(unit_data, rank)[1]) / 5.0 - 0.001) * 5
	if rank >= STARS:
		return total
	if part < STAR_SPLIT.size():
		var piece := roundi(total * STAR_SPLIT[part] / 5.0) * 5
		# Část 0 je sama hvězda, další jsou stříbrné šipky.
		return piece if part == 0 else _silver(unit_data, piece)
	var rest := total
	for share in STAR_SPLIT:
		rest -= roundi(total * share / 5.0) * 5
	return _silver(unit_data, rest)


static func _silver(unit_data: UnitData, price: int) -> int:
	var more := SILVER_PRICE * (SILVER_CLUB if unit_data.resource_path.get_file().get_basename() == "club" else 1.0)
	return roundi(price * more / 5.0) * 5


## Kolik stála všechna vylepšení dohromady.
func upgrades_cost() -> int:
	var sum := 0
	for i in steps():
		sum += price_of(data, i)
	return sum


## Velké vylepšení: kam až to za "budget" dojde — šipky, vývoj, zase šipky.
## Hvězdy se sem nepočítají: každou si hráč kupuje sám tlačítkem s hvězdou.
## Vrací kroky (true = vývoj), cenu dohromady a jak jednotka skončí.
func plan(budget: int, wave: int) -> Dictionary:
	var kind := data
	var arrows := level
	var rank := stars
	var moves: Array[bool] = []
	var sum := 0
	while true:
		var next := kind.evolves_to as UnitData
		var evolving := arrows >= kind.max_level and next != null and rank == 0
		var price := 0
		if evolving:
			if wave < kind.evolve_wave and not Settings.test_mode:
				break
			price = kind.evolve_cost
		elif rank == 0 and arrows < kind.max_level:
			price = price_of(kind, arrows - 1)
		else:
			break
		if sum + price > budget and not Settings.test_mode:
			break
		sum += price
		moves.append(evolving)
		if evolving:
			kind = next
			arrows = 1
		else:
			arrows += 1
	return {"moves": moves, "price": sum, "data": kind, "level": arrows, "stars": rank}


## Kolik jídla do jednotky opravdu šlo (bez přesunů). Ukládá se s hrou.
var paid := 0


## Cena nové jednotky: první stupeň řady plus všechny vývoje po cestě.
static func build_price(unit_data: UnitData) -> int:
	var config: Resource = load("res://data/game.tres")
	for first: UnitData in config.units:
		var step := first
		var sum := first.cost
		while step != null:
			if step == unit_data:
				return sum
			sum += step.evolve_cost
			step = step.evolves_to as UnitData
	return unit_data.cost


## Odhad pro starší uloženou hru, která si zaplacené jídlo nepamatovala.
func old_paid() -> int:
	var sum := build_price(data) + data.upgrade_cost * (level * (level - 1) / 2)
	var config: Resource = load("res://data/game.tres")
	for first: UnitData in config.units:
		var chain: Array[UnitData] = []
		var step := first
		while step != null and step != data:
			chain.append(step)
			step = step.evolves_to as UnitData
		if step == data:
			# Před vývojem musela být vylepšená naplno.
			for earlier in chain:
				sum += earlier.upgrade_cost * (earlier.max_level * (earlier.max_level - 1) / 2)
	return sum


## Za kolik jde jednotka prodat: 70 % ze všeho, co do ní šlo.
func sell_price() -> int:
	return nice_price((paid if paid > 0 else old_paid()) * 7 / 10)


## 15 % ze všeho, co do jednotky šlo (zaokrouhleno nahoru).
func move_price() -> int:
	return nice_price(((paid if paid > 0 else old_paid()) * 15 + 99) / 100)


func upgrade() -> void:
	if can_upgrade():
		if paid > 0:
			paid += upgrade_price()
		if level < data.max_level:
			level += 1
		else:
			stars += 1
			level = 1
		cheer()


## Vývoj celé řady: jednotka přejde na daný stupeň zadarmo (platí se za celou řadu).
func join_line(target: UnitData) -> void:
	# Jednotka s hvězdou zůstává, jaká je (i se svým speciálním útokem).
	if stars > 0:
		return
	var keep := paid if paid > 0 else old_paid()
	while data != target and data.evolves_to != null:
		evolve()
	paid = keep


func can_evolve(wave: int) -> bool:
	return data.evolves_to != null and ((wave >= data.evolve_wave and level >= data.max_level and stars == 0) or Settings.test_mode)


func evolve() -> void:
	_old = data
	_change = 1.0
	if paid > 0:
		paid += data.evolve_cost
	data = data.evolves_to
	# Nový druh začíná nevylepšený.
	level = 1
	stars = 0
	_attacks = 0
	_kills = 0
	_frenzy = 0.0
	_whirl = 0.0
	_loading = 0.0
	_since = 99.0
	cheer()


## Záře a poskočení po vylepšení a vývoji.
func cheer() -> void:
	_fresh = 1.0
	Castice.in_battle("gold", position)


## Dopadne na zem, když ji hráč postaví.
func drop_in() -> void:
	_fresh = 1.0
	Castice.in_battle("dust", position + Vector2(0, 14), 1.3)


func setup(unit_data: UnitData) -> void:
	data = unit_data


func _ready() -> void:
	_over = Node2D.new()
	_over.z_index = 2
	_over.draw.connect(_draw_over)
	add_child(_over)
	# Na začátku kouká směrem k údolí.
	_angle = PI / 2.0 if position.y < GameMap.ROWS * GameMap.TILE / 2.0 else -PI / 2.0


## Kolik vylepšení je zrovna nakreslených značkami.
var _marks := 0


## Jed v očích: tak dlouho jednotka nebojuje.
var _blind := 0.0
## Ohlušená řevem (žluté hvězdičky místo zelených cákanců).
var _deaf := false


func blind(time: float, scream: bool = false) -> void:
	_blind = maxf(_blind, time)
	_deaf = scream


func can_be_blinded() -> bool:
	return _blind <= 0.0


func _process(delta: float) -> void:
	if _blind > 0.0:
		_blind -= delta
		_since += delta
		# Otřásá se a snaží se otřít.
		rotation = sin(_blind * 14.0) * 0.12 if _blind > 0.0 else 0.0
		_over_used = true
		_over.queue_redraw()
		queue_redraw()
		return
	if _marks != steps():
		_marks = steps()
		_over.queue_redraw()
	_since += delta
	_smash = maxf(_smash - delta, 0.0)
	_fresh = maxf(_fresh - delta * 3.0, 0.0)
	_tick_skill(delta)
	_look_in -= delta
	if _look_in <= 0.0 or not is_instance_valid(_seen) or not _in_reach(_seen):
		_look_in = LOOK_EVERY
		_seen = _find_target()
	var turned := false
	if _seen != null and _hold <= 0.0:
		var wanted := (_seen.position - position).angle()
		if absf(angle_difference(_angle, wanted)) > 0.01:
			_angle = lerp_angle(_angle, wanted, minf(delta * 12.0, 1.0))
			turned = true
	_fight(delta)
	if _change > 0.0:
		_animate_change(delta)
	var moves := turned or _frenzy > 0.0 or _whirl > 0.0 or _thrust > 0.0 or _cross > 0.0 or _stab > 0.0 or _change > 0.0 or _loading > 0.0 or _fresh > 0.0 or _smash > 0.0 or Vojak.moves(data, _since * rate(), _cooldown * rate(), _seen != null)
	# O snímek déle, ať se po akci nakreslí i klidová poloha.
	if moves or _moved:
		queue_redraw()
	var effects := _frenzy > 0.0 or _whirl > 0.0 or _thrust > 0.0 or _cross > 0.0 or _stab > 0.0
	if effects or _over_used:
		_over.queue_redraw()
	_over_used = effects
	_moved = moves


func _animate_change(delta: float) -> void:
	_change = maxf(_change - delta / 1.1, 0.0)
	var size := 1.0
	if _change > 0.5:
		size = 1.0 - (1.0 - _change) * 1.1
	else:
		if _old != null:
			_old = null
			Castice.in_battle("gold", position, 1.6)
			Castice.in_battle("dust", position + Vector2(0, 14), 1.4)
		var k := 1.0 - _change * 2.0
		size = 0.45 + 0.55 * k + 0.3 * sin(k * PI)
	scale = Vector2(size, size)
	# Uprostřed proměny se jednotka rozzáří.
	var glow := maxf(1.0 - absf(_change - 0.5) * 2.2, 0.0)
	modulate = Color(1.0 + glow * 1.6, 1.0 + glow * 1.3, 1.0 + glow * 0.4)


## Kolikrát rychleji teď útočí.
func rate() -> float:
	return (Schopnost.FRENZY_RATE if _frenzy > 0.0 else 1.0) * haste_of(data, level, stars)


func _tick_skill(delta: float) -> void:
	_frenzy = maxf(_frenzy - delta, 0.0)
	_stab = maxf(_stab - delta, 0.0)
	_hold = maxf(_hold - delta, 0.0)
	_thrust = maxf(_thrust - delta, 0.0)
	if _cross > 0.0:
		var before := _cross
		_cross = maxf(_cross - delta, 0.0)
		# Druhé seknutí přijde chvilku po prvním.
		if before > 0.3 and _cross <= 0.3:
			_second_cut()
	if _whirl > 0.0:
		_whirl = maxf(_whirl - delta, 0.0)
		var due := 1 + int((Schopnost.WHIRL_TIME - _whirl) / (Schopnost.WHIRL_TIME / Schopnost.WHIRL_HITS))
		while _whirl_hits < mini(due, Schopnost.WHIRL_HITS):
			_whirl_hits += 1
			_whirl_cut()
		queue_redraw()


func _whirl_cut() -> void:
	Zvuk.play("swipe", -6.0)
	for enemy: Enemy in _enemies_around(position, attack_range()):
		if _can_hit(enemy):
			Castice.in_battle("hit", enemy.position, 0.7)
			enemy.take_damage(damage() * Schopnost.WHIRL_DAMAGE)


func _second_cut() -> void:
	var target := _second if is_instance_valid(_second) and _second.alive and _in_reach(_second) else _find_target()
	if target == null:
		return
	_since = 0.0
	_cross_at = target.position - position
	Zvuk.play("blade")
	Castice.in_battle("hit", target.position, 1.0)
	target.take_damage(damage())


## Zabití lukem: po každém třetím chvíli střílí dvakrát rychleji.
func on_kill() -> void:
	if data.skill != "frenzy":
		return
	_kills += 1
	if _kills < Schopnost.FRENZY_KILLS:
		return
	_kills = 0
	if _frenzy <= 0.0:
		_cooldown /= Schopnost.FRENZY_RATE
	_frenzy = Schopnost.FRENZY_TIME
	Zvuk.play("upgrade", -8.0)


func _fight(delta: float) -> void:
	if _whirl > 0.0:
		return
	_cooldown -= delta
	if _loading > 0.0:
		_loading -= delta
		if _loading <= 0.0:
			_seen = _find_target()
			if _seen != null:
				_cooldown = _loading
				_attack(_seen)
			_loading = 0.0
		return
	if _cooldown > 0.0:
		return
	if _seen != null:
		_seen = _find_target()
	if _seen == null:
		_cooldown = 0.0
		return
	if Vojak.look(data).loaded != null:
		_loading = LOAD_TIME / rate() + maxf(_cooldown, -delta)
		_cooldown = 0.0
		return
	_cooldown = maxf(_cooldown, -delta)
	_attack(_seen)


func _in_reach(enemy: Enemy) -> bool:
	return enemy.alive and not enemy.covered and _can_hit(enemy) and position.distance_to(enemy.position) <= _reach_to(enemy)


## Jak daleko smí být střed zvířete. Zbraň na blízko zasáhne, až je v kruhu čtvrtina těla,
## střele stačí, když do dosahu zasáhne okraj.
func _reach_to(enemy: Enemy) -> float:
	var reach := attack_range() * GameMap.TILE
	if data.projectile_speed > 0.0:
		return reach + enemy.data.radius
	return reach + enemy.body_toward(position) / 2.0


func _attack(target: Enemy) -> void:
	_cooldown = data.cooldown / rate() + minf(_cooldown, 0.0)
	_since = 0.0
	var skill := data.skill if _skill_ready() else ""
	if skill == "canister":
		var near := _nearest_within(Schopnost.CANISTER_TILES)
		if near != null:
			_canister(near)
			return
		# Nikdo blízko: zkusí to při další ráně.
		_attacks = data.skill_every - 1
		skill = ""
	if skill == "whirl":
		_whirl = Schopnost.WHIRL_TIME
		_whirl_hits = 0
		_cooldown = Schopnost.WHIRL_TIME + 0.2
		return
	var special := randf() < data.special_chance
	var hit := damage() * (data.special_damage if special else 1.0)
	# Katapulty se od sebe liší výškou: menší cvakne výš, trebuchet hlouběji.
	var tune: float = {"catapult_small": 1.2, "trebuchet": 0.8}.get(data.resource_path.get_file().get_basename(), 1.0)
	Zvuk.play(_sound(), 0.0, tune)
	if special and data.special_radius > 0.0 and data.projectile_speed <= 0.0:
		Zvuk.play("boom", -8.0)
	elif special and data.special_slow > 0.0:
		Zvuk.play("splat")
	if data.projectile_speed > 0.0:
		_shoot(target, hit, special, skill)
	elif skill == "thrust":
		_thrust_through(target, hit)
	elif special and data.special_radius > 0.0:
		_smash = 0.35
		_smash_at = target.position - position
		Castice.in_battle("boulder", target.position, data.special_radius * GameMap.TILE * 0.6)
		_hit_around(target.position, hit)
	else:
		if skill == "double":
			_cross = 0.5
			_cross_at = target.position - position
			_second = target
		if data.skill == "backstab" and _from_behind(target):
			hit *= Schopnost.BACKSTAB
			_stab = 0.22
			_stab_at = target.position - position
			Castice.in_battle("blood", target.position, 0.45)
		Castice.in_battle("hit", target.position, 0.8)
		target.take_damage(hit)
	queue_redraw()


## Jestli je teď řada na schopnost (dýka a luk fungují jinak).
func _skill_ready() -> bool:
	if data.skill_chance > 0.0:
		return randf() < data.skill_chance
	if data.skill_every <= 0:
		return false
	_attacks += 1
	if _attacks < data.skill_every:
		return false
	_attacks = 0
	return true


## Stojí jednotka zvířeti za zády?
func _from_behind(enemy: Enemy) -> bool:
	return absf(angle_difference(enemy.facing(), (position - enemy.position).angle())) > PI / 2.0 + 0.2


## Kopí si vybere směr, ve kterém probodne nejvíc zvířat.
func _thrust_through(target: Enemy, hit: float) -> void:
	var way := position.direction_to(target.position)
	var best := _in_line(way)
	for enemy: Enemy in _enemies_around(position, attack_range()):
		if _can_hit(enemy):
			var other := position.direction_to(enemy.position)
			var got := _in_line(other)
			if got.size() > best.size():
				best = got
				way = other
	if best.is_empty():
		best = [target]
	_thrust = 0.4
	_hold = 0.4
	_thrust_way = way
	_angle = way.angle()
	for enemy: Enemy in best:
		Castice.in_battle("hit", enemy.position, 0.8)
		enemy.take_damage(hit)


func _in_line(way: Vector2) -> Array:
	var end := position + way * Schopnost.THRUST_TILES * GameMap.TILE
	return Enemy.all.filter(func(enemy: Enemy) -> bool:
		return enemy.alive and not enemy.covered and _can_hit(enemy) \
			and Geometry2D.get_closest_point_to_segment(enemy.position, position, end).distance_to(enemy.position) <= enemy.data.radius + 12.0)


## Kolik zvířat by trefil kartáč vypálený tímhle směrem.
func _in_cone(heading: float) -> int:
	var count := 0
	for enemy: Enemy in _enemies_around(position, Schopnost.CANISTER_TILES):
		var to := enemy.position - position
		if absf(angle_difference(heading, to.angle())) <= Schopnost.CANISTER_ANGLE + atan2(enemy.data.radius, maxf(to.length(), 1.0)):
			count += 1
	return count


func _nearest_within(tiles: float) -> Enemy:
	var best: Enemy = null
	for enemy: Enemy in _enemies_around(position, minf(tiles, attack_range())):
		if best == null or position.distance_squared_to(enemy.position) < position.distance_squared_to(best.position):
			best = enemy
	return best


func _canister(target: Enemy) -> void:
	_angle = (target.position - position).angle()
	var best := _in_cone(_angle)
	for enemy: Enemy in _enemies_around(position, Schopnost.CANISTER_TILES):
		var to := (enemy.position - position).angle()
		for turn: float in [0.0, -0.3, 0.3]:
			var got := _in_cone(to + turn)
			if got > best:
				best = got
				_angle = to + turn
	_hold = 0.55
	var shot := Kartac.new()
	shot.heading = _angle
	shot.damage = damage()
	shot.position = position + Vector2.from_angle(_angle) * data.muzzle
	get_parent().add_child(shot)
	Castice.in_battle("gun", shot.position, data.smoke * 0.55, Vector2.from_angle(_angle))
	Zvuk.play("cannon")
	Zvuk.play("musket")
	queue_redraw()


## Jaký zvuk dělá útok téhle jednotky.
func _sound() -> String:
	if data.projectile_speed <= 0.0:
		return "thud" if data.resource_path.get_file().get_basename() in ["club", "axe"] else "blade"
	var own: String = {"sling": "sling", "atlatl": "atlatl", "crossbow": "crossbow", "gastraphetes": "gastra",
		"oxybeles": "oxy", "balista": "ballista"}.get(data.resource_path.get_file().get_basename(), "")
	if own != "":
		return own
	match data.shot:
		"arrow", "bolt":
			return "bow"
		"boulder":
			return "catapult"
		"bullet":
			return "musket"
		"ball":
			return "cannon"
		"rocket":
			return "rocket"
	return "net" if data.volley_min > 1 else "throw"


func _shoot(target: Enemy, hit: float, special: bool, skill: String = "") -> void:
	var near := _enemies_around(target.position, 1.2)
	var ahead := Vector2.from_angle(_angle)
	# Kámen vylétne od ruky, střela z ústí hlavně, kameny ze sítě zepředu.
	var mouth := ahead * (data.muzzle if data.muzzle > 0.0 else data.draw_size * 0.35)
	var count := _volley_size()
	if skill == "twin":
		count = Schopnost.TWIN
		# Druhý kámen letí na někoho jiného, je-li na koho.
		if near.size() > 1:
			near.erase(target)
	if skill == "boulder":
		hit *= Schopnost.BOULDER_DAMAGE
	for i in count:
		var projectile: Projectile = PROJECTILE.instantiate()
		var aim: Enemy = target if i == 0 or near.is_empty() else near.pick_random()
		projectile.setup(aim, hit, data.projectile_speed * GameMap.TILE)
		projectile.kind = data.shot
		projectile.fire = data.shot in ["arrow", "bolt"] and Vylepseni.done.has("fire")
		projectile.splash = data.splash
		projectile.pierce = data.pierce
		projectile.reach = (attack_range() + 1.0) * GameMap.TILE + aim.data.radius
		if special:
			projectile.set_slow(data.special_slow, data.special_slow_time)
		# Kameny ze sítě pokryjí plochu: jeden doprostřed, ostatní dokola.
		if data.volley_min > 1 and data.splash > 0.0 and data.shot == "stone" and i > 0:
			projectile.scatter = Vector2.from_angle(i * 2.4 + _angle) * GameMap.TILE * 0.7
		# Kameny ze salvy neletí přesně přes sebe.
		projectile.position = position + mouth + (Vector2.ZERO if i == 0 else Vector2(randf_range(-18, 18), randf_range(-18, 18)))
		if data.shot == "rocket":
			# Rakety vylétají rychle po sobě a trochu se rozptýlí.
			projectile.delay = i * 0.07
			projectile.scatter = Vector2(randf_range(-16, 16), randf_range(-16, 16))
		match skill:
			"twin":
				projectile.delay = i * 0.14
			"knock":
				projectile.knock = Schopnost.KNOCK_TILES * GameMap.TILE
				projectile.origin = position
			"blast":
				projectile.blast = true
			"carcass", "boulder":
				# Padne na cestu kousek před zvíře, aby do toho došlo.
				var flight := position.distance_to(aim.position) / (data.projectile_speed * GameMap.TILE)
				var lead := aim.data.speed * GameMap.TILE * flight + (GameMap.TILE * 0.9 if skill == "boulder" else GameMap.TILE * 0.4)
				projectile.drop = "rock" if skill == "boulder" else "carcass"
				projectile.aim_at(aim.point_ahead(lead))
		if data.skill == "frenzy":
			projectile.archer = self
		projectile.z_index = 2
		get_parent().add_child(projectile)
	if data.smoke > 0.0:
		# Rakety kouří dozadu, hlavně dopředu.
		var side := -1.0 if data.shot == "rocket" else 1.0
		Castice.in_battle("gun", position + ahead * data.muzzle * side, data.smoke * 0.75, ahead * side)


func _volley_size() -> int:
	var roll := randf()
	for i in data.volley_chances.size():
		roll -= data.volley_chances[i]
		if roll < 0.0:
			return data.volley_min + i
	return data.volley_min


func _enemies_around(center: Vector2, tiles: float) -> Array:
	return Enemy.all.filter(func(enemy: Enemy) -> bool:
		return enemy.alive and not enemy.covered and center.distance_to(enemy.position) <= tiles * GameMap.TILE)


func _hit_around(center: Vector2, amount: float) -> void:
	for enemy: Enemy in _enemies_around(center, data.special_radius):
		if _can_hit(enemy):
			enemy.take_damage(amount)


## Na letící dosáhnou jen ti, kdo střílejí nebo házejí; na potopené jen boj zblízka.
func _can_hit(enemy: Enemy) -> bool:
	if data.projectile_speed > 0.0:
		return not enemy.under
	return not enemy.data.flying and not enemy.airborne


## Vybere nepřítele v dosahu, který je nejblíž základně.
func _find_target() -> Enemy:
	var best: Enemy = null
	var shooter := data.projectile_speed > 0.0
	var best_flies := false
	for enemy in Enemy.all:
		if not enemy.alive or enemy.covered or not _can_hit(enemy) or position.distance_to(enemy.position) > _reach_to(enemy):
			continue
		# Nejdřív letci, teprve pak pozemní; mezi stejnými ten nejdál na cestě.
		var flies: bool = shooter and enemy.data.flying
		if best == null or (flies and not best_flies) or (flies == best_flies and enemy.travelled > best.travelled):
			best = enemy
			best_flies = flies
	return best


func _draw() -> void:
	if _change > 0.0:
		# Točící se paprsky a kruh pod proměňovanou jednotkou.
		var shine := sin(_change * PI)
		Fx.soft(self, Vector2.ZERO, 30.0 + 34.0 * shine, Color(1.0, 0.85, 0.3, 0.7 * shine))
		for i in 8:
			var way := Vector2.from_angle(i * TAU / 8.0 + _change * 5.0)
			Fx.line(self, way * 30.0, way * (36.0 + 30.0 * shine), Color(1.0, 0.92, 0.45, shine), 4.0)
		Fx.ring(self, Vector2.ZERO, 26.0 + (1.0 - _change) * 46.0, Color(1.0, 0.9, 0.4, _change))
	if _frenzy > 0.0:
		var pulse := 0.5 + 0.5 * sin(_frenzy * 14.0)
		Fx.soft(self, Vector2.ZERO, 34.0 + 3.0 * pulse, Color(0.75, 1.0, 0.25, 0.3))
	if _whirl > 0.0:
		_draw_whirl()
	else:
		Vojak.draw(self, _old if _old != null else data, Vector2.ZERO, _angle, _since * rate(), _cooldown * rate(), _seen != null, _loading > 0.0, _fresh)
	if _smash > 0.0:
		var t := 1.0 - _smash / 0.35
		Fx.ring(self, _smash_at, data.special_radius * GameMap.TILE * (0.5 + 0.5 * t), Color(1, 0.6, 0.1, 1.0 - t))


## Jednotka se točí.
func _draw_whirl() -> void:
	var spin := (Schopnost.WHIRL_TIME - _whirl) * 17.0
	Vojak.draw(self, data, Vector2.ZERO, _angle + spin, 10.0, 10.0, false)


## Vpravo nahoře: hvězdy = hodnost, zlaté šipky pod nimi = úroveň.
const MARK_LINE := Color(0.17, 0.11, 0.07)


func _draw_marks() -> void:
	var y := -31.0
	if stars >= STARS:
		# Poslední hodnost: jedna velká hvězda místo tří.
		_star(Vector2(21.0, -22.0), 9.0)
		return
	if stars > 0:
		for i in stars:
			_star(Vector2(25.0 - i * 10.0, y + 5.0), 5.2)
		y += 11.5
	for i in level - 1:
		var tip := Vector2(23.0, y + 1.0 + i * 5.2)
		var shape := PackedVector2Array()
		for point: Vector2 in [Vector2(0, -0.6), Vector2(6.2, 4.0), Vector2(5.2, 6.0), Vector2(0, 2.3), Vector2(-5.2, 6.0), Vector2(-6.2, 4.0)]:
			shape.append(tip + point)
		_mark(shape, SILVER if stars > 0 else Color(1, 0.85, 0.1))


func _star(at: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (radius if i % 2 == 0 else radius * 0.48))
	_mark(points, SILVER)


## Tmavý obrys, výplň a jemný okraj; vše vyhlazené, ať při přiblížení nejsou zuby.
func _mark(shape: PackedVector2Array, fill: Color) -> void:
	var closed := shape.duplicate()
	closed.append(shape[0])
	closed.append(shape[1])
	_over.draw_polyline(closed, MARK_LINE, 2.6, true)
	for point: Vector2 in shape:
		_over.draw_circle(point, 1.3, MARK_LINE, true, -1.0, true)
	_over.draw_colored_polygon(shape, fill)
	_over.draw_polyline(closed, fill, 0.5, true)


func _draw_over() -> void:
	if _blind > 0.0:
		# Zelené cákance přes hlavu a kroužící bublinky.
		for i in 0 if _deaf else 4:
			var spot := Vector2(cos(i * 1.9) * 13.0, sin(i * 2.7) * 11.0)
			Fx.dot(_over, spot, 8.0 - i, Color(0.16, 0.28, 0.05, 0.9))
			Fx.dot(_over, spot, 6.0 - i, Color(0.55, 0.9, 0.18, 0.95))
		for i in 3:
			var at := Vector2.from_angle(_blind * 6.0 + i * TAU / 3.0) * Vector2(24.0, 10.0) + Vector2(0, -28.0)
			Fx.dot(_over, at, 5.0, Color(0.25, 0.15, 0.0) if _deaf else Color(0.16, 0.28, 0.05))
			Fx.dot(_over, at, 3.2, Color(1.0, 0.88, 0.2) if _deaf else Color(0.7, 1.0, 0.3))
	_draw_marks()
	if _whirl > 0.0:
		var spin := (Schopnost.WHIRL_TIME - _whirl) * 17.0
		var reach := attack_range() * GameMap.TILE
		var strength := minf(minf(_whirl, Schopnost.WHIRL_TIME - _whirl) * 6.0, 1.0)
		Fx.circle(_over, Vector2.ZERO, reach, Color(1.0, 0.92, 0.7, 0.35 * strength))
		var slash := Art.named("fx_slash")
		for i in 3:
			_over.draw_set_transform(Vector2.ZERO, spin + i * TAU / 3.0)
			_over.draw_texture_rect(slash, Rect2(14.0, -52.0, 52.0, 104.0), false, Color(1, 1, 1, 0.8 * strength))
		_over.draw_set_transform(Vector2.ZERO)
		for i in 9:
			var way := Vector2.from_angle(spin * 0.7 + i * TAU / 9.0)
			Fx.line(_over, way * (reach - 26.0), way.rotated(0.28) * (reach - 14.0), Color(0.95, 0.9, 0.75, 0.6 * strength), 3.0)
	if _frenzy > 0.0:
		# Šipky stoupající po stranách.
		for i in 2:
			var t := fposmod((Schopnost.FRENZY_TIME - _frenzy) * 1.8 + i * 0.5, 1.0)
			var at := Vector2((-32.0 if i % 2 == 0 else 32.0), 20.0 - t * 46.0)
			_over.draw_polyline(PackedVector2Array([at + Vector2(-7, 6), at, at + Vector2(7, 6)]), Color(0.15, 0.2, 0.02, 1.0 - t), 6.0)
			_over.draw_polyline(PackedVector2Array([at + Vector2(-7, 6), at, at + Vector2(7, 6)]), Color(1.0, 0.95, 0.35, 1.0 - t), 3.0)
	if _thrust > 0.0:
		_draw_thrust()
	if _cross > 0.0:
		_draw_cross()
	if _stab > 0.0:
		var a := _stab / 0.22
		for turn: float in [-0.8, 0.8]:
			var way := Vector2.from_angle(_stab_at.angle() + turn) * (12.0 + 10.0 * (1.0 - a))
			Fx.line(_over, _stab_at - way, _stab_at + way, Color(0.25, 0.0, 0.0, a), 8.0)
			Fx.line(_over, _stab_at - way, _stab_at + way, Color(1.0, 0.3, 0.2, a), 4.0)


## Dlouhý výpad kopím: ratiště vystřelí na 3 pole a stáhne se.
func _draw_thrust() -> void:
	var age := 0.4 - _thrust
	var out := clampf(age / 0.09, 0.0, 1.0) if age < 0.24 else clampf(_thrust / 0.16, 0.0, 1.0)
	var length := Schopnost.THRUST_TILES * GameMap.TILE * out
	if length < 30.0:
		return
	var way := _thrust_way
	var side := way.orthogonal()
	var tip := way * length
	Fx.line(_over, way * 30.0, tip, Color(1.0, 0.95, 0.7, 0.35 * out), 10.0)
	for k: float in [-1.0, 1.0]:
		Fx.line(_over, way * 34.0 + side * 9.0 * k, way * (length - 8.0) + side * 4.0 * k, Color(1.0, 0.97, 0.86, 0.6 * out), 3.0)
	Fx.line(_over, way * 18.0, tip - way * 14.0, Color(0.2, 0.12, 0.06), 8.0)
	Fx.line(_over, way * 18.0, tip - way * 14.0, Color(0.62, 0.45, 0.24), 4.0)
	_over.draw_colored_polygon(PackedVector2Array([tip + way * 8.0, tip - way * 14.0 + side * 9.0, tip - way * 9.0, tip - way * 14.0 - side * 9.0]), Color(0.87, 0.89, 0.92))
	_over.draw_polyline(PackedVector2Array([tip + way * 8.0, tip - way * 14.0 + side * 9.0, tip - way * 9.0, tip - way * 14.0 - side * 9.0, tip + way * 8.0]), Color(0.2, 0.16, 0.14), 2.0)


## Dvojsek: dvě velká seknutí do kříže.
func _draw_cross() -> void:
	var age := 0.5 - _cross
	var fade := clampf(_cross / 0.18, 0.0, 1.0)
	for i in 2:
		var grow := clampf((age - i * 0.2) / 0.1, 0.0, 1.0)
		if grow <= 0.0:
			continue
		var way := Vector2.from_angle(-PI / 4.0 + i * PI / 2.0) * 34.0
		var from := _cross_at - way
		var to := from + way * 2.0 * grow
		Fx.line(_over, from, to, Color(1.0, 0.72, 0.15, 0.6 * fade), 7.0)
		Fx.line(_over, from, to, Color(1.0, 0.98, 0.9, 0.85 * fade), 3.0)
