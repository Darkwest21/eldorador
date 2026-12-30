class_name WaveManager
extends Node
## Skládá vlny z dat nepřátel a spouští je.

signal spawn_requested(data: EnemyData, hp_multiplier: float)
signal wave_started(number: int)
## Hráč pustil vlnu dřív, seconds = kolik čekání přeskočil.
signal skipped(seconds: float)

var wave: int = 0
## Zbývá sekund do automatického startu, -1 = neodpočítává se.
var countdown: float = -1.0
## Číslo poslední vlny mapy (0 = bez konce).
var last := 0
## Poslední vlna mapy. Za ní (po dohrání) chodí jen nejsilnější zvířata téhle mapy.
var goal := 0
const STRONGEST := 5
## Po dohrání přijde boss mapy v každé třetí vlně, počínaje první.
const BOSS_EVERY := 3
## Násobek odměny za zvíře, které právě vybíhá, a zbytek po zaokrouhlení.
var _pay := 1.0
## Ze které vlny je zvíře, které zrovna vybíhá.
var spawning_wave := 0
var _carry := 0.0

var _config: GameConfig
## Vlny, ze kterých ještě vybíhají: {"queue", "timer", "wave"}. Běží vedle sebe.
var _streams: Array[Dictionary] = []
## Kolik vln hráč poslal navíc, než se pole vyčistilo.
var _extra := 0
## Krátká mezera mezi dvěma zvířaty, ať dvě vlny nevyběhnou přes sebe.
var _gap := 0.0
const EXTRA := 2
## Od které vlny slabá zvířata přestanou chodit. Jejich odměny dostanou ta zbylá.
const RETIRE := {"wolf": 12, "boar": 16, "dingo": 12, "hyena": 16, "vydra": 12, "tapir": 16}
const GAP := 0.3
const ESCORT_GAP := 0.45
## Mapa může posunout, od které vlny kdo chodí (0 = vůbec).
var shift: Dictionary = {}
## Na mapě chodí jen ti, kdo jsou v "shift".
var only := false
## Finální boss mapy (null = žádný): přijde sám po chvilce za poslední vlnou.
var boss: EnemyData
const BOSS_WAIT := 5.0
## Vzácní hosté mapy: jméno -> [od které vlny, šance na vlnu]. Přijde vždy jen jeden.
## Mapa může mít vlny tvrdší než obecné nastavení (-1 = podle game.tres).
var growth := -1.0
var late_growth := -1.0
var rare: Dictionary = {}
## Vzácní, kteří za hru přijdou jen párkrát: jméno -> čísla vln (losuje se na začátku).
var visits: Dictionary = {}


## Z mapy "seldom": jméno -> [nejméně, nejvíc, od vlny, do vlny].
func plan_visits(seldom: Dictionary) -> void:
	visits = {}
	for name: String in seldom:
		var rule: Array = seldom[name]
		var free: Array = range(int(rule[2]), int(rule[3]) + 1)
		free.shuffle()
		visits[name] = free.slice(0, randi_range(int(rule[0]), int(rule[1])))


func setup(config: GameConfig) -> void:
	_config = config
	# První vlnu pouští vždy hráč sám, odpočet běží až od druhé.
	countdown = -1.0


func is_spawning() -> bool:
	return not _streams.is_empty()


## Ještě vybíhají nebo žijí zvířata.
func _busy() -> bool:
	return is_spawning() or not Enemy.all.is_empty()


## Než se pole vyčistí, jde poslat nejvýš dvě vlny navíc.
func can_send() -> bool:
	# Po poslední vlně mapy už není co posílat (dokud není mapa dohraná).
	if last > 0 and wave >= last:
		return false
	# Po poražení posledního bosse (mapa dohraná) se vlny posílají bez omezení, na vlastní riziko.
	if last == 0 and goal > 0 and wave >= goal:
		return true
	return _extra < EXTRA or not _busy()


## Testovací režim: zahodí rozjeté vlny a hned pustí zadanou.
func jump_to(number: int) -> void:
	_streams.clear()
	_extra = 0
	_gap = 0.0
	countdown = -1.0
	wave = number - 1
	last = maxi(last, number)
	start_next_wave()
	# Zkouška bosse: obyčejná zvířata se přeskočí, ať se nečeká.
	if boss != null:
		_streams[-1]["queue"] = [boss]
		_streams[-1]["timer"] = 1.0


func start_next_wave() -> void:
	if not can_send():
		return
	_extra = _extra + 1 if _busy() else 0
	# Když odpočet ještě ani nezačal (nepřátelé z minulé vlny žijí), přeskakuje se celá pauza.
	if wave > 0:
		var saved := countdown if countdown >= 0.0 else _config.wave_pause
		if saved > 0.0:
			skipped.emit(saved)
	wave += 1
	countdown = -1.0
	var queue: Array[EnemyData] = _endless() if goal > 0 and wave > goal else _regular()
	var pay := _retire(queue)
	if boss != null and (wave == last or (goal > 0 and wave > goal and (wave - goal - 1) % BOSS_EVERY == 0)):
		queue.append(boss)
	if not queue.is_empty():
		_streams.append({"queue": queue, "timer": 0.0, "wave": wave, "pay": pay})
	wave_started.emit(wave)


## Vlna do poslední vlny mapy.
func _regular() -> Array[EnemyData]:
	var queue: Array[EnemyData] = []
	for resource in _config.enemies:
		var data := resource as EnemyData
		var first: int = shift.get(data.resource_path.get_file().get_basename(), 0 if only else data.first_wave)
		if first == 0 or wave < first or (wave - first) % maxi(data.every, 1) != 0:
			continue
		var count := data.base_count + int(data.count_per_wave * (wave - first))
		if data.appear < 1.0 and randf() > data.appear:
			continue
		var rare := data.rare as EnemyData
		for i in count:
			# Napoprvé přijde vždycky ta obyčejná.
			queue.append(rare if rare != null and wave > first and randf() < data.rare_chance else data)
			for j in data.escort_count:
				queue.append(data.escort as EnemyData)
	for guest: String in rare:
		if wave >= int(rare[guest][0]) and randf() < float(rare[guest][1]):
			queue.insert(randi() % (queue.size() + 1), load("res://data/enemies/%s.tres" % guest))
	for guest: String in visits:
		for at: Variant in visits[guest]:
			if int(at) == wave:
				queue.insert(randi() % (queue.size() + 1), load("res://data/enemies/%s.tres" % guest))
	return queue


## Po dohrání: jen nejsilnější zvířata, která na mapě chodila. Počet doroste na velikost poslední
## vlny, pak rostou už jen životy. Hosté z jiných map nechodí.
func _endless() -> Array[EnemyData]:
	var pool: Array = []
	for resource in _config.enemies:
		var data := resource as EnemyData
		var first: int = shift.get(data.resource_path.get_file().get_basename(), 0 if only else data.first_wave)
		if not data.boss and first > 0 and first <= goal:
			pool.append([data, first])
	pool.sort_custom(func(a: Array, b: Array) -> bool: return a[0].max_hp > b[0].max_hp)
	var groups: Array = []
	for item: Array in pool.slice(0, STRONGEST):
		var data: EnemyData = item[0]
		for i in maxi(data.base_count + int(data.count_per_wave * (goal - int(item[1]))), 1):
			var group: Array = [data]
			for j in data.escort_count:
				group.append(data.escort)
			groups.append(group)
	# Vlna je stejně velká jako poslední vlna mapy: silná zvířata se opakují dokola.
	var now := wave
	wave = goal
	var full := _regular()
	_retire(full)
	wave = now
	var queue: Array[EnemyData] = []
	var picked: Array = []
	var next := 0
	groups.shuffle()
	# Prvních pár vln po dohrání přibývá postupně (od 30 % do 100 %), ať to neskočí naráz.
	var size := roundi(full.size() * clampf(0.3 + 0.1 * (wave - goal - 1), 0.3, 1.0))
	while not groups.is_empty() and queue.size() < size:
		var group: Array = groups[next % groups.size()]
		picked.append(group)
		for data: EnemyData in group:
			queue.append(data)
		next += 1
	picked.shuffle()
	queue.clear()
	for group: Array in picked:
		for data: EnemyData in group:
			queue.append(data)
	return queue


## Vyřadí z vlny slabá zvířata a vrátí, kolikrát větší odměnu pak mají ostatní.
func _retire(queue: Array[EnemyData]) -> float:
	var keep: Array[EnemyData] = []
	var lost := 0
	var kept := 0
	for data in queue:
		var from: int = RETIRE.get(data.resource_path.get_file().get_basename(), 0)
		if from > 0 and wave >= from:
			lost += data.reward
		else:
			keep.append(data)
			kept += data.reward
	if keep.is_empty() or kept == 0:
		return 1.0
	queue.assign(keep)
	return 1.0 + float(lost) / kept


func bounty_of(reward: int) -> int:
	var exact := reward * _pay + _carry
	var whole := floori(exact + 0.001)
	_carry = maxf(exact - whole, 0.0)
	return whole


func _process(delta: float) -> void:
	if is_spawning():
		_run_streams(delta)
	elif countdown >= 0.0:
		countdown -= delta
		if countdown <= 0.0:
			# Vlna začíná sama, nic se nepřeskočilo.
			countdown = 0.0
			start_next_wave()
	elif wave > 0 and Enemy.all.is_empty() and (last == 0 or wave < last):
		# Vlna je poražená, začíná pauza.
		countdown = _config.wave_pause
		_extra = 0


## Z každé rozběhnuté vlny vybíhají zvířata vlastním tempem.
func _run_streams(delta: float) -> void:
	_gap -= delta
	var due: Dictionary = {}
	for stream in _streams:
		stream["timer"] -= delta
		if stream["timer"] <= 0.0 and (due.is_empty() or stream["timer"] < due["timer"]):
			due = stream
	if due.is_empty() or _gap > 0.0:
		return
	var data: EnemyData = due["queue"].pop_front()
	# Družina vůdce vybíhá hned za ním, ať se drží pohromadě.
	var quick := int(due.get("quick", 0))
	due["quick"] = data.escort_count if data.escort_count > 0 else maxi(quick - 1, 0)
	due["timer"] = ESCORT_GAP if int(due["quick"]) > 0 else data.spawn_interval
	_gap = GAP
	if due["queue"].is_empty():
		_streams.erase(due)
	elif due["queue"][0].boss:
		# Chvilka ticha, ať je jasné, že tohle je něco jiného.
		due["timer"] = BOSS_WAIT
	_pay = float(due.get("pay", 1.0))
	spawning_wave = int(due["wave"])
	spawn_requested.emit(data, hp_multiplier(due["wave"]))
	spawning_wave = 0
	_pay = 1.0


## Nejstarší vlna, ze které ještě někdo čeká na vyběhnutí (0 = nikdo).
func oldest_waiting() -> int:
	var low := 0
	for stream in _streams:
		if low == 0 or int(stream["wave"]) < low:
			low = int(stream["wave"])
	return low


## Kolikrát víc životů mají nepřátelé v dané vlně. Od pozdních vln roste čím dál rychleji.
func hp_multiplier(number: int) -> float:
	var late := maxi(number - _config.late_wave, 0)
	var each := growth if growth >= 0.0 else _config.hp_growth_per_wave
	var more := late_growth if late_growth >= 0.0 else _config.hp_late_growth
	return 1.0 + each * (number - 1) + more * late * late


func to_save() -> Dictionary:
	return {"wave": wave, "countdown": countdown, "extra": _extra, "visits": visits,
		"streams": _streams.map(func(stream: Dictionary) -> Dictionary: return {
			"wave": stream["wave"], "timer": stream["timer"], "quick": stream.get("quick", 0), "pay": stream.get("pay", 1.0),
			"queue": stream["queue"].map(func(data: EnemyData) -> String: return data.resource_path)})}


func from_save(state: Dictionary) -> void:
	wave = maxi(int(_number(state, "wave", wave)), 0)
	countdown = _number(state, "countdown", countdown)
	_extra = int(state.get("extra", 0))
	if state.get("visits") is Dictionary:
		visits = state["visits"]
	if wave == 0:
		countdown = -1.0
	_streams.clear()
	# Starší uložená hra měla jen jednu frontu.
	var saved: Variant = state.get("streams", [state])
	for stream in saved if saved is Array else []:
		if not stream is Dictionary or not stream.get("queue") is Array:
			continue
		var queue: Array[EnemyData] = []
		for path in stream["queue"]:
			if path is String and ResourceLoader.exists(path):
				queue.append(load(path))
		if not queue.is_empty():
			_streams.append({"queue": queue, "timer": _number(stream, "timer", 0.0),
				"wave": int(stream.get("wave", wave)), "quick": int(stream.get("quick", 0)), "pay": float(stream.get("pay", 1.0))})


func _number(state: Dictionary, key: String, otherwise: float) -> float:
	return state[key] if state.get(key) is float else otherwise
