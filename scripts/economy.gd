class_name Economy
extends Node
## Jediný zdroj: jídlo. Sem později přijde plná ekonomika.

signal food_changed(food: int)

var food: int = 0

## Maso přibývá samo až od spuštění první vlny.
var running := false
var _per_second: float = 0.0
var _partial: float = 0.0


func setup(start_food: int, per_second: float) -> void:
	food = start_food
	_per_second = per_second
	food_changed.emit(food)


func _process(delta: float) -> void:
	if not running:
		return
	_partial += _per_second * delta
	if _partial >= 1.0:
		var whole := int(_partial)
		_partial -= whole
		add(whole)


func add(amount: int) -> void:
	food += amount
	food_changed.emit(food)


func spend(amount: int) -> bool:
	if food < amount:
		return false
	add(-amount)
	return true
