extends Node2D
## Propojuje mapu, ekonomiku, vlny a rozhraní.

const CONFIG := preload("res://data/game.tres")
const ENEMY := preload("res://scenes/enemy.tscn")
const UNIT := preload("res://scenes/unit.tscn")
const TRAP := preload("res://scenes/trap.tscn")
const EKO := preload("res://scripts/eko.gd")

var lives: int
var selected: Resource = null
var traps: Dictionary = {}
var units: Dictionary = {}
var picked: Unit = null
var game_over: bool = false
var eko: EKO

@onready var map: GameMap = $Map
@onready var entities: Node2D = $Map/Entities
@onready var preview: BuildPreview = $Map/Preview
@onready var economy: Economy = $Economy
@onready var waves: WaveManager = $Waves
@onready var updater: Updater = $Updater
@onready var hud: Hud = $Hud


func _enter_tree() -> void:
	Settings.load_all()


func _ready() -> void:
	var config: GameConfig = CONFIG
	Engine.time_scale = Settings.speed
	lives = config.base_lives
	hud.setup(config, updater)
	hud.set_lives(lives)
	economy.food_changed.connect(hud.set_food)
	economy.setup(config.start_food, config.food_per_second)
	waves.setup(config)
	waves.spawn_requested.connect(_spawn_enemy)
	waves.skipped.connect(_on_wait_skipped)
	hud.build_selected.connect(_on_build_selected)
	hud.next_wave_pressed.connect(waves.start_next_wave)
	hud.restart_pressed.connect(_restart)
	hud.upgrade_pressed.connect(_upgrade_picked)
	hud.evolve_pressed.connect(_evolve_picked)
	hud.settings_opened.connect(func() -> void: get_tree().paused = true)
	hud.settings_closed.connect(_on_settings_closed)
	hud.menu_pressed.connect(_show_menu)
	hud.game_requested.connect(func() -> void: get_tree().paused = game_over)
	eko = EKO.new()
	eko.visible = false
	add_child(eko)
	# Kreslí se pod rozhraním, na stejné místě jako bojiště.
	eko.changed.connect(func(wood: int) -> void: hud.set_eko(wood, eko.cost()))
	eko.hint.connect(hud.set_eko_hint)
	hud.set_eko(eko.wood, eko.cost())
	hud.set_eko_hint("Máš 2 dřeva. Postav pilu nebo domeček")
	hud.eko_toggled.connect(_toggle_eko)
	hud.eko_build.connect(eko.choose)
	if Settings.skip_menu:
		Settings.skip_menu = false
		get_tree().paused = false
	else:
		hud.show_menu(false)
		get_tree().paused = true


## Na EM bojiště stojí, osada běží pořád.
func _toggle_eko() -> void:
	var on := not eko.visible
	if on:
		_pick(null)
		preview.clear()
	eko.visible = on
	map.visible = not on
	for node in [map, waves, economy]:
		node.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	hud.show_eko(on)


func _show_menu() -> void:
	# Po konci hry není k čemu se vracet.
	hud.show_menu(not game_over)
	get_tree().paused = true


func _process(_delta: float) -> void:
	hud.set_wave(waves.wave, waves.countdown, waves.is_spawning())


# Na Androidu se ťuknutí převádí na kliknutí myší, stačí tedy jedna obsluha.
func _unhandled_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null or eko.visible:
		return
	var touch := event.device == InputEvent.DEVICE_ID_EMULATION
	var cell := map.cell_at((map.make_input_local(mouse) as InputEventMouse).position)
	var click := event as InputEventMouseButton
	if click == null:
		# Myš ukazuje náhled už při najetí, prst při posouvání.
		if selected != null and event is InputEventMouseMotion:
			_show_preview(cell)
		return
	if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if units.has(cell):
		_pick(units[cell])
		return
	if picked != null:
		# Ťuknutí vedle jen zruší výběr jednotky a vrátí stavění.
		_pick(null)
		preview.clear()
		hud.set_hint("")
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


func _pick(unit: Unit) -> void:
	picked = unit
	if unit != null:
		selected = null
		hud.clear_build()
	hud.show_upgrade(unit)
	if unit != null:
		preview.inspect(unit)


func _upgrade_picked() -> void:
	if picked == null or not picked.can_upgrade():
		return
	if not economy.spend(picked.upgrade_price()):
		hud.set_hint("Málo jídla")
		return
	picked.upgrade()
	_pick(picked)


func _evolve_picked() -> void:
	if picked == null or not picked.can_evolve(waves.wave):
		return
	if not economy.spend(picked.data.evolve_cost):
		hud.set_hint("Málo jídla")
		return
	picked.evolve()
	_pick(picked)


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
	if not _can_place(cell):
		_show_preview(cell)
		hud.set_hint("Sem to postavit nejde")
		return
	if not economy.spend(selected.cost):
		hud.set_hint("Málo jídla")
		return
	if selected is UnitData:
		var unit: Unit = UNIT.instantiate()
		unit.setup(selected)
		unit.add_to_group("units")
		_place(unit, cell)
		units[cell] = unit
	else:
		var trap: Trap = TRAP.instantiate()
		trap.setup(selected)
		_place(trap, cell)
		traps[cell] = trap
		# Past leží pod nepřáteli.
		entities.move_child(trap, 0)
	preview.clear()
	hud.set_hint("")


func _place(node: Node2D, cell: Vector2i) -> void:
	node.position = map.cell_center(cell)
	map.occupied[cell] = true
	entities.add_child(node)


## Jídlo, které by za přeskočený čas přibylo samo.
func _on_wait_skipped(seconds: float) -> void:
	var bonus := roundi(seconds * CONFIG.food_per_second)
	if bonus > 0:
		economy.add(bonus)
		hud.set_hint("+%d jídla navíc" % bonus)


func _spawn_enemy(data: EnemyData, hp_multiplier: float) -> void:
	var enemy: Enemy = ENEMY.instantiate()
	enemy.setup(data, map.lane_points(randi() % 2), hp_multiplier)
	enemy.add_to_group("enemies")
	enemy.died.connect(_on_enemy_died)
	enemy.reached_base.connect(_on_enemy_reached_base)
	enemy.entered_cell.connect(_on_enemy_entered_cell)
	entities.add_child(enemy)


func _on_build_selected(data: Resource) -> void:
	selected = data
	_pick(null)
	preview.clear()
	hud.set_hint("")


func _on_enemy_died(enemy: Enemy) -> void:
	enemy.remove_from_group("enemies")
	economy.add(enemy.data.reward)


func _on_enemy_entered_cell(enemy: Enemy, cell: Vector2i) -> void:
	if traps.has(cell):
		traps[cell].affect(enemy)


func _on_enemy_reached_base(enemy: Enemy) -> void:
	enemy.remove_from_group("enemies")
	lives = maxi(lives - enemy.data.base_damage, 0)
	hud.set_lives(lives)
	if lives == 0:
		game_over = true
		hud.show_game_over(waves.wave)
		get_tree().paused = true


func _on_settings_closed() -> void:
	Engine.time_scale = Settings.speed
	preview.queue_redraw()
	get_tree().paused = game_over or hud.menu_open()


func _restart() -> void:
	Settings.save_all()
	Settings.skip_menu = true
	get_tree().paused = false
	get_tree().reload_current_scene()
