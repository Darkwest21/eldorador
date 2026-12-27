extends Node2D
## Jedovatý plivanec dilophosaura: letí obloukem na jednotku, rozprskne se a jednotka chvíli nebojuje.

const Fx := preload("res://scripts/fx.gd")
const Zvuk := preload("res://scripts/zvuk.gd")
const FLY := 0.45
const SPLAT := 0.35
const STUN := 2.5
const GREEN := Color(0.5, 0.86, 0.16)

var from := Vector2.ZERO
var unit: Node2D
var _to := Vector2.ZERO
var _age := 0.0
var _hit := false


func _ready() -> void:
	z_index = 3
	_to = unit.position


func _process(delta: float) -> void:
	_age += delta
	if _age >= FLY and not _hit:
		_hit = true
		if is_instance_valid(unit):
			unit.blind(STUN)
		Zvuk.play("splat")
	if _age >= FLY + SPLAT:
		queue_free()
		return
	queue_redraw()


func _spot(t: float) -> Vector2:
	return from.lerp(_to, t) + Vector2(0, -sin(PI * t) * 46.0)


func _draw() -> void:
	if _age < FLY:
		var t := _age / FLY
		for i in 5:
			var at := _spot(maxf(t - i * 0.06, 0.0))
			Fx.dot(self, at, 9.0 - i * 1.4, Color(0.15, 0.25, 0.05))
			Fx.dot(self, at, 7.0 - i * 1.2, GREEN)
		return
	var k := (_age - FLY) / SPLAT
	for i in 9:
		var way := Vector2.from_angle(TAU * i / 9.0 + 0.4)
		Fx.dot(self, _to + way * (8.0 + k * 34.0), 6.0 * (1.0 - k) + 1.0, Color(GREEN, 1.0 - k))
