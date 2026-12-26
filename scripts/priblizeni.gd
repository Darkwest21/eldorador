extends Node
## Přiblížení dvěma prsty (na počítači kolečkem myši). Jen hlásí, o kolik a kde.

signal zoomed(factor: float, center: Vector2)

## Dokud je pravda, prsty přibližují a nic jiného se z jejich pohybu neděje.
static var held: bool = false

var _fingers: Dictionary = {}
var _span: float = 0.0


func _ready() -> void:
	held = false


func _notification(what: int) -> void:
	# Po pauze nebo nabídce se prsty zapomenou.
	if what == NOTIFICATION_PAUSED:
		_fingers.clear()
		held = false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			# První prst má vždy číslo 0: co zbylo po ztraceném puštění, se zapomene.
			if event.index == 0:
				_fingers.clear()
			# Nový první prst: předchozí stahování dvěma prsty skončilo.
			if _fingers.is_empty():
				held = false
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
			# Všechny prsty jsou nahoře: stahování skončilo.
			if _fingers.is_empty():
				held = false
		if _fingers.size() >= 2:
			held = true
			_span = _spread()
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_fingers[event.index] = event.position
		if _fingers.size() >= 2:
			var span := _spread()
			if _span > 20.0 and span > 20.0:
				zoomed.emit(span / _span, _middle())
			_span = span
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoomed.emit(1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12, event.position)


func _spread() -> float:
	var points := _fingers.values()
	return (points[0] as Vector2).distance_to(points[1])


func _middle() -> Vector2:
	var points := _fingers.values()
	return ((points[0] as Vector2) + points[1]) / 2.0
