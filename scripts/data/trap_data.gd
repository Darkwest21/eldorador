class_name TrapData
extends Resource

@export var display_name: String = ""
@export var cost: int = 0
## Zranění při jednom vstupu nepřítele na dlaždici.
@export var damage: float = 0.0
@export var color: Color = Color.WHITE
## Past zpomaluje, dokud se jí zvíře dotýká (0.1 = o 10 % pomaleji). Větší než 0 = zpomalující past.
@export var slow: float = 0.0
## Vylepšení pasti (TrapData), prázdné = není.
@export var evolves_to: Resource
@export var evolve_cost: int = 0
@export var evolve_wave: int = 0
## Po stupních: kolik života zvířete ubere (0.08 = 8 %), o kolik zpomalí a kolik stojí další stupeň.
@export var share: Array[float] = []
@export var slows: Array[float] = []
@export var upgrade_costs: Array[int] = []
## Nejvíc kolik života zvířeti vezmou pasti dohromady, když šlápne na tuhle.
@export var most: float = 0.5
