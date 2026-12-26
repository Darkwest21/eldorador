class_name UnitData
extends Resource

@export var display_name: String = ""
@export var cost: int = 0
## Od které vlny se dá koupit (0 = hned).
@export var unlock_wave: int = 0
@export var damage: float = 0.0
## Dosah v dlaždicích od středu jednotky.
@export var attack_range: float = 1.5
## Pauza mezi útoky v sekundách.
@export var cooldown: float = 1.0
## Rychlost střely v dlaždicích za sekundu. 0 = útok na blízko.
@export var projectile_speed: float = 0.0
@export var color: Color = Color.WHITE

@export_group("Vylepšení")
@export var max_level: int = 4
## Cena dalšího vylepšení = upgrade_cost × současná úroveň.
@export var upgrade_cost: int = 40
## O kolik se za každou úroveň zvýší zranění (0.5 = o 50 %) a dosah (v dlaždicích).
@export var damage_per_level: float = 0.2
@export var range_per_level: float = 0.17

@export_group("Vývoj")
## Další stupeň (UnitData), prázdné = konec řady. Po vývoji začíná jednotka na 1. úrovni a má být už tehdy
## asi o 20 % silnější za sekundu než předchozí stupeň vylepšený naplno (ať se vývoj vyplatí). Vyvinuté
## stupně proto mají menší damage_per_level (0.15), aby konec řady neulítl.
@export var evolves_to: Resource
@export var evolve_cost: int = 0
## Od které vlny se dá vyvinout.
@export var evolve_wave: int = 0
## Vzhled střely: stone, spear, arrow, bolt.
@export var shot: String = "stone"

@export_group("Salva")
## Nejmenší počet střel najednou. Další míří na nepřátele poblíž hlavního cíle.
@export var volley_min: int = 1
## Šance na volley_min, volley_min + 1, ... střel (dohromady 1). Prázdné = vždy volley_min.
@export var volley_chances: Array[float] = []
## Jak velká se jednotka kreslí, v pixelech.
@export var draw_size: float = 84.0
## Poloměr, ve kterém střela po dopadu zraní všechny, v dlaždicích. 0 = jen cíl.
@export var splash: float = 0.0
## Průrazná střela: kolik nepřátel v řadě zasáhne. 0 = obyčejná střela.
@export var pierce: int = 0
## Střelný prach: velikost kouře u hlavně (0 = bez kouře) a jak daleko od středu je ústí (px).
@export var smoke: float = 0.0
@export var muzzle: float = 0.0

@export_group("Schopnost")
## whirl, thrust, backstab, double, twin, knock, frenzy, blast, carcass, boulder, canister (scripts/schopnost.gd).
@export var skill: String = ""
## Spustí se každý N-tý útok (0 = neřídí se počtem), nebo náhodně s touhle šancí.
@export var skill_every: int = 0
@export var skill_chance: float = 0.0

@export_group("Náhoda")
## Šance na zvláštní útok (0.1 = 1 z 10).
@export var special_chance: float = 0.0
@export var special_name: String = ""
## Násobek zranění při zvláštním útoku.
@export var special_damage: float = 1.0
## Poloměr zásahu do okolí v dlaždicích. 0 = jen cíl.
@export var special_radius: float = 0.0
## Zpomalení cíle (0.5 = poloviční rychlost) a jak dlouho trvá.
@export var special_slow: float = 0.0
@export var special_slow_time: float = 0.0
