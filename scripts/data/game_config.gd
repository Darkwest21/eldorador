class_name GameConfig
extends Resource

@export var start_food: int = 220
## Pasivní příjem jídla za sekundu.
@export var food_per_second: float = 1.2
@export var base_lives: int = 20
## Pauza před automatickým startem další vlny.
@export var wave_pause: float = 15.0

@export var units: Array[Resource] = []
@export var traps: Array[Resource] = []
@export var enemies: Array[Resource] = []
