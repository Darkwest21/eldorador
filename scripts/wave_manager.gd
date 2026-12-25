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

var _config: GameConfig
var _queue: Array[EnemyData] = []
var _spawn_timer: float = 0.0
## Mapa může posunout, od které vlny kdo chodí (0 = vůbec).
var shift: Dictionary = {}


func setup(config: GameConfig) -> void:
	_config = config
	# První vlnu pouští vždy hráč sám, odpočet běží až od druhé.
	countdown = -1.0


func is_spawning() -> bool:
	return not _queue.is_empty()


func start_next_wave() -> void:
	var busy := is_spawning()
	# Odpočet běží jen se zapnutými automatickými vlnami. Když ještě ani nezačal
	# (nepřátelé z minulé vlny žijí), přeskakuje se celá pauza.
	if Settings.auto_wave and not busy and wave > 0:
		var saved := countdown if countdown >= 0.0 else _config.wave_pause
		if saved > 0.0:
			skipped.emit(saved)
	wave += 1
	countdown = -1.0
	for resource in _config.enemies:
		var data := resource as EnemyData
		var first: int = shift.get(data.resource_path.get_file().get_basename(), data.first_wave)
		if first == 0 or wave < first or (wave - first) % maxi(data.every, 1) != 0:
			continue
		var count := data.base_count + int(data.count_per_wave * (wave - first))
		var rare := data.rare as EnemyData
		for i in count:
			# Napoprvé přijde vždycky ta obyčejná.
			_queue.append(rare if rare != null and wave > first and randf() < data.rare_chance else data)
	if not busy:
		_spawn_timer = 0.0
	wave_started.emit(wave)


func _process(delta: float) -> void:
	if is_spawning():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			var data: EnemyData = _queue.pop_front()
			_spawn_timer = data.spawn_interval
			var multiplier := hp_multiplier(wave)
			spawn_requested.emit(data, multiplier)
	elif countdown >= 0.0:
		if not Settings.auto_wave:
			return
		countdown -= delta
		if countdown <= 0.0:
			# Vlna začíná sama, nic se nepřeskočilo.
			countdown = 0.0
			start_next_wave()
	elif wave > 0 and Enemy.all.is_empty():
		# Vlna je poražená, začíná pauza.
		countdown = _config.wave_pause


## Kolikrát víc životů mají nepřátelé v dané vlně. Od pozdních vln roste čím dál rychleji.
func hp_multiplier(number: int) -> float:
	var late := maxi(number - _config.late_wave, 0)
	return 1.0 + _config.hp_growth_per_wave * (number - 1) + _config.hp_late_growth * late * late


func to_save() -> Dictionary:
	return {"wave": wave, "countdown": countdown, "timer": _spawn_timer,
		"queue": _queue.map(func(data: EnemyData) -> String: return data.resource_path)}


func from_save(state: Dictionary) -> void:
	wave = maxi(int(_number(state, "wave", wave)), 0)
	countdown = _number(state, "countdown", countdown)
	_spawn_timer = _number(state, "timer", 0.0)
	if wave == 0:
		countdown = -1.0
	_queue.clear()
	var queue: Variant = state.get("queue")
	for path in queue if queue is Array else []:
		if path is String and ResourceLoader.exists(path):
			_queue.append(load(path))


func _number(state: Dictionary, key: String, otherwise: float) -> float:
	return state[key] if state.get(key) is float else otherwise
