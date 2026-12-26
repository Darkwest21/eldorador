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
## Po stupních: kolik života zvířete ubere (0.08 = 8 %), jak dlouho zpomalí a kolik stojí další stupeň.
@export var share: Array[float] = []
@export var slow_times: Array[float] = []
@export var upgrade_costs: Array[int] = []
## Nejvíc kolik života zvířeti vezmou pasti dohromady, když šlápne na tuhle.
@export var most: float = 0.5
