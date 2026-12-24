class_name TrapData
extends Resource

@export var display_name: String = ""
@export var cost: int = 0
## Zranění při jednom vstupu nepřítele na dlaždici.
@export var damage: float = 0.0
@export var color: Color = Color.WHITE
## Zpomalení při vstupu (0.5 = poloviční rychlost) a jak dlouho trvá.
@export var slow: float = 0.0
@export var slow_time: float = 0.0
## Vylepšení pasti (TrapData), prázdné = není.
@export var evolves_to: Resource
@export var evolve_cost: int = 0
@export var evolve_wave: int = 0
