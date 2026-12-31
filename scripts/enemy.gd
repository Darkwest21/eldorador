class_name Enemy
extends Node2D

signal died(enemy: Enemy)
signal reached_base(enemy: Enemy)
signal entered_cell(enemy: Enemy, cell: Vector2i)
signal summoned(enemy: Enemy)
## Aligátor dohrál svůj příchod a vyráží po cestě.
signal ambushed(enemy: Enemy)
## Aligátor vyrazil z tůňky (od, kam) a roztrhl hrocha.
signal leapt(from: Vector2, to: Vector2)
signal tore
## Smrťák zvedá padlé.
signal raising(enemy: Enemy)
## Nosorožec se rozzuřil a právě vrazil do strany cesty.
signal enraged(enemy: Enemy)
signal rammed(enemy: Enemy, edge: Vector2, way: Vector2)

## Nosorožec: jak dlouho zuří, než vyrazí, jak dlouho letí a za jak dlouho po nárazu zase jde.
const RAGE_TIME := 1.3
const CHARGE_TIME := 0.55
const RECOVER_TIME := 0.45
## Od jaké vzdálenosti před rohem se rozbíhá (pole).
const CHARGE_FROM := 2.4

## Jak dlouho se vrána vznáší na místě, než přiletí posily.
const Art := preload("res://scripts/art.gd")
const Krunyr := preload("res://scripts/efekt_krunyr.gd")
const Plivanec := preload("res://scripts/efekt_plivanec.gd")
## Parasaurolophus: jak dlouho troubí, o kolik a jak dlouho potom ostatní běží rychleji.
const TOOT_TIME := 1.1
const RUSH := 1.5
const RUSH_TIME := 3.0
## Dilophosaurus: jak daleko doplivne (px) a jak dlouho se napřahuje.
const SPIT_REACH := 2.6 * 64.0
const SPIT_WIND := 0.45
const CALL_TIME := 1.5
## Boss: nádech a řev, a kam až je slyšet.
const SCREECH_TIME := 1.2
const SCREECH_REACH := 5.0 * 64.0

const Zvuk := preload("res://scripts/zvuk.gd")
const Animal := preload("res://scripts/animal.gd")
const Fx := preload("res://scripts/fx.gd")
const Prichod := preload("res://scripts/prichod.gd")
## Jak velký odstup drží ostatní od zvířete, které smrdí.
const STINK_GAP := 34.0
## Hoření a otrava: Vector2(zbývá sekund, ztráta za sekundu).
var _burn := Vector2.ZERO
var _poison := Vector2.ZERO

## Všechna živá zvířata na bojišti.
## Po dohrání mapy: boss vypadá jako ostatní (bez pruhu nahoře).
static var endless := false
static var all: Array[Enemy] = []
## Zasažená hovnem. Dokud smrdí, nikdo zezadu je nepředběhne.
static var stinkers: Array[Enemy] = []
## Balvany na cestě a ti, kdo před nimi stojí ve frontě.
static var stones: Array[Node2D] = []
static var held: Array[Enemy] = []
## Za úplňku všichni zrychlí.
static var moon := 1.0
const RISE_TIME := 1.1
## Leze z hrobu: zbývá sekund.
var _rising := 0.0
## Vůdci, u kterých ostatní zrychlují.
static var leaders: Array[Enemy] = []
const HERD_REACH := 6.0 * 64.0
const SPRINT_TIME := 2.5
## Sprint zraněného kance: zbývá sekund; každý vyrazí jen jednou.
var _sprint := 0.0
var _sprinted := false
## Prošel bahnem: vůdce už ho nezrychlí.
var _mired := false
var _boosted := false
var _multiplier := 1.0
## Kolik jídla za něj bude (oživení nedávají nic).
var bounty := 0
## Ze které vlny přiběhlo (0 = přivolané nebo zkušební).
var from_wave := 0
## Po opadání masa chvilku nejde zranit, ať ho stejná salva rovnou nedorazí.
var _guard := 0.0
## Smrťák: za jak dlouho zase někoho zvedne a kolikrát ještě.
var _raise_in := 4.0
var _raise_left := 2
const RAISE_EVERY := 6.0
## Zpomalující pasti na bojišti a o kolik zrovna tohle zvíře brzdí.
static var muds: Array[Node2D] = []
var _mud: float = 0.0
## Kolik pixelů ještě odletí zpátky a jak dlouho ho nejde odhodit znovu.
var _shove: float = 0.0
## Vylézá z krunýře (stojí a nejde zranit) a jak dlouho se po odhození motá.
const HATCH_TIME := 1.5
var _hatch := 0.0
var _dizzy := 0.0
var _toot_in := 3.0
var _toot := 0.0
var _rush := 0.0
var _spit_in := 2.0
var _spit := 0.0
var _spit_at: Node2D
var _shove_rest: float = 0.0
## Zpomalení od mršiny: nic se nekreslí (jed bublá sám).
var _sickly := false

var data: EnemyData
var max_hp: float
## Příchod z tůňky: kolik vteřin scény uběhlo (-1 = žádná), kde je tůňka a odkud se pak jde.
var intro := -1.0
## Kdy při příchodu dostal hroch první ránu (od té chvíle mu jen na oko ubývají životy).
var intro_hit := -1.0
var _lair := Vector2.ZERO
## Kolik života už tomuhle zvířeti vzaly pasti.
var trap_taken := 0.0
var hp: float
## Ujetá vzdálenost v pixelech, podle ní jednotky vybírají cíl.
var travelled: float = 0.0
var alive: bool = true

var _angle: float = 0.0
## Terén: kolikrát rychleji jde (brod a dehet brzdí).
var pace: float = 1.0
## V tunelu: nikdo na něj nedosáhne.
var covered: bool = false
## Potopený v brodu: kouká jen hlava, střely na něj nemůžou.
var under: bool = false
## Šplouchnutí při ponoření a vynoření: zbývá sekund.
var _splash := 0.0
const SPLASH_TIME := 0.45
## Ropucha ve skoku: nad pastmi i zbraněmi na blízko.
var airborne: bool = false
var _jump_in := 2.5
var _jump_t := 0.0
var _jump_from := Vector2.ZERO
var _jump_to := Vector2.ZERO
var _jump_length := 0.0
var _jump_next := 1
var _thump := 0.0
## Jak dlouho se krčí, jak dlouho letí a jak vysoko.
const CROUCH_TIME := 0.35
const JUMP_TIME := 0.75
const JUMP_HIGH := 70.0
const THUMP_TIME := 0.35
## Stádo: od kolika dalších stejných poblíž a jak daleko.
const PACK_MATES := 2
const PACK_REACH := 3.0 * 64.0
var _hurt: float = 0.0
var _slow: float = 0.0
var _slow_left: float = 0.0
var _muddy: bool = false
var _points: PackedVector2Array
var _call_in: float = 3.0
var _calling: float = 0.0
var _screeching: float = 0.0
var _screeches: int = 0
var _pulse: float = 0.0
var _next: int = 1
var _cell := Vector2i(-1, -1)
## Mapa, po které jde (potřebuje ji jen ten, kdo naráží do stran).
var map: GameMap
## Kolikrát už narazil.
var _charges := 0
## Zatáčka, u které už se rozhodlo.
var _judged := 0
## 0 = jde, 1 = zuří, 2 = řítí se, 3 = vzpamatovává se.
var _fury := 0
var _fury_t := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _edge := Vector2.ZERO
var _corner_at := 0.0


func setup(enemy_data: EnemyData, points: PackedVector2Array, hp_multiplier: float) -> void:
	data = enemy_data
	max_hp = data.max_hp * hp_multiplier
	hp = max_hp
	_multiplier = hp_multiplier
	bounty = data.reward
	from_wave = 0
	_points = _past_edge(points)
	position = _points[0]
	if data.flying:
		z_index = 1


## Boss mapy: životy podle mapy, ne podle vlny.
func toughen(amount: float) -> void:
	max_hp = amount
	hp = amount


## Finální boss nevyjde z kraje mapy, ale vyrazí z tůňky u vstupu. Nejdřív jde po cestě starý hroch:
## jednotky po něm střílejí, ale zranit se nedá. Boss pak vyrazí z místa "start" pixelů od začátku cesty.
func ambush(pool: Vector2, start: float) -> void:
	_lair = pool
	intro = 0.0
	intro_hit = -1.0
	covered = true
	z_index = 1
	travelled = start
	_angle = (_points[1] - _points[0]).angle()
	position = _lair_home() + Vector2(Prichod.walk(0.0, _hippo_from()), 0)


## Odkud boss po příchodu vyrazí a jak daleko před tím místem vychází hroch (celý za krajem mapy).
func _lair_home() -> Vector2:
	return _points[0] + (_points[1] - _points[0]).normalized() * travelled


func _hippo_from() -> float:
	return -_lair_home().x - 80.0


func _ambush_tick(delta: float) -> void:
	var before := intro
	intro += delta
	_hurt = maxf(_hurt - delta, 0.0)
	position = _lair_home() + Vector2(Prichod.walk(intro, _hippo_from()), 0)
	covered = intro >= Prichod.LUNGE or position.x < 0.0
	for item: Array in Prichod.SOUNDS:
		if before < float(item[0]) and intro >= float(item[0]):
			Zvuk.play(item[1])
	if before < Prichod.LUNGE and intro >= Prichod.LUNGE:
		leapt.emit(_lair, _lair_home() + Prichod.BITE)
	if before < Prichod.TEAR and intro >= Prichod.TEAR:
		tore.emit()
	if intro >= Prichod.END:
		intro = -1.0
		covered = false
		z_index = 0
		# Co na hrocha přiletělo, na aligátora neplatí.
		_slow_left = 0.0
		_burn = Vector2.ZERO
		_poison = Vector2.ZERO
		stinkers.erase(self)
		ambushed.emit(self)
	queue_redraw()


## Cesta končí na okraji mapy; protáhne se o půl těla, ať zvíře ubere životy, teprve když je celé pryč.
func _past_edge(points: PackedVector2Array) -> PackedVector2Array:
	var out := points.duplicate()
	var last := out.size() - 1
	if last < 1:
		return out
	var end := out[last]
	var size := Vector2(GameMap.COLS, GameMap.ROWS) * GameMap.TILE
	if end.x > 1.0 and end.x < size.x - 1.0 and end.y > 1.0 and end.y < size.y - 1.0:
		return out
	if end.x < -1.0 or end.x > size.x + 1.0 or end.y < -1.0 or end.y > size.y + 1.0:
		return out
	out[last] = end + out[last - 1].direction_to(end) * (maxf(data.body.x, data.radius * 2.0) / 2.0 + 8.0)
	return out


## Kolik procent cesty od jeskyně ke stanu má zvíře za sebou (do záznamu hry).
func done_share() -> int:
	if _points.size() < 2 or _next >= _points.size():
		return 100
	var total := 0.0
	for i in range(1, _points.size()):
		total += _points[i - 1].distance_to(_points[i])
	var left := position.distance_to(_points[_next])
	for i in range(_next + 1, _points.size()):
		left += _points[i - 1].distance_to(_points[i])
	return clampi(roundi(100.0 * (1.0 - left / maxf(total, 1.0))), 0, 100)


func route() -> PackedVector2Array:
	return _points


## Přivolaná vrána pokračuje od místa, kde je ta, co ji zavolala.
func join(leader: Enemy, number: int) -> void:
	# Kolem vůdce do kruhu, ať se neschovávají jedna v druhé ani pod ním.
	var ring := leader.data.radius + 22.0 if leader.data.boss else 34.0
	position = leader.position + Vector2.from_angle(number * TAU / leader.data.summon_count) * ring
	travelled = maxf(leader.travelled - number * 6.0, 0.0)
	_next = leader._next
	_angle = leader._angle


func _enter_tree() -> void:
	all.append(self)
	if data != null and data.herd_boost > 0.0:
		leaders.append(self)


func _exit_tree() -> void:
	_leave()


func _leave() -> void:
	all.erase(self)
	leaders.erase(self)
	stinkers.erase(self)
	held.erase(self)


func _process(delta: float) -> void:
	if not alive:
		return
	if intro >= 0.0:
		_ambush_tick(delta)
		return
	_shove_rest = maxf(_shove_rest - delta, 0.0)
	_dizzy = maxf(_dizzy - delta, 0.0)
	if _next < _points.size() and _shove <= 0.0:
		var wanted := (_points[_next] - position).angle()
		if absf(angle_difference(_angle, wanted)) > 0.01:
			_angle = lerp_angle(_angle, wanted, minf(delta * 10.0, 1.0))
	_hurt = maxf(_hurt - delta, 0.0)
	_splash = maxf(_splash - delta, 0.0)
	_thump = maxf(_thump - delta, 0.0)
	_guard = maxf(_guard - delta, 0.0)
	if data.raises > 0 and _raise_left > 0:
		_raise_in -= delta
		if _raise_in <= 0.0:
			_raise_in = RAISE_EVERY
			raising.emit(self)
	_suffer(delta)
	if not alive:
		return
	_toot = maxf(_toot - delta, 0.0)
	_rush = maxf(_rush - delta, 0.0)
	if data.trumpet_every > 0.0:
		_trumpet(delta)
	if _rising > 0.0:
		_rising -= delta
		scale = Vector2.ONE * lerpf(1.0, 0.3, clampf(_rising / RISE_TIME, 0.0, 1.0))
		position.x += sin(_rising * 34.0) * 40.0 * delta
		queue_redraw()
		return
	if _hatch > 0.0:
		_hatch -= delta
		queue_redraw()
		return
	if _shove > 0.0:
		var back := minf(_shove, 260.0 * delta)
		_shove -= back
		_walk_back(back)
		queue_redraw()
		return
	if data.boss:
		_pulse += delta
	if data.jump_tiles > 0.0 and _jumps(delta):
		queue_redraw()
		return
	if data.rams and _charging(delta):
		queue_redraw()
		return
	if data.screech > 0.0 and _screams(delta):
		queue_redraw()
		return
	if data.spit_every > 0.0 and _spits(delta):
		queue_redraw()
		return
	if data.summons != null and _calls(delta):
		queue_redraw()
		return
	_walk(_step(delta))
	if alive and _next >= _points.size():
		alive = false
		_leave()
		reached_base.emit(self)
		queue_free()
		return
	# Nohy běží pořád, takže se překresluje každý snímek.
	queue_redraw()


## Zapálí ("fire") nebo otráví ("poison"): během "time" sekund ubere celkem "total".
func afflict(kind: String, total: float, time: float) -> void:
	if kind == "fire":
		_burn = Vector2(time, total / time)
	else:
		_poison = Vector2(time, total / time)


func _suffer(delta: float) -> void:
	var loss := 0.0
	if _burn.x > 0.0:
		_burn.x -= delta
		loss += _burn.y * delta
	if _poison.x > 0.0:
		_poison.x -= delta
		loss += _poison.y * delta
	if loss <= 0.0:
		return
	if hp <= loss:
		take_damage(loss)
	else:
		hp -= loss


## Prokletá vrána se zastaví a přivolá malé. Vrací true, dokud visí na místě.
func _calls(delta: float) -> bool:
	if _calling > 0.0:
		_calling -= delta
		if _calling <= 0.0:
			summoned.emit(self)
		return true
	_call_in -= delta
	if _call_in > 0.0:
		return false
	_call_in = data.summon_every
	_calling = CALL_TIME
	Zvuk.play("bird2")
	return true


## Boss po každé ztracené třetině života zastaví a zařve. Vrací true, dokud stojí.
func _screams(delta: float) -> bool:
	if _screeching > 0.0:
		_screeching -= delta
		if _screeching <= 0.0:
			for unit: Node2D in get_tree().get_nodes_in_group("units"):
				if position.distance_to(unit.position) <= SCREECH_REACH:
					unit.blind(data.screech, true)
			Zvuk.play("bird1")
		return true
	if _screeches >= 2 or hp >= max_hp * (2 - _screeches) / 3.0:
		return false
	_screeches += 1
	_screeching = SCREECH_TIME
	Zvuk.play("roar")
	return true


## Nosorožec: rozzuří se, v zatáčce nezabočí a vrazí do strany. Vrací true, dokud to trvá.
func _charging(delta: float) -> bool:
	if _fury == 0:
		return _rouse()
	_fury_t += delta
	var way := (_points[_next] - _points[_next - 1]).normalized()
	if _fury == 1:
		if _fury_t >= RAGE_TIME:
			_fury = 2
			_fury_t = 0.0
			_from = position
			Zvuk.play("mammoth")
		return true
	if _fury == 2:
		var k := minf(_fury_t / CHARGE_TIME, 1.0)
		var next := _from.lerp(_to, k * k)
		travelled = minf(travelled + position.distance_to(next), _corner_at)
		position = next
		_enter()
		if k >= 1.0:
			_fury = 3
			_fury_t = 0.0
			rammed.emit(self, _edge, way)
		return true
	# Odrazí se zpátky do zatáčky a pokračuje po cestě.
	var corner := _points[_next]
	position = position.move_toward(corner, maxf(position.distance_to(corner) * delta / maxf(RECOVER_TIME - _fury_t + delta, delta), 0.0))
	_enter()
	if _fury_t < RECOVER_TIME:
		return true
	position = corner
	travelled = _corner_at
	_fury = 0
	return false


## Před zatáčkou se rozhodne, jestli ji proletí.
func _rouse() -> bool:
	if map == null or _judged == _next or _next < 1 or _next >= _points.size() - 1:
		return false
	var corner := _points[_next]
	var way := (corner - _points[_next - 1]).normalized()
	var turn := (_points[_next + 1] - corner).normalized()
	if absf(way.dot(turn)) > 0.5:
		return false
	var far := position.distance_to(corner)
	if far > CHARGE_FROM * GameMap.TILE:
		return false
	_judged = _next
	# Kde za rohem končí cesta (počítá se od jejího středu, ať letí rovně prostředkem).
	var hub := Vector2.INF
	for point: Array in map.info["routes"]["main"]:
		var at := Vector2(point[0], point[1]) * GameMap.TILE
		if at.distance_squared_to(corner) < hub.distance_squared_to(corner):
			hub = at
	var edge := hub
	while map.path_tiles.has(map.cell_at(edge + way * 4.0)):
		edge += way * 4.0
	edge += way * 4.0
	_edge = edge
	# Zastaví se rohem o hranu.
	_to = edge - way * (_half_body().x - 6.0)
	# Vždycky aspoň kousek dopředu.
	if (_to - position).dot(way) < 24.0:
		_to = position + way * 24.0
	_corner_at = travelled + far
	_charges += 1
	_fury = 1
	_fury_t = 0.0
	_angle = way.angle()
	Zvuk.play("roar")
	enraged.emit(self)
	return true


## Jednotky v bloku 2×2 hned za hranou, do které vrazí.
func units_hit(edge: Vector2, way: Vector2) -> Array:
	var middle := ((edge + way * GameMap.TILE) / GameMap.TILE).round() * GameMap.TILE
	var out: Array = []
	for unit: Node2D in get_tree().get_nodes_in_group("units"):
		var off := (unit.position - middle).abs()
		if off.x < GameMap.TILE and off.y < GameMap.TILE:
			out.append(unit)
	return out


func _enter() -> void:
	var cell := Vector2i((position / GameMap.TILE).floor())
	if cell != _cell:
		_cell = cell
		entered_cell.emit(self, cell)


## Polovina těla (délka, šířka); bez změřených rozměrů se odhadne z poloměru.
func _half_body() -> Vector2:
	return data.body / 2.0 if data.body != Vector2.ZERO else Vector2(data.radius * 1.5, data.radius)


## Kolik pixelů těla je od středu zvířete směrem k místu "from".
func body_toward(from: Vector2) -> float:
	var way := (from - position).rotated(-_angle).normalized()
	var half := _half_body()
	return Vector2(half.x * way.x, half.y * way.y).length()


## Nejsilnější bahno, kterého se zrovna dotýká (ptáci nad ním letí).
func _mud_here() -> float:
	var best := 0.0
	if data.flying or data.mud_proof or airborne:
		return best
	# Ocas a špičky hlavy se do dotyku nepočítají.
	var half := _half_body() * 0.8
	for mud in muds:
		var spot := Vector2(clampf(position.x, mud.position.x - GameMap.TILE / 2.0, mud.position.x + GameMap.TILE / 2.0),
			clampf(position.y, mud.position.y - GameMap.TILE / 2.0, mud.position.y + GameMap.TILE / 2.0))
		var near := (spot - position).rotated(-_angle)
		if (near / half).length_squared() <= 1.0:
			best = maxf(best, mud.strength())
	return best


## O kolik se teď posune.
func _step(delta: float) -> float:
	var step := data.speed * GameMap.TILE * delta * pace
	_mud = _mud_here()
	if _mud > 0.0:
		_mired = true
		_sprint = 0.0
	step *= _hurry(delta)
	var brake := _mud
	if _slow_left > 0.0:
		brake = maxf(brake, _slow)
	step *= 1.0 - brake
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			stinkers.erase(self)
			_sickly = false
	for other in stinkers:
		if other != self and not data.flying and not other.data.flying and other.travelled > travelled:
			step = minf(step, maxf(other.travelled - travelled - STINK_GAP, 0.0))
	if not data.flying and (not stones.is_empty() or not held.is_empty()):
		step = _behind_stone(step)
	return step


## Ropucha: přikrčí se, odrazí a dopadne o kus cesty dál (v zatáčce šikmo přes roh).
## Vrací true, dokud skáče.
func _jumps(delta: float) -> bool:
	if _jump_t <= 0.0:
		_jump_in -= delta
		if _jump_in > 0.0 or not _aim_jump():
			return false
		_jump_t = CROUCH_TIME + JUMP_TIME
		return true
	_jump_t -= delta
	var flight := JUMP_TIME - _jump_t
	if flight < 0.0:
		return true
	if not airborne:
		airborne = true
		held.erase(self)
		Zvuk.play("pop", -6.0)
	position = _jump_from.lerp(_jump_to, clampf(flight / JUMP_TIME, 0.0, 1.0))
	if _jump_t > 0.0:
		return true
	_land_jump()
	return false


## Kam dopadne: "jump_tiles" polí po cestě. Těsně před táborem už neskáče.
func _aim_jump() -> bool:
	var far := data.jump_tiles * GameMap.TILE
	var at := position
	var left := far
	for i in range(_next, _points.size()):
		var length := at.distance_to(_points[i])
		if length >= left:
			# Poslední kus cesty vede za okraj mapy, tam neskáče.
			if i == _points.size() - 1 and length - left < GameMap.TILE:
				return false
			_jump_from = position
			_jump_to = at.move_toward(_points[i], left)
			_jump_next = i
			_jump_length = far
			_angle = (_jump_to - position).angle()
			return true
		left -= length
		at = _points[i]
	return false


func _land_jump() -> void:
	airborne = false
	position = _jump_to
	_next = _jump_next
	travelled += _jump_length
	_jump_t = 0.0
	_jump_in = data.jump_every
	_thump = THUMP_TIME
	_angle = (_points[_next] - position).angle()
	Zvuk.play("thud", -6.0)
	_enter()


## Skok nakreslený: stín zůstává na zemi, tělo letí obloukem a zvětší se.
func _draw_jump() -> void:
	var frames := Art.strip(Art.file_of(data) + "_")
	var half := data.radius * Animal.SIZE / 2.0
	var tint := Color.WHITE if _hurt <= 0.0 else Color.WHITE.lerp(Color(2.4, 1.3, 1.2), clampf(_hurt / 0.15, 0.0, 1.0))
	var flight := clampf((JUMP_TIME - _jump_t) / JUMP_TIME, 0.0, 1.0)
	var high := sin(PI * flight) if airborne else 0.0
	var squat := 0.0 if airborne else sin(PI * clampf((JUMP_TIME + CROUCH_TIME - _jump_t) / CROUCH_TIME, 0.0, 1.0) / 2.0)
	Fx.soft(self, Vector2(3, 6), data.radius * 1.25 * (1.0 - high * 0.35), Color(0, 0, 0, 0.42 - high * 0.14))
	var size := Vector2.ONE * (1.0 + high * 0.3) * Vector2(1.0 - squat * 0.16, 1.0 + squat * 0.12)
	draw_set_transform(Vector2(0, -high * JUMP_HIGH), _angle, size)
	# V letu má zadní nohy natažené.
	draw_texture_rect(frames[2 if airborne else 0], Rect2(-half, -half, half * 2.0, half * 2.0), false, tint)
	draw_set_transform(Vector2.ZERO)


## Sprint a povzbuzení od vůdce (co z toho je rychlejší).
func _hurry(delta: float) -> float:
	var faster := 1.0
	if _sprint > 0.0:
		_sprint -= delta
		faster = data.sprint
	if _rush > 0.0 and not _mired:
		faster = maxf(faster, RUSH)
	_boosted = _rush > 0.0 and not _mired
	if not _mired and not data.flying and data.herd_boost <= 0.0:
		for leader in leaders:
			if leader != self and position.distance_to(leader.position) <= HERD_REACH:
				_boosted = true
				faster = maxf(faster, leader.data.herd_boost)
				break
	if data.pack_boost > 0.0 and not _mired and _in_pack():
		_boosted = true
		faster = maxf(faster, data.pack_boost)
	return faster * moon


## Drží se u něj stádo?
func _in_pack() -> bool:
	var mates := 0
	for other in all:
		if other != self and other.data == data and position.distance_to(other.position) <= PACK_REACH:
			mates += 1
			if mates >= PACK_MATES:
				return true
	return false


## Ponoří se, nebo vyleze z vody.
func dive(down: bool) -> void:
	if down == under:
		return
	under = down
	_splash = SPLASH_TIME
	Zvuk.play("splat", -10.0)
	queue_redraw()


## Balvan v tomhle pruhu zastaví; další se řadí za sebe, ne přes sebe.
func _behind_stone(step: float) -> float:
	var room := INF
	if _next < _points.size() and not stones.is_empty():
		var way := position.direction_to(_points[_next])
		for stone in stones:
			var to := stone.position - position
			if to.dot(way) > 0.0 and absf(to.cross(way)) < 30.0:
				room = minf(room, to.dot(way) - 30.0 - data.radius * 1.5)
		for other in held:
			var to := other.position - position
			if other != self and other.travelled > travelled and to.dot(way) > 0.0 and absf(to.cross(way)) < 30.0:
				room = minf(room, to.length() - (other.data.radius + data.radius) * 1.35)
	if room <= step + 0.5:
		if not held.has(self):
			held.append(self)
		return maxf(room, 0.0)
	held.erase(self)
	return step


## Dopadl sem balvan: kdo je těsně před jeho středem, odskočí před něj.
func clear_of(stone: Vector2) -> void:
	if data.flying or _next >= _points.size():
		return
	var way := position.direction_to(_points[_next])
	var to := stone - position
	var edge := 30.0 + data.radius * 1.5
	if to.dot(way) > 0.0 and to.dot(way) < edge and absf(to.cross(way)) < 30.0:
		_shove = maxf(_shove, edge - to.dot(way))


## Odhození oštěpem. Vrací false, když ho to nedávno potkalo (ať nezůstane stát navěky).
func knock_back(pixels: float) -> bool:
	if _shove_rest > 0.0 or data.boss or _jump_t > 0.0:
		return false
	_shove = pixels
	_shove_rest = 3.0
	_dizzy = 1.3
	return true


func _walk_back(step: float) -> void:
	while alive and step > 0.0 and _next > 0:
		var goal := _points[_next - 1]
		if position.distance_to(goal) < 0.01:
			if _next <= 1:
				break
			_next -= 1
			continue
		var moved := minf(minf(step, position.distance_to(goal)), GameMap.TILE / 2.0)
		position = position.move_toward(goal, moved)
		travelled = maxf(travelled - moved, 0.0)
		step -= moved
		var cell := Vector2i((position / GameMap.TILE).floor())
		if cell != _cell:
			_cell = cell
			entered_cell.emit(self, cell)


## Místo na cestě o tolik pixelů dál.
func point_ahead(distance: float) -> Vector2:
	var at := position
	for i in range(_next, _points.size()):
		var length := at.distance_to(_points[i])
		if length >= distance:
			return at.move_toward(_points[i], distance)
		distance -= length
		at = _points[i]
	return at


## Mršina: zpomalí a tráví, dokud v ní stojí.
func sicken(amount: float, time: float, per_second: float) -> void:
	if not alive or covered:
		return
	if _slow_left <= 0.0 or _sickly or _slow < amount:
		if _slow_left <= 0.0:
			_sickly = true
		_slow = maxf(amount, _slow if _slow_left > 0.0 else 0.0)
		_slow_left = maxf(_slow_left, time)
	var rate := maxf(per_second, _poison.y if _poison.x > 0.0 else 0.0)
	_poison = Vector2(maxf(_poison.x, time), rate)


func _walk(step: float) -> void:
	while alive and step > 0.0 and _next < _points.size():
		# Nejvýš půl dlaždice najednou, ať ani při zaseknutí hry nepřeskočí past.
		var moved := minf(minf(step, position.distance_to(_points[_next])), GameMap.TILE / 2.0)
		position = position.move_toward(_points[_next], moved)
		travelled += moved
		step -= moved
		if position.is_equal_approx(_points[_next]):
			_next += 1
		# Past zraní jen ve chvíli, kdy nepřítel vstoupí na novou dlaždici.
		var cell := Vector2i((position / GameMap.TILE).floor())
		if cell != _cell:
			_cell = cell
			entered_cell.emit(self, cell)


func to_save() -> Dictionary:
	var route: Array = []
	for point in _points:
		route.append([point.x, point.y])
	var spot := _jump_to if _jump_t > 0.0 else position
	return {"data": data.resource_path, "hp": hp, "max_hp": max_hp, "x": spot.x, "y": spot.y,
		"next": _jump_next if _jump_t > 0.0 else _next, "route": route, "travelled": travelled + (_jump_length if _jump_t > 0.0 else 0.0), "slow": _slow, "slow_left": _slow_left, "muddy": _muddy or _sickly, "trap_taken": trap_taken,
		"mired": _mired, "sprinted": _sprinted, "multiplier": _multiplier, "bounty": bounty, "wave": from_wave, "raises": _raise_left,
		"charges": _charges, "judged": _judged, "intro": intro, "intro_hit": intro_hit, "lair": [_lair.x, _lair.y]}


func from_save(state: Dictionary) -> void:
	var route := PackedVector2Array()
	for point in state["route"]:
		route.append(Vector2(point[0], point[1]))
	setup(load(state["data"]), route, 1.0)
	max_hp = state["max_hp"]
	_multiplier = float(state.get("multiplier", max_hp / data.max_hp))
	_mired = bool(state.get("mired", false))
	_sprinted = bool(state.get("sprinted", false))
	bounty = int(state.get("bounty", data.reward))
	from_wave = int(state.get("wave", 0))
	_raise_left = int(state.get("raises", _raise_left))
	_charges = int(state.get("charges", 0))
	_judged = int(state.get("judged", 0))
	# Kolikrát už boss zařval, se pozná z životů.
	if data.screech > 0.0:
		_screeches = 2 - clampi(ceili(float(state["hp"]) / max_hp * 3.0) - 1, 0, 2)
	trap_taken = float(state.get("trap_taken", 0.0))
	hp = state["hp"]
	position = Vector2(state["x"], state["y"])
	_next = int(state["next"])
	travelled = state["travelled"]
	if float(state["slow_left"]) > 0.0:
		slow(state["slow"], state["slow_left"], not state.get("muddy", false))
	if _next < route.size():
		_angle = (route[_next] - position).angle()
	# Uložená hra uprostřed příchodu: scéna pokračuje.
	if float(state.get("intro", -1.0)) >= 0.0:
		intro = float(state["intro"])
		intro_hit = float(state.get("intro_hit", -1.0))
		_lair = Vector2(state["lair"][0], state["lair"][1])
		covered = true
		z_index = 1
	# Ať past nezraní podruhé hned po načtení.
	_cell = Vector2i((position / GameMap.TILE).floor())


## thrown = zasáhlo ho hovno (smrdí), jinak jen uvízl v bahně.
func slow(amount: float, time: float, thrown: bool = true) -> void:
	_muddy = not thrown
	_sickly = false
	_slow = amount
	_slow_left = time
	if thrown and not stinkers.has(self):
		stinkers.append(self)
	elif not thrown:
		stinkers.erase(self)


func is_slowed() -> bool:
	return _slow_left > 0.0 or _mud > 0.0


func take_damage(amount: float) -> void:
	if not alive or covered or _guard > 0.0:
		return
	if intro >= 0.0:
		_hurt = 0.15
		if intro_hit < 0.0:
			intro_hit = intro
		return
	amount *= 1.0 - data.armor
	hp -= amount
	_hurt = 0.15
	if data.sprint > 0.0 and not _sprinted and hp > 0.0 and hp < max_hp * 0.6 and _mud_here() <= 0.0:
		_sprinted = true
		_sprint = SPRINT_TIME
		Zvuk.play("boar")
	if hp <= 0.0 and data.becomes != null:
		_shed()
		return
	if hp <= 0.0:
		alive = false
		_leave()
		# wolf, boar, bear, hippo, mammoth: zvuk se jmenuje stejně jako zvíře.
		var kind := data.resource_path.get_file().get_basename()
		# Dinosauři a novější zvířata vlastní zvuk nemají, půjčují si zvířecí.
		kind = {"compsognathus": "boar", "velociraptor": "wolf", "stegosaurus": "hippo", "triceratops": "bear", "brachiosaurus": "mammoth", "tyrannosaurus": "mammoth", "parasaurolophus": "hippo", "dilophosaurus": "wolf",
			"jelen": "boar", "zebra": "boar", "los": "hippo", "krokodyl": "hippo", "lev": "bear", "tygr": "bear", "bizon": "mammoth", "pizmon": "mammoth", "sob": "mammoth", "kostlivec": "bones", "zombivlk": "bones", "had": "hiss", "snek": "splat", "cerv": "splat", "larva": "splat",
			"dingo": "wolf", "hyena": "wolf", "zirafa": "bear", "slon": "mammoth", "nosorozec": "mammoth", "vydra": "boar", "tapir": "boar", "pakun": "boar", "buvol": "mammoth", "rak": "splat", "varan": "hiss", "ropucha": "splat", "aligator": "hiss", "svab": "splat", "zombie": "growl", "vdova": "splat", "sklipkan": "splat", "pavoucek": "splat"}.get(kind, "hippo" if kind.begins_with("turtle") else kind)
		Zvuk.play("hiss" if kind == "smrtak" else "bird1" if data.flying else kind)
		died.emit(self)
		queue_free()


## Vyhrabává se z hrobu, teprve pak jde.
func rise_up() -> void:
	_rising = RISE_TIME
	scale = Vector2.ONE * 0.3


## Smrťák jedno oživení spotřeboval.
func spend_raise() -> void:
	_raise_left -= 1


## Vyleze z krunýře (nebo z masa): stejné místo na cestě, jiné tělo a nové životy.
func _shed() -> void:
	var one_hit := data.one_more_hit
	var old := Art.file_of(data)
	if old.begins_with("turtle") and get_parent() != null:
		var shell := Krunyr.new()
		shell.file = old
		shell.radius = data.radius
		shell.angle = _angle
		shell.position = position
		get_parent().add_child(shell)
		_hatch = HATCH_TIME
	data = data.becomes
	max_hp = data.max_hp * _multiplier
	# Vlk bez masa drží už jen na jednu ránu.
	hp = 1.0 if one_hit else max_hp
	trap_taken = 0.0
	bounty = data.reward
	_guard = maxf(0.35, _hatch)
	Zvuk.play("bones" if one_hit else "splat")


## Nové tělo se vysouká z prasklého krunýře: přikrčené vyroste, zatřese se a protáhne.
func _draw_hatch() -> void:
	var t := 1.0 - _hatch / HATCH_TIME
	# Dokud krunýř praská, není nic vidět.
	var out := clampf((t - 0.36) / 0.42, 0.0, 1.0)
	if out <= 0.0:
		return
	var grow := 0.35 + 0.65 * out + 0.22 * sin(PI * out)
	var shake := sin(t * 60.0) * 0.16 * clampf((t - 0.72) / 0.28, 0.0, 1.0) * clampf(_hatch / 0.25, 0.0, 1.0)
	var file := Art.file_of(data)
	var half := data.radius * Animal.SIZE / 2.0
	Fx.soft(self, Vector2(3, 6), data.radius * 1.3 * out, Color(0, 0, 0, 0.42))
	draw_set_transform(Vector2(0, -sin(PI * out) * 16.0), _angle + shake, Vector2(grow, grow))
	draw_texture_rect(Art.named(file + "_0"), Rect2(-half, -half, half * 2.0, half * 2.0), false,
		Color.WHITE.lerp(Color(1.9, 1.7, 1.4), 1.0 - out))
	draw_set_transform(Vector2.ZERO)


## Zatroubí, když má koho popohnat.
func _trumpet(delta: float) -> void:
	_toot_in -= delta
	if _toot_in > 0.0:
		return
	_toot_in = data.trumpet_every
	_toot = TOOT_TIME
	for other in all:
		if other != self and position.distance_to(other.position) <= HERD_REACH:
			other._rush = RUSH_TIME
	Zvuk.play("trumpet")


## Napřáhne se a plivne na nejbližší jednotku, která ještě vidí. Vrací true, dokud stojí.
func _spits(delta: float) -> bool:
	if _spit > 0.0:
		_spit -= delta
		if _spit <= 0.0 and is_instance_valid(_spit_at) and get_parent() != null:
			var glob := Plivanec.new()
			glob.from = position + Vector2.from_angle(_angle) * data.radius * 1.5
			glob.unit = _spit_at
			get_parent().add_child(glob)
		return true
	_spit_in -= delta
	if _spit_in > 0.0:
		return false
	var best := SPIT_REACH
	_spit_at = null
	for unit: Node2D in get_tree().get_nodes_in_group("units"):
		if unit.can_be_blinded() and position.distance_to(unit.position) <= best:
			best = position.distance_to(unit.position)
			_spit_at = unit
	if _spit_at == null:
		_spit_in = 0.3
		return false
	_spit_in = data.spit_every
	_spit = SPIT_WIND
	_angle = (_spit_at.position - position).angle()
	return true


func facing() -> float:
	return _angle


func _draw() -> void:
	if intro >= 0.0:
		Prichod.paint(self, data, intro, _lair - position, _lair.direction_to(_lair_home()), _hippo_from(), _hurt)
		return
	if _calling > 0.0:
		# Rudé kruhy: volá posily.
		var t := 1.0 - _calling / CALL_TIME
		for i in 2:
			var k := fposmod(t * 2.0 + i * 0.5, 1.0)
			Fx.ring(self, Vector2.ZERO, data.radius * (0.8 + k * 1.6), Color(0.95, 0.15, 0.1, 1.0 - k))
	if data.rams:
		if _fury > 0:
			_draw_fury()
			return
		Fx.soft(self, Vector2.ZERO, data.radius * (1.8 + 0.2 * sin(_pulse * 3.0)), Color(0.55, 0.08, 0.02, 0.5))
	elif data.boss:
		# Temná záře, aby bylo na první pohled jasné, kdo je tady šéf.
		var beat := 0.5 + 0.5 * sin(_pulse * 3.0)
		# Aligátor má záři krvavou, fialová by mu přebarvila černou kůži.
		var glow := Color(0.42, 0.02, 0.0, 0.32 + 0.16 * beat) if Art.file_of(data) == "aligator" else Color(0.38, 0.05, 0.55, 0.55 + 0.2 * beat)
		Fx.soft(self, Vector2.ZERO, data.radius * (1.9 + 0.25 * beat), glow)
		for i in 5:
			var t := fposmod(_pulse * 0.45 + i * 0.2, 1.0)
			var at := Vector2.from_angle(i * 1.9 + t) * data.radius * (0.9 + t) + Vector2(0, t * 36.0)
			Fx.dot(self, at, 4.5 * (1.0 - t), Color(0.05, 0.02, 0.08, 1.0 - t))
	if _screeching > 0.0:
		# Kruhy řevu se šíří až tam, kde jednotky ohluší.
		var t := 1.0 - _screeching / SCREECH_TIME
		for i in 3:
			var k := clampf(t * 1.4 - i * 0.18, 0.0, 1.0)
			if k > 0.0 and k < 1.0:
				Fx.ring(self, Vector2.ZERO, lerpf(data.radius, SCREECH_REACH, k), Color(0.75, 0.35, 0.95, 1.0 - k))
	# Na místě mává dál.
	if _sprint > 0.0 or _boosted:
		_draw_wind()
	if _hatch > 0.0:
		_draw_hatch()
		return
	if _shove > 0.0:
		# Šmouhy po zemi: letí pozadu.
		var ahead := Vector2.from_angle(_angle)
		for i in 3:
			var off := ahead.orthogonal() * (i - 1) * data.radius * 0.7
			draw_line(off + ahead * data.radius, off + ahead * (data.radius + 26.0 + (i % 2) * 12.0), Color(0.93, 0.85, 0.65, 0.85), 4.0, true)
	var tumble := sin(_shove * 0.09) * 0.7 if _shove > 0.0 else 0.0
	var jerk := Vector2.ZERO
	if _spit > 0.0:
		# Napřáhne se dozadu a vyrazí hlavou vpřed.
		var t := 1.0 - _spit / SPIT_WIND
		jerk = Vector2.from_angle(_angle) * (-16.0 * sin(PI * minf(t * 1.3, 1.0)) if t < 0.77 else 14.0)
	if _thump > 0.0:
		var k := 1.0 - _thump / THUMP_TIME
		Fx.ring(self, Vector2.ZERO, data.radius * (0.9 + k * 1.4), Color(0.85, 0.75, 0.52, 1.0 - k))
	if _jump_t > 0.0:
		_draw_jump()
	elif under:
		_draw_under()
	else:
		Animal.draw(self, data, jerk, _angle + tumble, travelled + _calling * 90.0, _hurt)
	if _splash > 0.0:
		var k := 1.0 - _splash / SPLASH_TIME
		for i in 2:
			Fx.ring(self, Vector2.ZERO, data.radius * (0.7 + k * (1.1 + i * 0.6)), Color(0.9, 0.97, 1.0, (1.0 - k) * (0.9 - i * 0.3)))
		for i in 7:
			var drop := Vector2.from_angle(i * TAU / 7.0 + 0.4) * data.radius * (0.5 + k * 1.2)
			Fx.dot(self, drop + Vector2(0, -sin(PI * k) * 18.0), 3.6 * (1.0 - k) + 1.0, Color(0.85, 0.95, 1.0, 1.0 - k))
	if _toot > 0.0:
		# Zvukové vlny od hlavy.
		var mouth := Vector2.from_angle(_angle) * data.radius * 1.4
		for i in 3:
			var k := fposmod((TOOT_TIME - _toot) * 1.8 + i / 3.0, 1.0)
			var reach := 16.0 + k * 74.0
			for side in [-1.0, 1.0]:
				draw_arc(mouth, reach, _angle + side * 0.25, _angle + side * 1.15, 10, Color(0.2, 0.1, 0.0, 1.0 - k), 8.0, true)
				draw_arc(mouth, reach, _angle + side * 0.25, _angle + side * 1.15, 10, Color(1.0, 0.85, 0.3, 1.0 - k), 4.0, true)
	if _dizzy > 0.0 and _shove <= 0.0:
		# Hvězdičky kolem hlavy: je omámený.
		for i in 3:
			var at := Vector2.from_angle(_dizzy * 7.0 + i * TAU / 3.0) * Vector2(data.radius, data.radius * 0.4) + Vector2(0, -data.radius * 1.2)
			Fx.dot(self, at, 5.0, Color(0.25, 0.15, 0.0))
			Fx.dot(self, at, 3.2, Color(1.0, 0.88, 0.2))
	if is_slowed():
		_draw_slowed()
	var r := data.radius
	if _burn.x > 0.0:
		for i in 4:
			var t := fposmod(_burn.x * 2.2 + i * 0.25, 1.0)
			var at := Vector2((i - 1.5) * r * 0.45, -r * 0.1 - (1.0 - t) * r * 1.1)
			Fx.soft(self, at, r * 0.55 * t + 2.0, Color(1.0, 0.45, 0.08, 0.85 * t))
			Fx.dot(self, at, r * 0.16 * t, Color(1.0, 0.9, 0.35, t))
	if _poison.x > 0.0:
		for i in 3:
			var t := fposmod(_poison.x * 1.1 + i / 3.0, 1.0)
			Fx.dot(self, Vector2((i - 1) * r * 0.55, -(1.0 - t) * r * 1.3), 2.0 + 2.5 * t, Color(0.72, 0.25, 0.85, 0.9 * t))
	# Boss má pruh nahoře na obrazovce.
	if (not data.boss or endless) and not covered:
		Animal.bar(self, data, Vector2.ZERO, hp / max_hp)


## Potopený: nad hladinou jen hlava a kruhy na vodě.
func _draw_under() -> void:
	var file := Art.file_of(data) + "_ponor"
	var frames := Art.strip(file)
	if frames.is_empty():
		return
	var half := data.radius * Animal.SIZE / 2.0
	var tint := Color.WHITE if _hurt <= 0.0 else Color.WHITE.lerp(Color(2.4, 1.3, 1.2), clampf(_hurt / 0.15, 0.0, 1.0))
	draw_set_transform(Vector2.ZERO, _angle)
	draw_texture_rect(frames[int(fposmod(travelled / 44.0, 1.0) * frames.size())], Rect2(-half, -half, half * 2.0, half * 2.0), false, tint)
	draw_set_transform(Vector2.ZERO)


## Rozzuřený nosorožec: rudá záře, praskající zem, hrabání, pára z nozder a rozběh se šmouhami.
func _draw_fury() -> void:
	var ahead := Vector2.from_angle(_angle)
	var side := ahead.orthogonal()
	var r := data.radius
	var t := _fury_t if _fury == 1 else RAGE_TIME + _fury_t
	var heat := clampf(t / 0.6, 0.0, 1.0)
	if _fury == 3:
		heat = 1.0 - clampf(_fury_t / RECOVER_TIME, 0.0, 1.0) * 0.7
	var beat := 0.55 + 0.45 * sin(t * 15.0)
	# Praskliny pod nohama.
	if _fury == 1 and _fury_t > 0.35:
		var grow := clampf((_fury_t - 0.35) / 0.6, 0.0, 1.0)
		for i in 7:
			var crack := PackedVector2Array([Vector2.ZERO])
			var at := Vector2.ZERO
			var a := i * TAU / 7.0 + 0.3
			for j in int(1 + 4 * grow):
				a += sin(i * 3.7 + j * 2.1) * 0.6
				at += Vector2.from_angle(a) * r * 0.55
				crack.append(at)
			if crack.size() > 1:
				draw_polyline(crack, Color(0.22, 0.1, 0.04, 0.85), 3.5, true)
	Fx.soft(self, Vector2.ZERO, r * (2.0 + 0.3 * beat), Color(1.0, 0.16, 0.05, (0.35 + 0.35 * beat) * heat))
	if _fury == 1:
		# Řev: rudé kruhy.
		for start: float in [0.75, 1.0]:
			var k := (_fury_t - start) / 0.45
			if k > 0.0 and k < 1.0:
				draw_arc(Vector2.ZERO, r * (0.9 + k * 3.6), 0.0, TAU, 48, Color(1.0, 0.25, 0.1, 1.0 - k), 9.0 - 6.0 * k, true)
		# Hrabe přední nohou, prach letí dozadu.
		for i in 6:
			var k := fposmod(_fury_t * 2.4 + i / 6.0, 1.0)
			Fx.soft(self, -ahead * (r * 1.1 + k * r * 1.8) + side * (i % 3 - 1) * r * 0.5, r * (0.16 + k * 0.4), Color(0.87, 0.75, 0.55, 0.85 * (1.0 - k) * heat))
	var file := Art.file_of(data)
	var half := r * Animal.SIZE / 2.0
	var box := Rect2(-half, -half, half * 2.0, half * 2.0)
	var frame: Texture2D = Art.named(file + "_zuri%d" % (int(_fury_t * 12.0) % 4 if _fury != 3 else 4))
	# Hází hlavou, při rozběhu se natáhne.
	var shake := sin(t * 34.0) * 0.07 if _fury == 1 else sin(_fury_t * 22.0) * 0.12 * (1.0 - _fury_t / RECOVER_TIME) if _fury == 3 else 0.0
	var long := 1.0 + 0.14 * clampf(_fury_t / CHARGE_TIME, 0.0, 1.0) if _fury == 2 else 1.0
	var back := -ahead * 14.0 * clampf((_fury_t - 0.9) / 0.4, 0.0, 1.0) if _fury == 1 else Vector2.ZERO
	draw_set_transform(back + Vector2(5, 9), _angle, Vector2(1.45, 0.95))
	Fx.soft(self, Vector2.ZERO, r * 1.15, Color(0, 0, 0, 0.42))
	draw_set_transform(Vector2.ZERO)
	if _fury == 2:
		for i in 3:
			draw_line(side * (i - 1) * r * 0.8 - ahead * r * 1.4, side * (i - 1) * r * 0.8 - ahead * (r * 3.4 + (i % 2) * 26.0), Color(1.0, 0.96, 0.86, 0.8), 4.0, true)
		for i in 2:
			draw_set_transform(-ahead * (62.0 - i * 32.0), _angle, Vector2(long, 1.0 / sqrt(long)))
			draw_texture_rect(frame, box, false, Color(1.0, 0.6, 0.45, 0.2 + i * 0.14))
		for i in 6:
			var k := fposmod(_fury_t * 5.0 + i / 6.0, 1.0)
			Fx.soft(self, -ahead * (r * 1.2 + k * r * 2.6) + side * (i % 3 - 1) * r * 0.8, r * (0.2 + k * 0.6), Color(0.87, 0.75, 0.55, 0.8 * (1.0 - k)))
	draw_set_transform(back, _angle + shake, Vector2(long, 1.0 / sqrt(long)))
	draw_texture_rect(frame, box, false, Color.WHITE if _hurt <= 0.0 else Color(2.0, 1.3, 1.2))
	draw_set_transform(Vector2.ZERO)
	# Pára z nozder.
	if _fury == 1:
		for sign: float in [-1.0, 1.0]:
			for i in 3:
				var k := fposmod(_fury_t * 2.2 + i / 3.0, 1.0)
				Fx.soft(self, back + ahead * (r * 1.9 + k * 26.0) + side * sign * (r * 0.2 + k * 20.0), 5.0 + k * 11.0, Color(0.96, 0.94, 0.9, 0.9 * (1.0 - k) * heat))


## Čáry za zadkem: zrovna běží rychleji.
func _draw_wind() -> void:
	var back := Vector2.from_angle(_angle + PI)
	var side := Vector2(-back.y, back.x)
	var r := data.radius
	for i in 3:
		var age := fposmod(travelled / 30.0 + i / 3.0, 1.0)
		var from := back * (r * 1.3 + age * 10.0) + side * (i - 1) * r * 0.6
		draw_line(from, from + back * (10.0 + r * 0.4), Color(1, 1, 1, 0.75 * (1.0 - age * 0.6)), 2.5, true)


func _draw_slowed() -> void:
	if _sickly:
		return
	var r := data.radius
	if _muddy or _mud > 0.0:
		# Cákance bahna od nohou.
		for i in 3:
			var hop := absf(sin(travelled * 0.2 + i * 2.0))
			Fx.dot(self, Vector2(-0.8 + i * 0.8, 0.75 + (i % 2) * 0.2 - hop * 0.35) * r, r * 0.17, Color(0.37, 0.26, 0.15))
		return
	# Smrad se vlní nahoru a kolem krouží mouchy.
	for i in 3:
		var t := fposmod(_slow_left * 0.8 + i / 3.0, 1.0)
		var up := 1.0 - t
		Fx.soft(self, Vector2(sin(up * 7.0 + i * 2.0) * 6.0 + (i - 1) * r * 0.6, -r * 0.2 - up * 30.0), 6.0 + up * 8.0, Color(0.52, 0.6, 0.2, 0.75 * t))
	var fly := Animal.Art.named("fx_fly")
	for i in 3:
		var turn := _slow_left * (6.0 + i) + i * 2.1
		draw_texture_rect(fly, Rect2(Vector2(cos(turn) * r * 1.1, sin(turn * 1.3) * r * 0.6 - r * 0.7) - Vector2(5, 4), Vector2(10, 8)), false)
