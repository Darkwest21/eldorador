class_name Enemy
extends Node2D

signal died(enemy: Enemy)
signal reached_base(enemy: Enemy)
signal entered_cell(enemy: Enemy, cell: Vector2i)
signal summoned(enemy: Enemy)
## Smrťák zvedá padlé.
signal raising(enemy: Enemy)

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
## Jak velký odstup drží ostatní od zvířete, které smrdí.
const STINK_GAP := 34.0
## Hoření a otrava: Vector2(zbývá sekund, ztráta za sekundu).
var _burn := Vector2.ZERO
var _poison := Vector2.ZERO

## Všechna živá zvířata na bojišti.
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


func setup(enemy_data: EnemyData, points: PackedVector2Array, hp_multiplier: float) -> void:
	data = enemy_data
	max_hp = data.max_hp * hp_multiplier
	hp = max_hp
	_multiplier = hp_multiplier
	bounty = data.reward
	_points = _past_edge(points)
	position = _points[0]
	if data.flying:
		z_index = 1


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
	_shove_rest = maxf(_shove_rest - delta, 0.0)
	_dizzy = maxf(_dizzy - delta, 0.0)
	if _next < _points.size() and _shove <= 0.0:
		var wanted := (_points[_next] - position).angle()
		if absf(angle_difference(_angle, wanted)) > 0.01:
			_angle = lerp_angle(_angle, wanted, minf(delta * 10.0, 1.0))
	_hurt = maxf(_hurt - delta, 0.0)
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
	if data.flying:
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
	return faster * moon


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
	if _shove_rest > 0.0 or data.boss:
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
	return {"data": data.resource_path, "hp": hp, "max_hp": max_hp, "x": position.x, "y": position.y,
		"next": _next, "route": route, "travelled": travelled, "slow": _slow, "slow_left": _slow_left, "muddy": _muddy or _sickly, "trap_taken": trap_taken,
		"mired": _mired, "sprinted": _sprinted, "multiplier": _multiplier, "bounty": bounty, "raises": _raise_left}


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
	_raise_left = int(state.get("raises", _raise_left))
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
			"svab": "splat", "zombie": "growl", "vdova": "splat", "sklipkan": "splat", "pavoucek": "splat"}.get(kind, "hippo" if kind.begins_with("turtle") else kind)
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
	if _calling > 0.0:
		# Rudé kruhy: volá posily.
		var t := 1.0 - _calling / CALL_TIME
		for i in 2:
			var k := fposmod(t * 2.0 + i * 0.5, 1.0)
			Fx.ring(self, Vector2.ZERO, data.radius * (0.8 + k * 1.6), Color(0.95, 0.15, 0.1, 1.0 - k))
	if data.boss:
		# Temná záře, aby bylo na první pohled jasné, kdo je tady šéf.
		var beat := 0.5 + 0.5 * sin(_pulse * 3.0)
		Fx.soft(self, Vector2.ZERO, data.radius * (1.9 + 0.25 * beat), Color(0.38, 0.05, 0.55, 0.55 + 0.2 * beat))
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
	Animal.draw(self, data, jerk, _angle + tumble, travelled + _calling * 90.0, _hurt)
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
	if not data.boss and not covered:
		Animal.bar(self, data, Vector2.ZERO, hp / max_hp)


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
