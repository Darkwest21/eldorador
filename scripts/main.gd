extends Node2D
## Propojuje mapu, ekonomiku, vlny a rozhraní.

const Hricky := preload("res://scripts/hricky.gd")
const Naraz := preload("res://scripts/naraz.gd")
const Smery := preload("res://scripts/smery.gd")
const MoveEffect := preload("res://scripts/efekt_presun.gd")
## Jak dlouho po nárazu nosorožce jednotky nebojují.
const STUN_TIME := 2.5
const Hlaseni := preload("res://scripts/hlaseni.gd")
const Srdce := preload("res://scripts/srdce.gd")
const Porazka := preload("res://scripts/porazka.gd")
const Zvuk := preload("res://scripts/zvuk.gd")
const Hudba := preload("res://scripts/hudba.gd")
const MenuZvuk := preload("res://scripts/menu_zvuk.gd")
const Priblizeni := preload("res://scripts/priblizeni.gd")
## Bojiště se vejde celé; přiblížit se dá až na dvojnásobek.
const BATTLE_ZOOM := 2.0
## Kde na obrazovce leží bojiště (mezi horní a dolní lištou).
const BATTLE_TOP := Vector2(0, 72)
const BATTLE_SIZE := Vector2(1280, 576)
const CONFIG := preload("res://data/game.tres")
const ENEMY := preload("res://scenes/enemy.tscn")
const UNIT := preload("res://scenes/unit.tscn")
const TRAP := preload("res://scenes/trap.tscn")
const EKO := preload("res://scripts/eko.gd")
const FALLEN := preload("res://scripts/fallen.gd")
const POPUP := preload("res://scripts/popup.gd")
const Castice := preload("res://scripts/castice.gd")
const Save := preload("res://scripts/save.gd")
const Zaznam := preload("res://scripts/zaznam.gd")
const VERSION := preload("res://scripts/version.gd")
const Zvirata := preload("res://scripts/zvirata.gd")
const Mapy := preload("res://scripts/mapy.gd")
## Jak často se hra sama ukládá, v sekundách.
const AUTOSAVE := 5.0

var _learn_in: float = 1.0
## Vteřiny od začátku vlny, do záznamu hry.
var _wave_time: float = 0.0
## Kdy se příště podívat, jak daleko zvířata jsou.
var _far_in: float = 0.0

var lives: int
var _heart: Node2D
var selected: Resource = null
var traps: Dictionary = {}
var units: Dictionary = {}
## Vybraná jednotka čeká na nové místo.
var moving := false
var _spots_key: Array = []
## Rozdělení zvířat do dvou řad: pro každou vlnu jiný poměr (30 až 70 %).
var _lanes: Array[int] = []
var _lane_wave := -1
var _lane_share := 5
var picked: Node2D = null
var game_over: bool = false
## Hráč je v osadě (jinak v obraně).
var village: bool = false
## V téhle obraně už se výhra ukázala.
var _won := false
## Boss poslední vlny padl: vlny jdou posílat bez omezení, i když na poli ještě někdo je.
var _beaten := false
## Hříčky na ťukání do mapy, na hru vliv nemají.
var _hricky: Hricky
var _quaking: Tween
## Šipky směru na začátku mapy a mapa, pro kterou už běžely.
var _smery: Smery
var _shown_way := ""
var _quake_home := Vector2.ZERO
## Nedávno poražení (pro smrťáka).
var _fallen: Array = []
const Noc := preload("res://scripts/noc.gd")
const Nacitam := preload("res://scripts/nacitam.gd")
const ZOMBIE := preload("res://data/enemies/zombie.tres")
const PRICHOD := preload("res://scripts/prichod.gd")
var _remains: Node2D = null
var _night: Noc
## Testovací hra: drží se od startu scény, aby nikdy nepřepsala opravdové uložení.
var _testing: bool = false
var eko: EKO
## Hraje se (nová i načtená hra) — jen tehdy se ukládá.
var _started: bool = false
var _unsaved: float = 0.0

@onready var map: GameMap = $Map
@onready var entities: Node2D = $Map/Entities
@onready var preview: BuildPreview = $Map/Preview
@onready var economy: Economy = $Economy

## Prst na bojišti: kde začal a jestli už posouvá mapu.
var _down: bool = false
var _panned: bool = false
var _press := Vector2.ZERO
const HudBubble := preload("res://scripts/bublina.gd")
@onready var waves: WaveManager = $Waves
@onready var updater: Updater = $Updater
@onready var hud: Hud = $Hud


func _enter_tree() -> void:
	Settings.load_all()


func _ready() -> void:
	var veil := get_tree().root.get_node_or_null(Nacitam.NAME)
	if veil != null:
		veil.leave.call_deferred()
	var config: GameConfig = CONFIG
	Hlaseni.listen()
	Engine.time_scale = Settings.speed
	# Fyziku hra nepoužívá, ať zbytečně neběží šedesátkrát za sekundu.
	Engine.physics_ticks_per_second = 5
	Settings.apply_graphics(get_window())
	RenderingServer.set_default_clear_color(Color(0.11, 0.129, 0.118))
	Castice.battle = Castice.new()
	map.add_child(Castice.battle)
	_hricky = Hricky.new()
	_hricky.map = map
	map.add_child(_hricky)
	_smery = Smery.new()
	_smery.map = map
	map.add_child(_smery)
	_recover_progress()
	map.load_map(Settings.battle_map if Mapy.unlocked(Settings.battle_map) else "udoli", _new_variant())
	map.cleared_obstacle.connect(_on_cleared)
	map.broke.connect(func(kind: String, picture: Texture2D, box: Rect2) -> void: _hricky.crumble(kind, picture, box))
	map.erupted.connect(_on_erupted)
	_testing = Settings.test_mode
	lives = config.base_lives
	add_child(Zvuk.new())
	var music := Hudba.new()
	music.map = map
	add_child(music)
	var menu_sound := MenuZvuk.new()
	menu_sound.hud = hud
	add_child(menu_sound)
	var pinch := Priblizeni.new()
	pinch.zoomed.connect(_on_zoom)
	add_child(pinch)
	hud.setup(config, updater)
	hud.report.state = _report_state
	_heart = Srdce.new()
	_heart.setup(map)
	_show_lives()
	economy.food_changed.connect(hud.set_food)
	economy.setup(config.start_food, config.food_per_second)
	waves.setup(config)
	waves.spawn_requested.connect(_spawn_enemy)
	waves.skipped.connect(_on_wait_skipped)
	Enemy.moon = 1.0
	Unit.dark = false
	_night = Noc.new()
	_night.map = map
	_night.waves = waves
	_night.entities = entities
	_night.rise.connect(_on_grave)
	map.add_child(_night)
	waves.wave_started.connect(_night.on_wave)
	waves.wave_started.connect(func(number: int) -> void:
		_wave_time = 0.0
		if not _testing:
			Zaznam.wave_started(map.id, map.variant, number, VERSION.BUILD, Unit.boosts.keys(), economy.food, lives))
	waves.wave_started.connect(func(number: int) -> void:
		Zvuk.play("horn")
		map.flood(number)
		if map.flooded:
			hud.set_hint("Povodeň! Brod je zavřený, všichni jdou přes most")
		elif number == 4:
			hud.set_hint("Letí ptáci! Zasáhnou je jen ti, kdo střílejí nebo házejí"))
	hud.build_selected.connect(_on_build_selected)
	hud.next_wave_pressed.connect(waves.start_next_wave)
	hud.boss_test_pressed.connect(_boss_test)
	waves.wave_started.connect(func(_number: int) -> void: economy.running = true)
	hud.pick_toggled.connect(_set_marking)
	hud.map_chosen.connect(_change_map)
	hud.maps_opened.connect(func() -> void: get_tree().paused = true)
	hud.maps_closed.connect(func() -> void: get_tree().paused = game_over)
	hud.restart_pressed.connect(_again)
	hud.new_defence_chosen.connect(func() -> void:
		Settings.seen_star = false
		_new_defence())
	hud.defence_restart_chosen.connect(_new_defence.bind(false))
	hud.new_game_chosen.connect(func(biome: String, seed_: int, difficulty: String, to_village: bool) -> void:
		Settings.new_biome = biome
		Settings.new_seed = seed_
		Settings.new_difficulty = difficulty
		Settings.village = to_village
		Settings.seen_star = false
		_restart())
	hud.upgrade_pressed.connect(_upgrade_picked)
	hud.upgrade_all_pressed.connect(_upgrade_all_picked)
	hud.sell_toggled.connect(func() -> void: _set_selling(not selling))
	hud.sell_confirmed.connect(_sell_armed_unit)
	hud.lines_toggled.connect(func() -> void:
		if hud.lines_open():
			hud.close_lines()
		else:
			_open_lines())
	hud.line_chosen.connect(_evolve_line)
	waves.wave_started.connect(func(_number: int) -> void:
		if hud.lines_open():
			_open_lines())
	hud.move_pressed.connect(_move_picked)
	hud.demolish_pressed.connect(func() -> void: eko.toggle_demolish())
	hud.evolve_pressed.connect(_evolve_picked)
	hud.settings_opened.connect(func() -> void:
		# Ukládá se i před aktualizací, ta se spouští z nastavení.
		_save()
		get_tree().paused = true)
	hud.settings_closed.connect(_on_settings_closed)
	hud.menu_pressed.connect(_show_menu)
	hud.resume_pressed.connect(func() -> void: get_tree().paused = game_over)
	hud.game_requested.connect(func(to_village: bool) -> void:
		_started = true
		_show_side(to_village)
		get_tree().paused = game_over
		if not to_village:
			_offer_maps())
	eko = EKO.new()
	eko.visible = false
	add_child(eko)
	# Kreslí se pod rozhraním, na stejné místě jako bojiště.
	eko.changed.connect(hud.set_eko)
	eko.branches_changed.connect(hud.set_branches)
	eko.stone_changed.connect(hud.set_stone)
	eko.hides_changed.connect(hud.set_hides)
	eko.unlocked_changed.connect(hud.set_unlocked)
	hud.set_unlocked(eko.unlocked(), [])
	eko.carver_changed.connect(_on_gear)
	Unit.boosts.clear()
	hud.mine_pressed.connect(eko.upgrade_mine)
	hud.new_village_chosen.connect(_new_village)
	eko.carver_changed.connect(hud.set_carver)
	eko.carving_progress.connect(hud.set_carving)
	hud.tool_cancelled.connect(eko.unorder)
	hud.map_pressed.connect(func() -> void: hud.open_map(eko))
	hud.tool_pressed.connect(eko.order)
	eko.party_asked.connect(hud.ask_party)
	hud.party_chosen.connect(eko.set_party)
	eko.larder_changed.connect(hud.set_larder)
	eko.gained.connect(hud.gain)
	eko.placing_changed.connect(hud.show_placing)
	eko.person_changed.connect(hud.show_person)
	eko.hint.connect(Hlaseni.note)
	hud.build_confirmed.connect(eko.confirm_build)
	hud.build_cancelled.connect(eko.cancel_build)
	hud.person_command.connect(eko.command)
	hud.lasso_pressed.connect(eko.toggle_lasso)
	hud.research_pressed.connect(eko.start_research)
	eko.library_changed.connect(hud.set_library)
	eko.lasso_mode_changed.connect(hud.set_lasso)
	eko.hint.connect(hud.set_eko_hint)
	hud.set_eko(eko.wood)
	hud.set_eko_hint("Ťukni na muže a na kámen, pak na větev. Vyrobí si kladivo")
	hud.eko_build.connect(eko.choose)
	eko.building_picked.connect(hud.set_recruit)
	eko.held.connect(func(what: Array, at: Vector2, tall: float) -> void:
		var place := eko.get_global_transform_with_canvas()
		var zoom := place.get_scale().x
		hud.tip_at(what, Rect2(place * (at - Vector2(0, tall)), Vector2(0, (tall + 30.0)) * zoom)))
	hud.recruit_pressed.connect(eko.recruit)
	hud.recruit_cancelled.connect(eko.cancel_recruit)
	hud.building_closed.connect(func() -> void: eko.picked = EKO.NONE)
	hud.out_pressed.connect(eko.let_out)
	eko.inside_changed.connect(hud.set_inside)
	hud.idle_pressed.connect(eko.pick_idle)
	eko.queue_changed.connect(hud.set_queue)
	eko.people_changed.connect(hud.set_people)
	eko.recruiting.connect(hud.set_recruiting)
	eko.region_found.connect(hud.announce.bind("Objevil jsi nový kraj"))
	eko.died_at.connect(func(at: Vector2) -> void:
		if village:
			hud.loss_mark(at, eko))
	if Settings.skip_menu:
		Settings.skip_menu = false
		_started = true
		_apply_difficulty()
		get_tree().paused = false
		_show_side(Settings.village)
		if not Settings.village:
			_offer_maps.call_deferred()
	else:
		var state := Save.read()
		if not state.is_empty():
			_load(state)
			_started = true
		else:
			_apply_difficulty()
		if Settings.switch_map != "":
			Settings.switch_map = ""
			_save()
		if Settings.resume:
			_started = true
			get_tree().paused = false
			_show_side(Settings.village)
		else:
			_show_menu()
	Settings.resume = false
	if Settings.offer_maps:
		Settings.offer_maps = false
		_offer_maps.call_deferred()
	_use_map()
	_note_wave()
	Settings.battle_map = map.id
	if _testing:
		_boost()


## Mapa se vybírá jen u nového boje; rozehraný se rovnou otevře.
func _offer_maps() -> void:
	if not game_over and waves.wave == 0 and units.is_empty() and traps.is_empty():
		Hlaseni.note("Výběr mapy obrany")
		hud.open_maps()


func _new_variant() -> int:
	return randi_range(1, 1000000000)


## Poslední vlna mapy je pryč: dohráno. Potom jde bránit dál donekonečna.
func _check_victory() -> void:
	if _won or game_over or lives <= 0 or village or not _started or hud.menu_open() or get_tree().paused:
		return
	if waves.wave < int(map.info["goal"]) or waves.is_spawning() or not Enemy.all.is_empty():
		return
	_won = true
	waves.last = 0
	if not _testing:
		Zaznam.won(waves.wave)
	var fresh := ""
	if not _testing and not map.id in Settings.won:
		Settings.won.append(map.id)
		Settings.save_all()
		fresh = Mapy.after(map.id)
	Hlaseni.note("Mapa dohraná: " + map.id)
	_save()
	get_tree().paused = true
	Zvuk.play("horn")
	hud.show_victory(map.info["name"], Mapy.MAPS[fresh]["name"] if fresh != "" else "")


## Rekord je poslední vlna, ze které už nikdo nezbyl (ani z žádné před ní).
func _cleared_wave() -> int:
	var low := waves.wave + 1
	var waiting: int = waves.oldest_waiting()
	if waiting > 0:
		low = mini(low, waiting)
	for enemy: Enemy in Enemy.all:
		if enemy.from_wave > 0:
			low = mini(low, enemy.from_wave)
	return low - 1


func _note_wave() -> void:
	if _testing or game_over:
		return
	var number := _cleared_wave()
	var better := number > Settings.best_wave
	Settings.best_wave = maxi(number, Settings.best_wave)
	# Rekord mapy se v testovacím režimu nepočítá.
	if not Settings.test_mode and number > int(Settings.records.get(map.id, 0)):
		Settings.records[map.id] = number
		better = true
	if better:
		Settings.save_all()


## Podle mapy chodí zvířata v jiných vlnách a mění se volná místa.
## Dohrané mapy a rekordy z historie her. Stará verze (po neúspěšné aktualizaci) je z nastavení umazala.
func _recover_progress() -> void:
	if Settings.test_mode:
		return
	var changed := false
	var found: Dictionary = Zaznam.results()
	for id: String in found:
		if bool(found[id][0]) and not id in Settings.won:
			Settings.won.append(id)
			changed = true
		if int(found[id][1]) > int(Settings.records.get(id, 0)):
			Settings.records[id] = int(found[id][1])
			Settings.best_wave = maxi(Settings.best_wave, int(found[id][1]))
			changed = true
	if changed:
		Settings.save_all()


func _use_map() -> void:
	waves.shift = map.info.get("waves", {})
	waves.only = map.info.get("only", false)
	waves.rare = map.info.get("rare", {})
	var boss: String = map.info.get("boss", "")
	waves.goal = int(map.info["goal"])
	waves.boss = load("res://data/enemies/%s.tres" % boss) if boss != "" else null
	waves.plan_visits(map.info.get("seldom", {}))
	waves.plan = map.info
	map.flood(waves.wave)


func _set_marking(on: bool) -> void:
	if on:
		_set_selling(false)
		hud.close_lines()
	map.marking = on
	hud.set_marking(on)
	if on:
		_pick(null)
		selected = null
		hud.clear_build()
		preview.clear()
		hud.set_hint("Ťukni na překážku, kterou chceš odstranit" if not map.obstacles.is_empty() else "Na téhle mapě není co odstranit")
	else:
		hud.set_hint("")


func _tap_obstacle(cell: Vector2i) -> void:
	if not map.obstacles.has(cell):
		_set_marking(false)
		return
	if map.digging.has(cell):
		hud.set_hint("Na tom už se pracuje")
		return
	var work := map.clearing_of(cell)
	if not economy.spend(work["cost"]):
		hud.no_food()
		hud.set_hint("Málo masa")
		return
	map.start_clearing(cell)
	_log("x" + _spot(cell))
	Zvuk.play("tap")
	hud.set_hint("%s zmizí za %d s" % [work["name"], int(work["time"])])


func _on_cleared(_kind: String, _at: Vector2) -> void:
	hud.set_hint("Místo je volné")


## Gejzír popálí zvířata, která jsou u něj.
func _on_erupted(at: Vector2, reach: float) -> void:
	Zvuk.play("boom", -8.0)
	for enemy in Enemy.all.duplicate():
		if enemy.alive and not enemy.data.flying and not enemy.airborne and enemy.position.distance_to(at) <= reach:
			enemy.take_damage(30.0 + waves.wave * 6.0)


## Jiná mapa znamená nový boj; osada se nemění.
func _change_map(id: String) -> void:
	Hlaseni.note("Mapa obrany: " + id)
	Settings.battle_map = id
	Settings.save_all()
	if _testing:
		# Zkušební hra se neukládá, stačí začít znovu.
		Settings.switch_map = id
	else:
		_save()
		Settings.switch_map = id
	Settings.resume = true
	Settings.village = false
	_started = false
	get_tree().paused = false
	_reload()


## Obrana má jednu obtížnost pro všechny (mění ji jen mapa). Výběr obtížnosti platí pro osadu.


## Životy základny a jídlo na začátku podle obtížnosti (jen u nové hry).
func _apply_difficulty() -> void:
	lives = _max_lives()
	_show_lives()
	economy.food = CONFIG.start_food
	economy.food_changed.emit(economy.food)


func _show_lives() -> void:
	_heart.set_lives(lives, _max_lives())


## Životy stanu jsou v obraně vždycky stejné.
func _max_lives() -> int:
	return CONFIG.base_lives


## Osada zanikla a hráč chce novou: boj zůstane, jak je.
func _new_village(biome: String, seed_: int) -> void:
	Settings.new_biome = biome
	Settings.new_seed = seed_
	Settings.new_difficulty = eko.difficulty
	Settings.village = true
	Settings.save_all()
	if _testing or not _started:
		_restart()
		return
	_save()
	var state := Save.read()
	state["eko"] = {}
	Save.write(state)
	# Ať ji při odchodu nepřepíše stará, prázdná osada.
	_started = false
	Settings.resume = true
	get_tree().paused = false
	_reload()


## Uložená hra s nedotčenou obranou a danou osadou.
func _fresh_battle(village_state: Dictionary) -> Dictionary:
	return {"eko": village_state, "placed": [], "enemies": [], "waves": {}, "battle": {"map": map.id}}


## Obrana od začátku, osada zůstane, jak je. choose = nabídnout výběr mapy.
func _new_defence(choose: bool = true) -> void:
	Settings.village = false
	Settings.save_all()
	if _testing or not _started:
		_restart()
		return
	_save()
	var state := Save.read()
	Save.write(_fresh_battle(state["eko"]))
	_started = false
	Settings.resume = true
	Settings.offer_maps = choose
	get_tree().paused = false
	_reload()


## Stav hry do hlášení chyby.
func _report_state() -> String:
	var counts := {}
	for cell in units:
		var label := "%s %d" % [units[cell].data.display_name, units[cell].level]
		counts[label] = counts.get(label, 0) + 1
	var lines: PackedStringArray = [
		"Obrana: vlna %d, životy %d, jídlo %d, pastí %d, nepřátel %d, obtížnost osady %s%s" % [waves.wave, lives, economy.food, traps.size(), Enemy.all.size(), eko.difficulty, ", TEST" if _testing else ""],
		"Jednotky: " + str(counts),
	]
	var doing := {}
	for person in eko.people:
		var key := "%s/%s%s" % [person.art, person.state, "" if person.mode == "" else "/" + person.mode]
		doing[key] = doing.get(key, 0) + 1
	var houses := {}
	for cell in eko.buildings:
		houses[eko.buildings[cell]] = houses.get(eko.buildings[cell], 0) + 1
	lines.append("Osada: %s, dřevo %d, kámen %d, větve %d, jídlo %d, kůže %d" % [eko.biome, eko.wood, eko.stone, eko.branches, eko.larder, eko.hides])
	lines.append("Lidé: " + str(doing))
	lines.append("Budovy: %s, staví se %d" % [houses, eko.sites.size()])
	return "\n".join(lines)


## Co už hráč potkal, to se objeví v encyklopedii.
func _learn() -> void:
	var seen: Array = []
	for cell in units:
		seen.append("u:" + units[cell].data.resource_path.get_file().get_basename())
	for cell in traps:
		seen.append("t:" + traps[cell].data.resource_path.get_file().get_basename())
	for enemy: Enemy in Enemy.all:
		seen.append("e:" + enemy.data.resource_path.get_file().get_basename())
	for cell in eko.buildings:
		seen.append("b:" + eko.buildings[cell])
	for beast in eko.beasts:
		if eko.is_seen(Vector2i((beast.pos / EKO.TILE).floor())):
			seen.append("z:" + beast.kind)
	var new := false
	for key: String in seen:
		if not key in Settings.known:
			Settings.known.append(key)
			new = true
	if new:
		Settings.save_all()


## Hrát znovu: stejná krajina a obtížnost, nová mapa.
func _again() -> void:
	# Po prohrané obraně "Hrát znovu" spustí rovnou stejnou mapu, osada zůstane.
	if game_over and not _testing:
		Settings.village = false
		Settings.resume = true
		get_tree().paused = false
		_reload()
		return
	Settings.new_biome = eko.biome
	Settings.new_difficulty = eko.difficulty
	Settings.new_seed = 0
	Settings.village = village
	_restart()


func _boost() -> void:
	economy.food = 99999
	economy.food_changed.emit(economy.food)
	eko.reveal_all()
	eko.wood = 999
	eko.stone = 999
	eko.stone_changed.emit(eko.stone)
	eko.branches = 999
	eko.branches_changed.emit(eko.branches)
	for tool: String in EKO.CARVE:
		eko.stock[tool] = 9
	eko.larder = 999
	eko.larder_changed.emit(eko.larder)
	eko.changed.emit(eko.wood)
	hud.set_hint("Testovací režim: hra se neukládá")
	eko.hint.emit("Testovací režim: hra se neukládá")


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		Hlaseni.mark(true)
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		Hlaseni.mark(false)
	# Android ukládá při odchodu z aplikace, počítač při zavření okna.
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		_save()
	# Po shození se hra zastaví a po návratu čeká na Pokračovat.
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if is_node_ready() and _started and not game_over and not hud.menu_open():
			hud.show_pause()
			get_tree().paused = true


## V osadě bojiště stojí, osada běží i během boje a posílá do něj jídlo.
func _show_side(to_village: bool) -> void:
	Hlaseni.note("Otevřena osada" if to_village else "Otevřena obrana")
	_set_selling(false)
	if to_village:
		_pick(null)
		preview.clear()
	# Rozdělaný náhled stavby se při odchodu zahodí.
	if to_village != village:
		eko.placing = ""
	village = to_village
	if not village:
		eko.drop_loads()
	if village and map.marking:
		_set_marking(false)
	eko.visible = village
	map.visible = not village
	for node in [map, waves, economy]:
		node.process_mode = Node.PROCESS_MODE_DISABLED if village else Node.PROCESS_MODE_INHERIT
	hud.show_eko(village)


func _show_menu() -> void:
	Hlaseni.note("Menu")
	# Po prohře se obrana načte čistá, v menu tak zůstane Obrana i Osada.
	if game_over and not _testing:
		get_tree().paused = false
		_reload()
		return
	Settings.resume = false
	_save()
	# Menu je přes celou obrazovku, hra se pod ním nekreslí.
	map.visible = false
	eko.visible = false
	# Po konci hry není k čemu se vracet.
	hud.show_menu(_started and not game_over, game_over)
	get_tree().paused = true


## Zapíše, co hráč udělal (testovací hry se nepočítají).
func _log(text: String) -> void:
	if not _testing:
		Zaznam.action(map.id, map.variant, waves.wave, VERSION.BUILD, Unit.boosts.keys(), "%d%s" % [int(_wave_time), text])


static func _spot(cell: Vector2i) -> String:
	return "%d.%d" % [cell.x, cell.y]


func _cell_of(node: Node2D) -> String:
	var holder: Dictionary = traps if node is Trap else units
	var cell: Variant = holder.find_key(node)
	return "?" if cell == null else _spot(cell)


static func _short(data: Resource) -> String:
	return data.resource_path.get_file().get_basename()


func _process(delta: float) -> void:
	if not village:
		_wave_time += delta
		_far_in -= delta
		if _far_in <= 0.0 and not _testing and not Enemy.all.is_empty():
			_far_in = 0.3
			var share := 0
			for enemy in Enemy.all:
				share = maxi(share, enemy.done_share())
			Zaznam.far(share)
	_watch_unit_hold()
	if _started:
		_note_wave()
	_offer_tips()
	Hlaseni.flush()
	_unsaved += delta / Engine.time_scale
	_learn_in -= delta / Engine.time_scale
	if _learn_in <= 0.0 and _started and not _testing:
		_learn_in = 1.5
		_learn()
	if village and not hud.menu_open() and not hud.lost_shown() and not game_over and eko.lost():
		hud.show_lost()
	if _unsaved >= AUTOSAVE:
		_save(true)
	waves.last = 0 if _won or _beaten else int(map.info["goal"])
	Enemy.endless = waves.wave > waves.goal
	_show_ways()
	hud.set_wave(waves.wave, waves.countdown, not waves.can_send())
	var chief: Enemy = null
	for enemy in Enemy.all:
		if enemy.data.boss and not Enemy.endless:
			chief = enemy
	hud.show_boss_test(Settings.test_mode and waves.boss != null and not village and not game_over)
	if chief != null and chief.intro >= 0.0:
		# Příchod: za bosse se vydává starý hroch.
		hud.set_boss(PRICHOD.TITLE, PRICHOD.life(chief.intro, chief.intro_hit) if chief.intro < PRICHOD.ROAR else -1.0)
	else:
		hud.set_boss(chief.data.display_name if chief != null else "", chief.hp / chief.max_hp if chief != null else -1.0)
	hud.set_night("moon" if _night.full else "dark" if _night.dark_left > 0.0 else "", _night.dark_left)
	# Po konci vlny zbytky po hrochovi zmizí.
	if is_instance_valid(_remains) and not waves.is_spawning() and Enemy.all.is_empty():
		_remains.over = true
	_check_victory()
	_show_spots()


# Na Androidu se ťuknutí převádí na kliknutí myší, stačí tedy jedna obsluha.
func _on_zoom(factor: float, at: Vector2) -> void:
	if hud.zoom_map(factor, at):
		return
	if eko.visible:
		eko.zoom_by(factor, at)
		return
	var before := map.scale.x
	var now := clampf(before * factor, 1.0, BATTLE_ZOOM)
	var local := (at - map.position) / before
	map.scale = Vector2(now, now)
	_scroll_battle(at - local * now)


## Přiblížené bojiště se posouvá jen tak, aby nebylo vidět za okraj.
func _scroll_battle(target: Vector2) -> void:
	var room := BATTLE_SIZE * (1.0 - map.scale.x)
	map.position = Vector2(clampf(target.x, room.x, 0.0), clampf(target.y, BATTLE_TOP.y + room.y, BATTLE_TOP.y))


## Jednotka pod podrženým prstem.
var _unit_held: Node2D
var _unit_since := 0
var _unit_told := false


func _watch_unit_hold() -> void:
	if _unit_held == null or Time.get_ticks_msec() - _unit_since < HudBubble.HOLD_MS:
		return
	if _down and not _panned and not Priblizeni.held and is_instance_valid(_unit_held):
		var half := Vector2.ONE * GameMap.TILE / 2.0
		var from: Vector2 = map.get_global_transform() * (_unit_held.position - half)
		var to: Vector2 = map.get_global_transform() * (_unit_held.position + half)
		if _unit_held is Unit:
			hud.unit_tip(_unit_held as Unit, Rect2(from, to - from))
		else:
			hud.trap_tip(_unit_held as Trap, Rect2(from, to - from))
		_unit_told = true
	_unit_held = null


func _unhandled_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null or eko.visible:
		return
	if Priblizeni.held:
		_down = false
		return
	var touch := event.device == InputEvent.DEVICE_ID_EMULATION
	var cell := map.cell_at((map.make_input_local(mouse) as InputEventMouse).position)
	var click := event as InputEventMouseButton
	if click == null:
		var motion := event as InputEventMouseMotion
		# Přiblížené bojiště se tažením posouvá.
		if _down and map.scale.x > 1.0 and motion != null and (_panned or motion.position.distance_to(_press) > 24.0):
			_panned = true
			_scroll_battle(map.position + motion.relative)
			return
		# Myš ukazuje náhled už při najetí, prst při posouvání.
		if selected != null and motion != null:
			_show_preview(cell)
		return
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	# Staví a vybírá se až po puštění: prst mezitím mohl mapou táhnout nebo přibližovat.
	if click.pressed:
		_unit_held = units.get(cell, traps.get(cell)) if not map.marking and not moving else null
		_unit_since = Time.get_ticks_msec()
		_down = true
		_panned = false
		_press = click.position
		return
	var tapped := _down and not _panned
	_down = false
	_unit_held = null
	# Po podržení (čtení čísel) puštění nic nevybírá ani nezruší.
	if _unit_told:
		_unit_told = false
		return
	if not tapped:
		return
	if map.camp.grow(12.0).has_point((map.make_input_local(mouse) as InputEventMouse).position):
		_heart.peek()
	if map.marking:
		_tap_obstacle(cell)
		return
	if selling:
		if units.has(cell) or traps.has(cell):
			_arm_sale(units[cell] if units.has(cell) else traps[cell])
		else:
			_sell_armed = null
			hud.hide_confirm()
			preview.clear()
			hud.set_hint("Ťukni na jednotku nebo past, kterou chceš prodat")
		return
	hud.close_lines()
	if moving and picked != null:
		# Na dotyku první ťuknutí ukáže ducha s dosahem, druhé na stejné místo přesune.
		if touch and preview.cell != cell:
			_show_move(cell)
		else:
			_move_to(cell)
		return
	if units.has(cell) or traps.has(cell):
		_pick(units[cell] if units.has(cell) else traps[cell])
		return
	if picked != null:
		# Ťuknutí vedle jen zruší výběr jednotky a vrátí stavění.
		_pick(null)
		preview.clear()
		hud.set_hint("")
		return
	# Se zvolenou stavbou se s krajinou nehraje, ťuknutí patří stavění.
	if selected == null:
		_hricky.tap(cell, (map.make_input_local(mouse) as InputEventMouse).position)
	if map.obstacles.has(cell):
		var work := map.clearing_of(cell)
		preview.clear()
		hud.set_hint("%s: odstraníš krumpáčem nahoře (%d jídla, %d s)" % [work["name"], work["cost"], int(work["time"])])
		return
	if selected == null:
		preview.clear()
		hud.set_hint("")
	elif touch and selected is UnitData and preview.cell != cell:
		# První ťuknutí ukáže dosah, druhé na stejné místo staví.
		_show_preview(cell)
		if preview.valid:
			hud.set_hint("Ťukni znovu a postavíš")
	else:
		_try_build(cell)


func _pick(unit: Node2D) -> void:
	picked = unit
	moving = false
	if unit != null:
		selected = null
		hud.clear_build()
	hud.show_upgrade(unit)
	if unit != null:
		preview.inspect(unit)


func _upgrade_picked() -> void:
	if picked == null or not picked.can_upgrade():
		return
	# Před první hvězdou se jednou vysvětlí, co dělá. Koupí se až dalším ťuknutím.
	if picked is Unit and picked.star_next() and not Settings.seen_star:
		hud.explain_star(picked)
		return
	if not economy.spend(picked.upgrade_price()):
		hud.no_food()
		hud.set_hint("Málo masa")
		return
	picked.upgrade()
	_log("^" + _cell_of(picked))
	Zvuk.play("upgrade")
	_pick(picked)


func _upgrade_all_picked() -> void:
	if picked == null:
		return
	var plan: Dictionary = picked.plan(economy.food, waves.wave)
	# Před první hvězdou se jednou vysvětlí, co dělá, stejně jako u obyčejné šipky.
	if picked is Unit and plan["stars"] > 0 and not Settings.seen_star:
		hud.explain_star(picked)
		return
	if plan["moves"].is_empty() or not economy.spend(plan["price"]):
		hud.no_food()
		hud.set_hint("Málo masa")
		return
	for evolving: bool in plan["moves"]:
		if evolving:
			picked.evolve()
			_log("e%s>%s" % [_cell_of(picked), _short(picked.data)])
		else:
			picked.upgrade()
			_log("^" + _cell_of(picked))
	Zvuk.play("upgrade")
	_pick(picked)


## Na začátku mapy ukáže šipkami, kudy zvířata poběží.
func _show_ways() -> void:
	if not _started or village or waves.wave > 0 or not map.visible or hud.lost_shown():
		return
	# Za menu, výběrem mapy a načítáním stopy neběží, po odkrytí začnou od vstupu.
	if hud.menu_open() or hud.chooser_open() or get_tree().root.has_node(Nacitam.NAME):
		_smery.stop()
		_shown_way = ""
		return
	var now := "%s:%d" % [map.id, map.variant]
	if now != _shown_way:
		_shown_way = now
		_smery.start()


func _move_picked() -> void:
	# Pasti se nepřesouvají.
	if picked != null and not picked is Trap:
		moving = not moving
		preview.inspect(picked)
		hud.set_hint("Ťukni na nové místo" if moving else "")


# --- Prodej: měšec zapne režim, ťuknutí na jednotku a potvrzení ---

var selling := false
## Jednotka, která čeká na potvrzení prodeje.
var _sell_armed: Node2D


func _set_selling(on: bool) -> void:
	if on == selling:
		return
	selling = on
	_sell_armed = null
	hud.hide_confirm()
	hud.set_selling(on)
	preview.clear()
	if on:
		if map.marking:
			_set_marking(false)
		hud.close_lines()
		selected = null
		hud.clear_build()
		_pick(null)
	hud.set_hint("Ťukni na jednotku nebo past, kterou chceš prodat" if on else "")


func _arm_sale(unit: Node2D) -> void:
	_sell_armed = unit
	preview.inspect(unit)
	hud.show_confirm(unit.sell_price(), unit.get_global_transform_with_canvas().origin)
	hud.set_hint("Potvrď prodej fajfkou")


func _sell_armed_unit() -> void:
	if not selling or not is_instance_valid(_sell_armed):
		return
	var unit: Node2D = _sell_armed
	var price: int = unit.sell_price()
	var holder: Dictionary = traps if unit is Trap else units
	var cell: Vector2i = holder.find_key(unit)
	holder.erase(cell)
	map.occupied.erase(cell)
	_log("-" + _spot(cell))
	if unit is Unit:
		unit.remove_from_group("units")
	# Prodaná už nic neudělá (zmizí až na konci snímku).
	unit.process_mode = Node.PROCESS_MODE_DISABLED
	unit.queue_free()
	economy.add(price)
	hud.gain("food", price)
	Zvuk.play("upgrade")
	# Režim prodeje zůstává, dokud ho hráč nezavře křížkem.
	_sell_armed = null
	hud.hide_confirm()
	preview.clear()
	hud.set_hint("Ťukni na další, nebo zavři křížkem")


# --- Vývoj celé řady ---

## Kolikrát se která řada vyvinula (klíč = jméno první jednotky).
var line_steps: Dictionary = {}


func _line_unit(base: Resource) -> Resource:
	var data := base
	for i in int(line_steps.get(base.resource_path.get_file().get_basename(), 0)):
		if data.evolves_to != null:
			data = data.evolves_to
	return data


## Řady, které se dají vyvíjet: jednotky a pasti.
func _bases() -> Array:
	return CONFIG.units + CONFIG.traps.filter(func(trap: TrapData) -> bool: return trap.evolves_to != null)


func _build_price(data: Resource) -> int:
	return Unit.build_price(data) if data is UnitData else data.cost


## Cena vývoje: jako tři plně vylepšené jednotky.
func _line_price(now: Resource) -> int:
	var upgrades := 0
	if now is UnitData:
		upgrades = now.upgrade_cost * (now.max_level * (now.max_level - 1) / 2)
	else:
		for price: int in now.upgrade_costs:
			upgrades += price
	return 3 * (_build_price(now) + upgrades + now.evolve_cost)


func _lines() -> Array:
	var lines: Array = []
	for base: Resource in _bases():
		var now := _line_unit(base)
		# Řada, která ještě není odemčená nebo už nemá kam, se neukazuje.
		var unlock: int = base.unlock_wave if base is UnitData else 0
		if now.evolves_to == null or (waves.wave < unlock and not Settings.test_mode):
			continue
		lines.append({"base": base, "now": now, "next": now.evolves_to, "price": _line_price(now),
			"wave": now.evolve_wave, "open": waves.wave >= now.evolve_wave or Settings.test_mode})
	return lines


func _open_lines() -> void:
	_set_selling(false)
	if map.marking:
		_set_marking(false)
	selected = null
	moving = false
	hud.clear_build()
	_pick(null)
	preview.clear()
	hud.set_hint("")
	hud.show_lines(_lines())


func _evolve_line(base: Resource) -> void:
	for line: Dictionary in _lines():
		if line["base"] != base or not line["open"]:
			continue
		if not economy.spend(line["price"]):
			hud.no_food()
			hud.set_hint("Málo masa")
			return
		var key := base.resource_path.get_file().get_basename()
		line_steps[key] = int(line_steps.get(key, 0)) + 1
		_apply_line(base)
		# Vyvinou se i ti, kdo už stojí na bojišti.
		var target: Resource = line["next"]
		_log("E%s>%s" % [key, _short(target)])
		for node: Node2D in units.values() + traps.values():
			var step := base
			while step != null and step != target:
				if node.data == step:
					if node is Unit:
						node.join_line(target)
					else:
						node.evolve(true)
					break
				step = step.evolves_to
		Zvuk.play("upgrade")
		hud.show_lines(_lines())
		hud.set_hint("Celá řada se vyvinula: %s" % target.display_name)
		return


## Stavební tlačítko řady ukazuje a staví to, na co se řada vyvinula.
func _apply_line(base: Resource) -> void:
	var now := _line_unit(base)
	hud.set_build(base, now, _build_price(now))


func _can_move(cell: Vector2i) -> bool:
	return map.can_place_trap(cell) if picked is Trap else map.can_place_unit(cell)


func _show_move(cell: Vector2i) -> void:
	if not map.is_inside(cell):
		preview.inspect(picked)
		return
	var free := _can_move(cell)
	preview.show_move(cell, picked, free)
	hud.set_hint("Ťukni znovu a přesuneš (%d masa)" % picked.move_price() if free else "Sem to přesunout nejde")


func _move_to(cell: Vector2i) -> void:
	moving = false
	var unit: Node2D = picked
	var trap := unit is Trap
	if not (map.can_place_trap(cell) if trap else map.can_place_unit(cell)):
		_pick(unit)
		hud.set_hint("Sem to přesunout nejde")
		return
	if not economy.spend(unit.move_price()):
		hud.no_food()
		hud.set_hint("Málo masa")
		return
	var holder: Dictionary = traps if trap else units
	var old: Vector2i = holder.find_key(unit)
	holder.erase(old)
	map.occupied.erase(old)
	var from: Vector2 = unit.position
	unit.position = map.cell_center(cell)
	holder[cell] = unit
	_log("m%s>%s" % [_spot(old), _spot(cell)])
	map.occupied[cell] = true
	if trap:
		unit.drop_in()
		Zvuk.play(_place_sound(unit.data))
	else:
		var fx := MoveEffect.new()
		fx.from = from
		fx.to = unit.position
		fx.unit = unit
		fx.data = unit.data
		fx.angle = unit._angle
		fx.sound = _place_sound(unit.data)
		map.add_child(fx)
	_pick(null)
	preview.clear()
	hud.set_hint("")


func _evolve_picked() -> void:
	if picked == null or not picked.can_evolve(waves.wave):
		return
	if not economy.spend(picked.data.evolve_cost):
		hud.no_food()
		hud.set_hint("Málo masa")
		return
	picked.evolve()
	_log("e%s>%s" % [_cell_of(picked), _short(picked.data)])
	Zvuk.play("upgrade")
	_pick(picked)


## Když je vybraná stavba nebo se přesouvá, ukážou se volná políčka a tlačítko svítí.
func _show_spots() -> void:
	var what: Resource = selected
	if moving and picked != null:
		what = picked.data
	var key := [what, units.size() + traps.size(), moving, map.obstacles.size()]
	if key == _spots_key:
		return
	_spots_key = key
	hud.set_moving(moving)
	var spots: Array[Vector2i] = []
	if what != null:
		for y in GameMap.ROWS:
			for x in GameMap.COLS:
				var cell := Vector2i(x, y)
				if map.can_place_unit(cell) if what is UnitData else map.can_place_trap(cell):
					spots.append(cell)
	preview.show_spots(spots)


func _can_place(cell: Vector2i) -> bool:
	return map.can_place_unit(cell) if selected is UnitData else map.can_place_trap(cell)


func _show_preview(cell: Vector2i) -> void:
	if not map.is_inside(cell):
		preview.clear()
		return
	if cell == preview.cell:
		return
	var placeable := _can_place(cell)
	preview.show_build(cell, selected, placeable)
	hud.set_hint("" if placeable else "Sem to postavit nejde")


func _try_build(cell: Vector2i) -> void:
	Hlaseni.note("Stavím %s na %s, maso %d, %s" % [selected.display_name, cell, economy.food, "jde to" if _can_place(cell) else "tady to nejde"])
	if not _can_place(cell):
		_show_preview(cell)
		hud.set_hint("Sem to postavit nejde")
		return
	var price: int = Unit.build_price(selected) if selected is UnitData else selected.cost
	if not economy.spend(price):
		hud.no_food()
		hud.set_hint("Málo masa")
		return
	_put(selected, cell).drop_in()
	_log("+%s%s" % [_short(selected), _spot(cell)])
	Zvuk.play(_place_sound(selected))
	# Po postavení se stavění samo zruší.
	selected = null
	hud.clear_build()
	preview.clear()
	hud.set_hint("")


## Kůl zní dřevem, bahno čvachtne, jednotka dojde na místo.
func _place_sound(data: Resource) -> String:
	if data is TrapData:
		return "place_mud" if data.slow > 0.0 else "place_stake"
	return "build"


## Postaví jednotku nebo past (nově i při načítání hry).
func _put(data: Resource, cell: Vector2i) -> Node2D:
	var node: Node2D = UNIT.instantiate() if data is UnitData else TRAP.instantiate()
	node.setup(data)
	node.position = map.cell_center(cell)
	map.occupied[cell] = true
	entities.add_child(node)
	if data is UnitData:
		node.add_to_group("units")
		node.paid = Unit.build_price(data)
		units[cell] = node
	else:
		traps[cell] = node
		# Past leží pod nepřáteli.
		entities.move_child(node, 0)
	return node


## Jídlo, které by za přeskočený čas přibylo samo.
func _on_wait_skipped(seconds: float) -> void:
	var bonus := roundi(seconds * CONFIG.food_per_second)
	_log("s%d" % roundi(seconds))
	if bonus > 0:
		economy.add(bonus)
		hud.gain("food", bonus)
		hud.set_hint("+%d jídla navíc" % bonus)


func _spawn_enemy(data: EnemyData, hp_multiplier: float) -> void:
	Enemy.endless = waves.wave > waves.goal
	var enemy: Enemy = ENEMY.instantiate()
	var route := map.pick_route(waves.wave, data.flying)
	var points := map.lane_points(_next_lane(), route, randf_range(-0.18, 0.18))
	# Finální boss s tůňkou u vstupu jde prostředkem cesty a má vlastní příchod.
	var ambush: bool = data.boss and not Enemy.endless and map.info.has("lair")
	if ambush:
		points = map.lane_points(0, route, 0.5)
	enemy.setup(data, points, hp_multiplier if data.scales else 1.0)
	# Boss má vlastní životy, ať je z něj opravdová výzva.
	if map.info.has("boss_hp") and data.resource_path.get_file().get_basename() == map.info.get("chief", map.info.get("boss", "")) \
			and (data.boss or waves.spawning_wave == waves.goal):
		enemy.toughen(float(map.info["boss_hp"]) * waves.growth_after(waves.spawning_wave))
	enemy.bounty = data.reward if data.fixed_meat else waves.bounty_of(data.reward)
	enemy.from_wave = waves.spawning_wave
	if ambush:
		var lair: Array = map.info["lair"]
		enemy.ambush(Vector2(lair[0], lair[1]) * GameMap.TILE, float(lair[2]) * GameMap.TILE)
	_add_enemy(enemy)
	# Po dohrání přichází boss jako obyčejné zvíře, bez nápisu a otřesu.
	if data.boss and not Enemy.endless and not ambush:
		_announce_boss(data.display_name)
	# Velká zvířata se ohlásí hned, jak vyběhnou.
	var kind := data.resource_path.get_file().get_basename()
	var call: String = {"wolf": "wolf", "bear": "bear", "hippo": "hippo", "mammoth": "mammoth",
		"had": "hiss", "smrtihlav": "roar", "smrtak": "roar",
		"dingo": "wolf", "hyena": "wolf", "zirafa": "bear", "slon": "mammoth", "nosorozec": "roar", "los": "hippo", "lev": "bear", "tygr": "bear", "bizon": "mammoth", "pizmon": "mammoth", "krokodyl": "hippo"}.get(kind, "")
	# Vůdce se ohlásí vždycky.
	if kind in ["sob", "had", "smrtihlav"]:
		Zvuk.play("horn" if kind == "sob" else "roar")
	elif call != "" and randf() < 0.35:
		Zvuk.play(call, -5.0)


## Zkouška bosse: [jednotka, stupeň, hvězdy, kolik kusů].
const BOSS_ARMY := [["knight", 4, 0, 4], ["spear", 4, 0, 4], ["crossbow", 3, 0, 4], ["atlatl", 4, 0, 4], ["balista", 2, 0, 2], ["trebuchet", 1, 0, 2], ["cannon", 1, 0, 1], ["musket", 2, 0, 3]]


## Testovací režim: hned poslední vlna s bossem, a když nic nestojí, i hotová armáda.
func _boss_test() -> void:
	if not Settings.test_mode or waves.boss == null or game_over:
		return
	for enemy in Enemy.all.duplicate():
		enemy.alive = false
		enemy._leave()
		enemy.queue_free()
	if units.is_empty():
		for item: Array in BOSS_ARMY:
			var data: UnitData = load("res://data/units/%s.tres" % item[0])
			for cell: Vector2i in _best_cells(data).slice(0, item[3]):
				var unit: Unit = _put(data, cell)
				unit.level = mini(item[1], data.max_level)
				unit.stars = item[2]
	lives = _max_lives()
	_show_lives()
	_won = false
	_beaten = false
	waves.jump_to(int(map.info["goal"]))


## Volná místa, ze kterých jednotka dosáhne na nejvíc cesty.
func _best_cells(data: UnitData) -> Array:
	var reach := maxf(Unit.reach_of(data, data.max_level, 0), 1.5)
	var scored: Array = []
	for y in GameMap.ROWS:
		for x in GameMap.COLS:
			var cell := Vector2i(x, y)
			if not map.can_place_unit(cell):
				continue
			var score := 0
			for tile: Vector2i in map.path_tiles:
				if Vector2(tile - cell).length() <= reach:
					score += 1
			scored.append([score, x, cell])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	return scored.map(func(item: Array) -> Vector2i: return item[2])


## Finální boss: ztmavení, velký nápis, řev a otřes mapy.
func _announce_boss(title: String) -> void:
	hud.boss_intro(title)
	Zvuk.play("roar")
	Zvuk.play("bird1")
	var home := map.position
	var shake := map.create_tween().set_ignore_time_scale(true)
	for i in 8:
		shake.tween_property(map, "position", home + Vector2(14 if i % 2 == 0 else -14, 8 if i % 4 < 2 else -8) * (1.0 - i / 8.0), 0.07)
	shake.tween_property(map, "position", home, 0.07)


## Aligátor proskočil z tůňky: jednotky, přes které letěl, jsou omráčené.
func _on_leapt(from: Vector2, to: Vector2) -> void:
	var end := to + (from - to).normalized() * 32.0
	for unit: Node2D in get_tree().get_nodes_in_group("units"):
		if unit.position.distance_to(Geometry2D.get_closest_point_to_segment(unit.position, from, end)) <= PRICHOD.STUN_REACH:
			unit.blind(PRICHOD.STUN, true)
			unit.drop_in()


func _on_tore() -> void:
	_quake(16.0, 0.7, 0.0)


## Obě půlky hrocha a krev na cestě, do konce vlny.
func _leave_remains(at: Vector2) -> void:
	_remains = PRICHOD.new()
	_remains.position = at
	entities.add_child(_remains)
	entities.move_child(_remains, traps.size())


## Aligátor dořval: po hrochovi zůstanou obě půlky a ohlásí se finální boss.
func _on_ambushed(enemy: Enemy) -> void:
	_leave_remains(enemy.position + PRICHOD.BITE)
	_announce_boss(enemy.data.display_name)


## Z každých deseti zvířat jde do horní řady tolik, kolik určí vlna, v náhodném pořadí.
func _next_lane() -> int:
	if waves.wave != _lane_wave:
		_lane_wave = waves.wave
		# Jiný poměr než minule.
		var choices := [3, 4, 5, 6, 7]
		choices.erase(_lane_share)
		_lane_share = choices.pick_random()
		_lanes.clear()
	if _lanes.is_empty():
		for i in 10:
			_lanes.append(0 if i < _lane_share else 1)
		_lanes.shuffle()
	return _lanes.pop_back()


func _add_enemy(enemy: Enemy) -> void:
	enemy.died.connect(_on_enemy_died)
	enemy.reached_base.connect(_on_enemy_reached_base)
	enemy.entered_cell.connect(_on_enemy_entered_cell)
	enemy.summoned.connect(_on_summon)
	enemy.ambushed.connect(_on_ambushed)
	enemy.leapt.connect(_on_leapt)
	enemy.tore.connect(_on_tore)
	enemy.raising.connect(_on_raise)
	enemy.enraged.connect(_on_enraged)
	enemy.rammed.connect(_on_rammed)
	enemy.map = map
	entities.add_child(enemy)
	if not enemy.data.flying:
		enemy.material = map.rock_cover


## Nosorožec zuří: rudý okraj obrazovky a chvění země.
func _on_enraged(_enemy: Enemy) -> void:
	hud.rage(Enemy.RAGE_TIME + Enemy.CHARGE_TIME + 0.5)
	_quake(3.0, Enemy.RAGE_TIME, 0.5)


## Vrazil do strany: rána, praskliny, kamení a omráčené jednotky.
func _on_rammed(enemy: Enemy, edge: Vector2, way: Vector2) -> void:
	for unit: Node2D in enemy.units_hit(edge, way):
		unit.blind(STUN_TIME, true)
		unit.drop_in()
	var blast := Naraz.new()
	blast.position = edge
	blast.way = way
	map.add_child(blast)
	Zvuk.play("smash")
	Zvuk.play("boom", -4.0)
	_quake(16.0, 0.6, 0.0)


## Otřes mapy: síla v bodech, jak dlouho a jak silný zůstane na konci.
func _quake(power: float, time: float, stays: float) -> void:
	# Dva otřesy po sobě nesmí mapu posunout.
	if _quaking != null and _quaking.is_running():
		_quaking.kill()
		map.position = _quake_home
	_quake_home = map.position
	var home := _quake_home
	var shake := map.create_tween()
	_quaking = shake
	var steps := int(time / 0.05)
	for i in steps:
		var left := lerpf(1.0, stays, float(i) / steps)
		shake.tween_property(map, "position", home + Vector2(1 if i % 2 == 0 else -1, 0.6 if i % 4 < 2 else -0.6) * power * left, 0.05)
	shake.tween_property(map, "position", home, 0.05)


## Co řezbář vyrobil pro obranu, hned platí.
func _on_gear(stock: Dictionary, _queue: Array) -> void:
	Unit.boosts.clear()
	for tool: String in EKO.CARVE:
		if EKO.CARVE[tool].has("once") and stock.get(tool, 0) > 0:
			Unit.boosts[EKO.CARVE[tool]["once"]] = 1.25


func _on_build_selected(data: Resource) -> void:
	if data != null:
		_set_selling(false)
	selected = data
	_pick(null)
	preview.clear()
	# Na tlačítku je jen obrázek, jméno se ukáže po výběru.
	hud.set_hint(data.display_name if data != null else "")


## Herní tipy: co se zrovna děje, to se hodí vysvětlit.
func _offer_tips() -> void:
	if not Settings.tips or village or get_tree().paused or hud.menu_open():
		if village or hud.menu_open():
			hud.hide_tip()
		return
	if waves.wave == 0:
		hud.offer_tip("start")
	elif waves.wave >= 2:
		hud.offer_tip("vlna")
	if picked is Unit and picked.star_next():
		hud.offer_tip("sipky")
	for enemy in Enemy.all:
		if enemy.data.flying:
			hud.offer_tip("ptaci")
			break
	for cell in units:
		var id: String = units[cell].data.resource_path.get_file().get_basename()
		if id in ["club", "stone", "dagger", "trebuchet"]:
			hud.offer_tip(id)


func _on_enemy_died(enemy: Enemy) -> void:
	if enemy.data.boss and waves.wave >= int(map.info["goal"]):
		_beaten = true
		waves.last = 0
	hud.offer_tip("maso")
	economy.add(enemy.bounty)
	if enemy.bounty > 0:
		hud.gain("food", enemy.bounty)
	var body := FALLEN.new()
	body.data = enemy.data
	body.angle = enemy.facing()
	body.position = enemy.position
	entities.add_child(body)
	# Ležící zvíře je pod všemi živými, ale na pasti.
	entities.move_child(body, traps.size())
	# Obyčejné padlé může smrťák zvednout; bosse, jiné smrťáky a už jednou zvednuté ne.
	if enemy.data.every <= 1 and enemy.data.raises == 0 and enemy.bounty > 0:
		_fallen.append(body)
		if _fallen.size() > 8:
			_fallen.pop_front()
	if enemy.bounty > 0:
		_popup(enemy.bounty, enemy.position)


## Za úplňku: zombie vyleze z hrobu, dojde na nejbližší místo cesty a jde dál jako ostatní.
func _on_grave(cell: Vector2i) -> void:
	var from := map.cell_center(cell)
	var best := INF
	var way := PackedVector2Array()
	var walked := 0.0
	for route: String in map.info["routes"]:
		var lane := map.lane_points(_next_lane(), route, randf_range(-0.18, 0.18))
		var gone := 0.0
		for i in lane.size() - 1:
			var join := Geometry2D.get_closest_point_to_segment(from, lane[i], lane[i + 1])
			if from.distance_to(join) < best:
				best = from.distance_to(join)
				way = PackedVector2Array([from, join])
				way.append_array(lane.slice(i + 1))
				walked = gone + lane[i].distance_to(join) - best
			gone += lane[i].distance_to(lane[i + 1])
	var zombie: Enemy = ENEMY.instantiate()
	zombie.setup(ZOMBIE, way, waves.strength)
	zombie.travelled = walked
	_add_enemy(zombie)
	zombie.rise_up()
	Castice.in_battle("dust", from, 1.6)
	Zvuk.play("growl", -8.0)


## Smrťák zvedne poslední padlé: vstanou u něj s polovinou životů.
func _on_raise(ghost: Enemy) -> void:
	_fallen = _fallen.filter(func(body: Variant) -> bool: return is_instance_valid(body) and not body.is_queued_for_deletion())
	var raised := 0
	while raised < ghost.data.raises and not _fallen.is_empty():
		var body: Node = _fallen.pop_back()
		var enemy: Enemy = ENEMY.instantiate()
		enemy.setup(body.data, ghost.route(), waves.strength)
		enemy.hp = enemy.max_hp * 0.5
		enemy.bounty = 0
		_add_enemy(enemy)
		enemy.join(ghost, raised)
		Castice.in_battle("smoke", body.position, 1.2)
		body.queue_free()
		raised += 1
	if raised > 0:
		ghost.spend_raise()
		Zvuk.play("roar", -6.0)


func _popup(amount: int, at: Vector2) -> void:
	var popup := POPUP.new()
	popup.amount = amount
	popup.position = at
	entities.add_child(popup)


## Prokletá vrána přivolala malé.
func _on_summon(leader: Enemy) -> void:
	for i in leader.data.summon_count:
		var enemy: Enemy = ENEMY.instantiate()
		enemy.setup(leader.data.summons, leader.route(), waves.strength)
		_add_enemy(enemy)
		enemy.join(leader, i)


func _on_enemy_entered_cell(enemy: Enemy, cell: Vector2i) -> void:
	map.apply_terrain(enemy, cell)
	if traps.has(cell) and not enemy.data.flying:
		traps[cell].affect(enemy)


func _on_enemy_reached_base(enemy: Enemy) -> void:
	if not _testing:
		Zaznam.far(100)
	lives = maxi(lives - enemy.data.base_damage, 0)
	_show_lives()
	_heart.hit()
	map.hit_camp()
	Zvuk.play("swipe")
	Zvuk.play("alarm")
	if lives > 0:
		_popup(-enemy.data.base_damage, map.camp.get_center())
	Castice.in_battle("dust", map.camp.get_center() + Vector2(-30, 0), 2.0)
	if lives == 0:
		game_over = true
		_started = false
		if not _testing:
			# Smaže se jen obrana: osada zůstane a obrana začne na stejné mapě znovu.
			Save.write(_fresh_battle(eko.to_save()))
			Zaznam.lost(waves.wave, _cleared_wave())
		# Srdce vybouchne, smečka rozcupuje tábor a teprve pak se ukáže konec hry.
		Engine.time_scale = 1.0
		map.scale = Vector2.ONE
		map.position = BATTLE_TOP
		_heart.explode()
		var end := Porazka.new()
		end.finished.connect(func() -> void: hud.show_game_over(waves.wave))
		map.camp_torn = true
		map.queue_redraw()
		end.start(map)
		Zvuk.play("lose")
		get_tree().paused = true


func _on_settings_closed() -> void:
	if Settings.test_mode != _testing:
		# Zapnutí pracuje s kopií hry, vypnutí se vrátí k opravdové.
		Settings.resume = not hud.menu_open() and not game_over
		Settings.village = village
		_reload.call_deferred()
	Engine.time_scale = Settings.speed
	preview.queue_redraw()
	get_tree().paused = game_over or hud.menu_open() or hud.pause_open()


func _restart() -> void:
	Hlaseni.note("Nová hra, start v: %s" % ("osada" if Settings.village else "obrana"))
	_started = false
	if not _testing:
		Save.delete()
	Settings.save_all()
	Settings.skip_menu = true
	get_tree().paused = false
	_reload()


# --- Uložení a načtení ---

## aside = průběžně, bez čekání na disk.
func _save(aside: bool = false) -> void:
	_unsaved = 0.0
	# Bez eko ještě není hotové _ready.
	if not _started or game_over or eko == null or _testing:
		return
	var placed: Array = []
	for cell in units:
		var unit: Unit = units[cell]
		placed.append([cell.x, cell.y, unit.data.resource_path, unit.level, unit.paid, unit.stars])
	for cell in traps:
		placed.append([cell.x, cell.y, traps[cell].data.resource_path, traps[cell].level, traps[cell].paid])
	var state := {
		"food": economy.food, "lives": lives, "placed": placed,
		"enemies": Enemy.all.map(func(enemy: Enemy) -> Dictionary: return enemy.to_save()),
		"waves": waves.to_save(), "eko": eko.to_save(), "battle": map.to_save(), "lines": line_steps, "won": _won, "beaten": _beaten,
		"night": _night.to_save(), "ranks": 2,
	}
	if aside:
		Save.write_aside(state)
	else:
		Save.write(state)


func _load(state: Dictionary) -> void:
	if Settings.switch_map != "":
		# Nová mapa: boj od začátku, osada tak, jak byla.
		map.load_map(Settings.switch_map, _new_variant())
		eko.from_save(state["eko"])
		_on_gear(eko.stock, [])
		_apply_difficulty()
		# Jídlo, které už osada do boje poslala, nepropadne.
		if int(state.get("food", 0)) > economy.food and int(state["waves"].get("wave", 0)) == 0:
			economy.food = int(state["food"])
			economy.food_changed.emit(economy.food)
		return
	var battle: Dictionary = state["battle"] if state.get("battle") is Dictionary else {}
	# Starší uložená hra mapu nezná: hrálo se v Údolí.
	var saved_map := str(battle.get("map", "udoli"))
	# Nezačatá obrana na mapě, která je teď zamčená, se přesune do Údolí.
	if int(state.get("waves", {}).get("wave", 0)) == 0 and state["placed"].is_empty() and not Mapy.unlocked(saved_map):
		saved_map = "udoli"
	# Podoba mapy patří k rozehrané obraně; nová obrana dostane novou.
	var variant := int(battle.get("seed", 0))
	var untouched: bool = int(state.get("waves", {}).get("wave", 0)) == 0 and state["placed"].is_empty()
	if not battle.has("seed") and untouched:
		variant = _new_variant()
	map.load_map(saved_map, variant)
	# Vlny musí znát mapu dřív, než se načtou: starší uložené hře se síla vln dopočítává. Bez toho verze 169–172 na telefonu padaly.
	_use_map()
	_won = bool(state.get("won", false))
	_beaten = bool(state.get("beaten", false))
	map.restore(battle.get("cleared", []) if battle.get("cleared") is Array else [], battle.get("digging", []) if battle.get("digging") is Array else [])
	lives = clampi(int(state.get("lives", lives)), 1, _max_lives())
	_show_lives()
	economy.food = maxi(int(state.get("food", economy.food)), 0)
	economy.food_changed.emit(economy.food)
	# Obrana od začátku (po restartu) nemá uložené maso ani životy.
	if not state.has("food"):
		_apply_difficulty()
	waves.from_save(state["waves"])
	map.flood(waves.wave)
	_night.from_save(state["night"] if state.get("night") is Dictionary else {})
	economy.running = waves.wave > 0
	line_steps = state["lines"].duplicate() if state.get("lines") is Dictionary else {}
	for base: Resource in _bases():
		_apply_line(base)
	var homeless: Array = []
	for item in state["placed"]:
		var cell := Vector2i(int(item[0]), int(item[1]))
		var path := str(item[2])
		var level := int(item[3])
		var data: Resource = load(path) if ResourceLoader.exists(path) else null
		if data is UnitData:
			if map.can_place_unit(cell, true) and not Mapy.cells(map.info, "pond_cells").has(cell):
				_load_unit(data, map.free_near(cell), item, state)
			else:
				homeless.append([data, cell, item])
		elif data is TrapData and map.can_place_trap(cell):
			var trap: Trap = _put(data, cell)
			trap.level = clampi(level, 1, 3)
			trap.paid = int(item[4]) if item.size() > 4 else 0
	# Po aktualizaci může na místě jednotky stát hora: přesune se na nejbližší volné pole.
	for lost: Array in homeless:
		var free := map.nearest_free(lost[1])
		if free.x >= 0:
			_load_unit(lost[0], free, lost[2], state)
		else:
			economy.food += int(lost[2][4]) if lost[2].size() > 4 else 0
			economy.food_changed.emit(economy.food)
	for item in state["enemies"]:
		if ResourceLoader.exists(item["data"]) and load(item["data"]) is EnemyData:
			var enemy: Enemy = ENEMY.instantiate()
			enemy.from_save(item)
			_add_enemy(enemy)
			map.apply_terrain(enemy, map.cell_at(enemy.position))
			# Uložené uprostřed boje s aligátorem: půlky hrocha na cestě zůstávají.
			if enemy.data.boss and enemy.intro < 0.0 and map.info.has("lair") and waves.wave == int(map.info["goal"]) and not is_instance_valid(_remains):
				var lair: Array = map.info["lair"]
				var route := map.lane_points(0, "main", 0.5)
				_leave_remains(route[0] + (route[1] - route[0]).normalized() * float(lair[2]) * GameMap.TILE + PRICHOD.BITE)
	eko.from_save(state["eko"])
	_on_gear(eko.stock, [])
	# Obrana začatá od nuly: životy a jídlo podle obtížnosti osady.
	if not state.has("lives"):
		_apply_difficulty()


func _load_unit(data: UnitData, cell: Vector2i, item: Array, state: Dictionary) -> void:
	var unit: Unit = _put(data, cell)
	unit.level = clampi(int(item[3]), 1, data.max_level)
	unit.stars = clampi(int(item[5]), 0, Unit.STARS) if item.size() > 5 else 0
	unit.paid = int(item[4]) if item.size() > 4 else 0
	if unit.paid <= 0:
		unit.paid = unit.old_paid()
	# Dřív dala jedna hvězda celý stupeň najednou: ať po aktualizaci nezeslábne.
	if unit.stars > 0 and unit.stars < Unit.STARS and not state.has("ranks"):
		unit.level = data.max_level


## Nové sestavení hry za závojem "Načítám…". Stará scéna mezitím stojí, ať nic nepřeuloží.
func _reload() -> void:
	var tree := get_tree()
	if tree.root.has_node(Nacitam.NAME):
		return
	tree.root.add_child(Nacitam.new())
	process_mode = Node.PROCESS_MODE_DISABLED
	await tree.process_frame
	await tree.process_frame
	tree.reload_current_scene()
