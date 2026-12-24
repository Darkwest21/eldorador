extends Node2D
## Poražené zvíře: zavrávorá, skácí se na bok, chvíli leží a zůstane po něm lebka.

const Art := preload("res://scripts/art.gd")
const Animal := preload("res://scripts/animal.gd")
const Castice := preload("res://scripts/castice.gd")
const STAGGER := 0.2
const FALL := 0.3
## Kdy tělo dopadne a zvedne prach.
const THUD := STAGGER + FALL * 0.75
## Kdy se tělo začne měnit v lebku a jak dlouho to trvá.
const BONES := 2.2
const CHANGE := 0.7
const FADE := 1.0
const TIME := 7.0

var data: EnemyData
var angle: float = 0.0

var _age: float = 0.0


func _process(delta: float) -> void:
	var before := _age
	_age += delta
	if before < THUD and _age >= THUD:
		Castice.in_battle("dust", position, data.radius / 14.0)
	if _age >= TIME:
		queue_free()
	# Ležící tělo a lebka se nehýbou, kreslí se znovu jen při změně.
	if _age < STAGGER + FALL + 0.1 or (_age > BONES - 0.1 and _age < BONES + CHANGE + 0.1) or _age > TIME - FADE - 0.1:
		queue_redraw()


func _draw() -> void:
	paint(self, data, Vector2.ZERO, angle, _age)


static func paint(on: CanvasItem, kind: EnemyData, at: Vector2, heading: float, age: float) -> void:
	var file := Art.file_of(kind)
	var half := kind.radius * Animal.SIZE / 2.0
	var box := Rect2(-half, -half, half * 2.0, half * 2.0)
	if age < STAGGER:
		# Poslední rána: zavrávorá a zčervená.
		on.draw_set_transform(at + Vector2(sin(age * 90.0) * 3.0, 0), heading)
		on.draw_texture_rect(Art.named(file), box, false, Color(1.7, 0.9, 0.85))
	elif age < BONES + CHANGE:
		var fall := ease(clampf((age - STAGGER) / FALL, 0.0, 1.0), 2.0)
		var fade := 1.0 - clampf((age - BONES) / CHANGE, 0.0, 1.0)
		# Ležící zvíře nemá mít nohy nahoře.
		var side := -1.0 if cos(heading) < -0.1 else 1.0
		if fall < 1.0:
			on.draw_set_transform(at, heading + fall * 0.35 * side, Vector2(1.0, 1.0 - 0.35 * fall))
			on.draw_texture_rect(Art.named(file), box, false, Color(1, 1, 1, 1.0 - fall))
		on.draw_set_transform(at, heading - (1.0 - fall) * 0.35 * side, Vector2(1.0, side) * (1.12 - 0.12 * fall))
		on.draw_texture_rect(Art.named(file + "_dead"), box, false, Color(1, 1, 1, fall * fade))
	if age >= BONES:
		var alpha := minf(clampf((age - BONES) / CHANGE, 0.0, 1.0), clampf((TIME - age) / FADE, 0.0, 1.0))
		on.draw_set_transform(at, heading)
		on.draw_texture_rect(Art.named(file + "_skull"), Rect2(box.position * 0.75, box.size * 0.75), false, Color(1, 1, 1, alpha))
	on.draw_set_transform(Vector2.ZERO)
