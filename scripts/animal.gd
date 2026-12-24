extends RefCounted
## Kreslení zvířete v pohybu, společné pro bojiště i animaci v menu.
## Krok se řídí ujetou vzdáleností, takže zpomalené zvíře pomaleji i přebírá nohama.

const Art := preload("res://scripts/art.gd")
const FRAMES := 6


static func draw(canvas: CanvasItem, data: Resource, at: Vector2, angle: float, travelled: float, hurt: float) -> void:
	var file := data.resource_path.get_file().get_basename()
	var wolf := file == "wolf"
	var radius: float = data.radius
	var cycle := fposmod(travelled / (62.0 if wolf else 46.0), 1.0)
	var texture := Art.named("%s_%d" % [file, int(cycle * FRAMES)])
	if texture == null:
		texture = Art.of(data)
	var forward := Vector2.from_angle(angle)
	# Prach od zadních nohou.
	for i in 3:
		var age := fposmod(cycle + i / 3.0, 1.0)
		var side := Vector2(-forward.y, forward.x) * (radius * 0.45 if i % 2 == 0 else -radius * 0.45)
		canvas.draw_circle(at - forward * (radius * 1.2 + age * 16.0) + side, 2.0 + age * 4.0,
			Color(0.62, 0.52, 0.36, 0.5 * (1.0 - age)))
	canvas.draw_circle(at + Vector2(3, 5), radius * 0.8, Color(0, 0, 0, 0.22))
	# Vlk se v trysku natahuje, kanec se kolébá.
	var stretch := Vector2.ONE
	var turn := angle
	if wolf:
		var s := sin(cycle * TAU) * 0.08
		stretch = Vector2(1.0 + s, 1.0 - s * 0.6)
	else:
		turn += sin(cycle * TAU) * 0.07
	var size := radius * 3.5
	# Po zásahu krátce blikne a cukne dozadu.
	var shown := at - forward * hurt * 18.0
	var tint := Color.WHITE.lerp(Color(2.4, 1.3, 1.2), clampf(hurt / 0.15, 0.0, 1.0))
	canvas.draw_set_transform(shown, turn, stretch)
	canvas.draw_texture_rect(texture, Rect2(-size / 2.0, -size / 2.0, size, size), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)
