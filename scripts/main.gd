extends Node2D
## Propojuje mapu, ekonomiku, vlny a rozhraní.

const CONFIG := preload("res://data/game.tres")
const ENEMY := preload("res://scenes/enemy.tscn")
const UNIT := preload("res://scenes/unit.tscn")
const TRAP := preload("res://scenes/trap.tscn")

@onready var map: GameMap = $Map
@onready var entities: Node2D = $Map/Entities
@onready var economy: Economy = $Economy
@onready var waves: WaveManager = $Waves
@onready var hud: Hud = $Hud

var lives: int
var selected: Resource = null
var traps: Dictionary = {}


func _ready() -> void:
	var config: GameConfig = CONFIG
	lives = config.base_lives
	hud.setup(config)
	hud.set_lives(lives)
	economy.food_changed.connect(hud.set_food)
	economy.setup(config.start_food, config.food_per_second)
	waves.setup(config)
	waves.spawn_requested.connect(_spawn_enemy)
	hud.build_selected.connect(func(data: Resource) -> void: selected = data)
	hud.next_wave_pressed.connect(waves.start_next_wave)
	hud.restart_pressed.connect(_restart)


func _process(_delta: float) -> void:
	hud.set_wave(waves.wave, waves.countdown, waves.is_spawning())


# Na Androidu se ťuknutí převádí na kliknutí myší, stačí tedy jedna obsluha.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if selected != null:
		_try_build(map.cell_at((map.make_input_local(click) as InputEventMouseButton).position))


func _try_build(cell: Vector2i) -> void:
	if selected is UnitData and map.can_place_unit(cell):
		if economy.spend(selected.cost):
			var unit: Unit = UNIT.instantiate()
			unit.setup(selected)
			_place(unit, cell)
	elif selected is TrapData and map.can_place_trap(cell):
		if economy.spend(selected.cost):
			var trap: Trap = TRAP.instantiate()
			trap.setup(selected)
			_place(trap, cell)
			traps[cell] = trap
			# Past leží pod nepřáteli.
			entities.move_child(trap, 0)


func _place(node: Node2D, cell: Vector2i) -> void:
	node.position = map.cell_center(cell)
	map.occupied[cell] = true
	entities.add_child(node)


func _spawn_enemy(data: EnemyData, hp_multiplier: float) -> void:
	var enemy: Enemy = ENEMY.instantiate()
	enemy.setup(data, map.lane_points(randi() % 2), hp_multiplier)
	enemy.add_to_group("enemies")
	enemy.died.connect(_on_enemy_died)
	enemy.reached_base.connect(_on_enemy_reached_base)
	enemy.entered_cell.connect(_on_enemy_entered_cell)
	entities.add_child(enemy)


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
		hud.show_game_over(waves.wave)
		# Rozhraní musí reagovat i při zastavené hře.
		hud.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
