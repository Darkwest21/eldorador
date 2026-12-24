extends RefCounted
## Kreslení zvířete v pohybu, společné pro bojiště i animaci v menu.
## Krok se řídí ujetou vzdáleností, takže zpomalené zvíře pomaleji i přebírá nohama.

const Art := preload("res://scripts/art.gd")
const FRAMES := 6
## Obrázek je v poměru k poloměru zvířete.
const SIZE := 3.7
## Délka kroku v pixelech, kolébání a natahování v trysku.
const GAIT := {
	"wolf": {"stride": 62.0, "sway": 0.0, "stretch": 0.08},
	"boar": {"stride": 46.0, "sway": 0.07, "stretch": 0.0},
	"bear": {"stride": 74.0, "sway": 0.06, "stretch": 0.03},
	"hippo": {"stride": 62.0, "sway": 0.035, "stretch": 0.0},
	"mammoth": {"stride": 104.0, "sway": 0.028, "stretch": 0.0},
}


static func draw(canvas: CanvasItem, data: Resource, at: Vector2, angle: float, travelled: float, hurt: float) -> void:
	var file := data.resource_path.get_file().get_basename()
	var gait: Dictionary = GAIT.get(file, GAIT["boar"])
	var radius: float = data.radius
	var cycle := fposmod(travelled / float(gait["stride"]), 1.0)
	var texture := Art.named("%s_%d" % [file, int(cycle * FRAMES)])
	if texture == null:
		texture = Art.of(data)
	var forward := Vector2.from_angle(angle)
	var across := Vector2(-forward.y, forward.x)
	# Prach od zadních nohou, těžší zvíře zvedá víc.
	var dust := radius / 18.0
	for i in 3:
		var age := fposmod(cycle + i / 3.0, 1.0)
		var side := across * (radius * 0.55 if i % 2 == 0 else -radius * 0.55)
		canvas.draw_circle(at - forward * (radius * 1.2 + age * 16.0) + side, (2.0 + age * 4.0) * dust,
			Color(0.62, 0.52, 0.36, 0.5 * (1.0 - age)))
	# Stín protažený po délce těla.
	canvas.draw_set_transform(at + Vector2(3, 6), angle, Vector2(1.35, 0.85))
	canvas.draw_circle(Vector2.ZERO, radius * 0.9, Color(0, 0, 0, 0.22))
	var stretch := Vector2.ONE
	var s := sin(cycle * TAU) * float(gait["stretch"])
	stretch = Vector2(1.0 + s, 1.0 - s * 0.6)
	var turn := angle + sin(cycle * TAU) * float(gait["sway"])
	var size := radius * SIZE
	# Po zásahu krátce blikne a cukne dozadu.
	var shown := at - forward * hurt * 18.0
	var tint := Color.WHITE.lerp(Color(2.4, 1.3, 1.2), clampf(hurt / 0.15, 0.0, 1.0))
	canvas.draw_set_transform(shown, turn, stretch)
	canvas.draw_texture_rect(texture, Rect2(-size / 2.0, -size / 2.0, size, size), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)
