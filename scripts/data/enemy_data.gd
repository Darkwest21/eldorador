class_name EnemyData
extends Resource

@export var display_name: String = ""
@export var max_hp: float = 10.0
## Dlaždice za sekundu.
@export var speed: float = 1.0
@export var reward: int = 1
@export var base_damage: int = 1
@export var radius: float = 16.0
@export var color: Color = Color.WHITE

@export_group("Ve vlnách")
@export var first_wave: int = 1
@export var base_count: int = 5
@export var count_per_wave: float = 1.0
@export var spawn_interval: float = 1.0
