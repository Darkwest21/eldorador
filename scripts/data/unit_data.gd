class_name UnitData
extends Resource

@export var display_name: String = ""
@export var cost: int = 0
@export var damage: float = 0.0
## Dosah v dlaždicích od středu jednotky.
@export var attack_range: float = 1.5
## Pauza mezi útoky v sekundách.
@export var cooldown: float = 1.0
## Rychlost střely v dlaždicích za sekundu. 0 = útok na blízko.
@export var projectile_speed: float = 0.0
@export var color: Color = Color.WHITE
