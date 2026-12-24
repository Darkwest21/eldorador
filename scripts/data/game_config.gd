class_name GameConfig
extends Resource

@export var start_food: int = 220
## Pasivní příjem jídla za sekundu.
@export var food_per_second: float = 1.2
@export var base_lives: int = 20
## Pauza před automatickým startem další vlny.
@export var wave_pause: float = 15.0
## O kolik se za každou vlnu zvýší životy nepřátel (0.1 = o 10 %).
@export var hp_growth_per_wave: float = 0.1
## Od které vlny nepřátelé sílí rychleji a o kolik (násobí se druhou mocninou vln navíc).
@export var late_wave: int = 8
@export var hp_late_growth: float = 0.0

@export var units: Array[Resource] = []
@export var traps: Array[Resource] = []
@export var enemies: Array[Resource] = []
