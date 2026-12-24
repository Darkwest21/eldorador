extends Node2D
## Poražené zvíře: zavrávorá, skácí se na bok, chvíli leží a zůstane po něm lebka.

const Art := preload("res://scripts/art.gd")
const Animal := preload("res://scripts/animal.gd")
const STAGGER := 0.2
const FALL := 0.3
## Kdy se tělo začne měnit v lebku a jak dlouho to trvá.
const BONES := 2.2
const CHANGE := 0.7
const FADE := 1.0
const TIME := 7.0

var data: Resource
var angle: float = 0.0

var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	paint(self, data, Vector2.ZERO, angle, _age)


static func paint(canvas: CanvasItem, kind: Resource, at: Vector2, heading: float, age: float) -> void:
	var file := kind.resource_path.get_file().get_basename()
	var radius: float = kind.radius
	var size: float = radius * Animal.SIZE
	var box := Rect2(-size / 2.0, -size / 2.0, size, size)
	if age < STAGGER:
		# Poslední rána: zavrávorá a zčervená.
		canvas.draw_set_transform(at + Vector2(sin(age * 90.0) * 3.0, 0), heading)
		canvas.draw_texture_rect(Art.of(kind), box, false, Color(1.7, 0.9, 0.85))
	elif age < BONES + CHANGE:
		var fall := ease(clampf((age - STAGGER) / FALL, 0.0, 1.0), 2.0)
		var fade := 1.0 - clampf((age - BONES) / CHANGE, 0.0, 1.0)
		# Ležící zvíře nemá mít nohy nahoře.
		var side := -1.0 if cos(heading) < -0.1 else 1.0
		if fall < 1.0:
			canvas.draw_set_transform(at, heading + fall * 0.35 * side, Vector2(1.0, 1.0 - 0.35 * fall))
			canvas.draw_texture_rect(Art.of(kind), box, false, Color(1, 1, 1, 1.0 - fall))
		canvas.draw_set_transform(at, heading - (1.0 - fall) * 0.35 * side, Vector2(1.0, side) * (1.12 - 0.12 * fall))
		canvas.draw_texture_rect(Art.named(file + "_dead"), box, false, Color(1, 1, 1, fall * fade))
	if age >= BONES:
		var alpha := minf(clampf((age - BONES) / CHANGE, 0.0, 1.0), clampf((TIME - age) / FADE, 0.0, 1.0))
		canvas.draw_set_transform(at, heading)
		canvas.draw_texture_rect(Art.named(file + "_skull"), Rect2(box.position * 0.75, box.size * 0.75), false, Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
	# Prach, jak tělo dopadne.
	var puff := (age - STAGGER - FALL * 0.7) / 0.5
	if puff > 0.0 and puff < 1.0:
		for i in 9:
			var spot := at + Vector2.from_angle(i * TAU / 9.0) * radius * (0.9 + puff * 0.9)
			canvas.draw_circle(spot, (3.0 + puff * 5.0) * radius / 20.0, Color(0.66, 0.56, 0.4, 0.65 * (1.0 - puff)))
