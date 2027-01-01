extends RefCounted
## Kreslení zvířete v pohybu, společné pro bojiště i animaci v menu.
## Krok se řídí ujetou vzdáleností, takže zpomalené zvíře pomaleji i přebírá nohama.

const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")
## Obrázek je v poměru k poloměru zvířete.
const SIZE := 3.7
## Délka kroku v pixelech, kolébání a natahování v trysku.
const GAIT := {
	"vydra": {"stride": 40.0, "sway": 0.07, "stretch": 0.09},
	"tapir": {"stride": 58.0, "sway": 0.035, "stretch": 0.02},
	"pakun": {"stride": 66.0, "sway": 0.02, "stretch": 0.07},
	"buvol": {"stride": 76.0, "sway": 0.035, "stretch": 0.02},
	"rak": {"stride": 34.0, "sway": 0.02, "stretch": 0.0},
	"varan": {"stride": 58.0, "sway": 0.04, "stretch": 0.0},
	"ropucha": {"stride": 96.0, "sway": 0.0, "stretch": 0.0, "hop": 9.0},
	"aligator": {"stride": 96.0, "sway": 0.045, "stretch": 0.0},
	"dingo": {"stride": 62.0, "sway": 0.0, "stretch": 0.08},
	"hyena": {"stride": 54.0, "sway": 0.05, "stretch": 0.02},
	"zirafa": {"stride": 112.0, "sway": 0.025, "stretch": 0.0, "shadow": 0.8},
	"slon": {"stride": 104.0, "sway": 0.026, "stretch": 0.0},
	"nosorozec": {"stride": 92.0, "sway": 0.024, "stretch": 0.0},
	"zombie": {"stride": 34.0, "sway": 0.07, "stretch": 0.0},
	"kostlivec": {"stride": 62.0, "sway": 0.0, "stretch": 0.07},
	"zombivlk": {"stride": 62.0, "sway": 0.0, "stretch": 0.07},
	"pavoucek": {"stride": 20.0, "sway": 0.04, "stretch": 0.0, "shadow": 0.8},
	"vdova": {"stride": 46.0, "sway": 0.03, "stretch": 0.0},
	"sklipkan": {"stride": 44.0, "sway": 0.03, "stretch": 0.0},
	"snek": {"stride": 60.0, "sway": 0.01, "stretch": 0.03},
	"cerv": {"stride": 56.0, "sway": 0.05, "stretch": 0.05},
	"larva": {"stride": 34.0, "sway": 0.05, "stretch": 0.06},
	"svab": {"stride": 26.0, "sway": 0.05, "stretch": 0.0, "shadow": 0.8},
	"had": {"stride": 120.0, "sway": 0.01, "stretch": 0.0, "shadow": 0.6},
	"jelen": {"stride": 66.0, "sway": 0.02, "stretch": 0.07},
	"los": {"stride": 92.0, "sway": 0.03, "stretch": 0.02},
	"sob": {"stride": 84.0, "sway": 0.03, "stretch": 0.04},
	"zebra": {"stride": 68.0, "sway": 0.02, "stretch": 0.07},
	"lev": {"stride": 74.0, "sway": 0.02, "stretch": 0.07},
	"tygr": {"stride": 72.0, "sway": 0.02, "stretch": 0.08},
	"bizon": {"stride": 70.0, "sway": 0.04, "stretch": 0.03},
	"pizmon": {"stride": 64.0, "sway": 0.04, "stretch": 0.02},
	"krokodyl": {"stride": 58.0, "sway": 0.08, "stretch": 0.0},
	"turtle_a": {"stride": 46.0, "sway": 0.05, "stretch": 0.0},
	"turtle_b": {"stride": 46.0, "sway": 0.05, "stretch": 0.0},
	"turtle_c": {"stride": 46.0, "sway": 0.05, "stretch": 0.0},
	"turtle_a_bare": {"stride": 50.0, "sway": 0.06, "stretch": 0.04},
	"turtle_b_bare": {"stride": 50.0, "sway": 0.06, "stretch": 0.04},
	"turtle_c_bare": {"stride": 50.0, "sway": 0.06, "stretch": 0.04},
	"wolf": {"stride": 62.0, "sway": 0.0, "stretch": 0.08},
	"boar": {"stride": 46.0, "sway": 0.07, "stretch": 0.0},
	"bear": {"stride": 74.0, "sway": 0.06, "stretch": 0.03},
	"hippo": {"stride": 62.0, "sway": 0.035, "stretch": 0.0},
	"mammoth": {"stride": 104.0, "sway": 0.028, "stretch": 0.0},
	"compsognathus": {"stride": 34.0, "sway": 0.06, "stretch": 0.05, "shadow": 0.8},
	"velociraptor": {"stride": 70.0, "sway": 0.03, "stretch": 0.07, "shadow": 0.7},
	"stegosaurus": {"stride": 80.0, "sway": 0.025, "stretch": 0.0, "shadow": 0.9},
	"triceratops": {"stride": 86.0, "sway": 0.025, "stretch": 0.0, "shadow": 0.9},
	"tyrannosaurus": {"stride": 110.0, "sway": 0.03, "stretch": 0.02, "shadow": 0.7},
	"brachiosaurus": {"stride": 150.0, "sway": 0.015, "stretch": 0.0, "shadow": 0.6},
}


static func draw(on: CanvasItem, data: EnemyData, at: Vector2, angle: float, travelled: float, hurt: float) -> void:
	var file := Art.file_of(data)
	if data.flying:
		_fly(on, data, file, at, angle, travelled, hurt)
		return
	var gait: Dictionary = GAIT.get(file, GAIT["boar"])
	var radius := data.radius
	var cycle := fposmod(travelled / float(gait["stride"]), 1.0)
	var frames := Art.strip(file + "_")
	var ahead := Vector2.from_angle(angle)
	# Prach od zadních nohou, těžší zvíře zvedá víc.
	var side := Vector2(-ahead.y, ahead.x) * radius * 0.5
	for i in 2:
		var age := fposmod(cycle + i * 0.5, 1.0)
		Fx.soft(on, at - ahead * (radius * 1.2 + age * 16.0) + side * (1 - i * 2), (3.0 + age * 6.0) * radius / 18.0,
			Color(0.62, 0.52, 0.36, 0.7 * (1.0 - age)))
	# Stín protažený po délce těla.
	# Velká zvířata stín ve svém tvaru, malá ovál; stejný směr jako u jednotek.
	if radius >= 22.0:
		var h := radius * SIZE / 2.0
		on.draw_set_transform(at + Vector2(7, 11), angle)
		on.draw_texture_rect(frames[int(cycle * frames.size())], Rect2(-h, -h, h * 2.0, h * 2.0), false, Color(0, 0, 0, 0.32))
	else:
		on.draw_set_transform(at + Vector2(6, 9), angle, Vector2(1.45, 0.95))
		Fx.soft(on, Vector2.ZERO, radius * 1.2 * float(gait.get("shadow", 1.0)), Color(0, 0, 0, 0.6))
	var wave := sin(cycle * TAU)
	var stretch: float = wave * float(gait["stretch"])
	var half := radius * SIZE / 2.0
	# Po zásahu krátce blikne a cukne dozadu.
	var tint := Color.WHITE if hurt <= 0.0 else Color.WHITE.lerp(Color(2.4, 1.3, 1.2), clampf(hurt / 0.15, 0.0, 1.0))
	# Skokan se v půlce kroku odlepí od země, stín zůstane dole.
	var lift := Vector2(0, -maxf(wave, 0.0) * float(gait.get("hop", 0.0)))
	on.draw_set_transform(at - ahead * hurt * 18.0 + lift, angle + wave * float(gait["sway"]), Vector2(1.0 + stretch, 1.0 - stretch * 0.6))
	on.draw_texture_rect(frames[int(cycle * frames.size())], Rect2(-half, -half, half * 2.0, half * 2.0), false, tint)
	on.draw_set_transform(Vector2.ZERO)


## Pták: stín hluboko pod ním a mávání křídly.
static func _fly(on: CanvasItem, data: EnemyData, file: String, at: Vector2, angle: float, travelled: float, hurt: float) -> void:
	var frames := Art.strip(file + "_")
	var half := data.radius * SIZE / 2.0
	var box := Rect2(-half, -half, half * 2.0, half * 2.0)
	var cycle := fposmod(travelled / (20.0 + data.radius * 1.4), 1.0)
	var frame: Texture2D = frames[int(cycle * frames.size())]
	on.draw_set_transform(at + Vector2(14, 26), angle, Vector2(0.8, 0.8))
	on.draw_texture_rect(frame, box, false, Color(0, 0, 0, 0.28))
	var tint := Color.WHITE if hurt <= 0.0 else Color.WHITE.lerp(Color(2.4, 1.3, 1.2), clampf(hurt / 0.15, 0.0, 1.0))
	on.draw_set_transform(at - Vector2.from_angle(angle) * hurt * 18.0 + Vector2(0, sin(cycle * TAU) * 2.5), angle)
	on.draw_texture_rect(frame, box, false, tint)
	on.draw_set_transform(Vector2.ZERO)


## Velikost pruhu životů proti původní.
const BAR_SCALE := 0.85


## Pruh životů, jen u zraněných.
static func bar(on: CanvasItem, data: EnemyData, at: Vector2, left: float) -> void:
	if left >= 1.0:
		return
	# U obrů by pruh nad celým tělem byl moc vysoko a dlouhý.
	var reach := minf(data.radius, 46.0)
	var half := reach * BAR_SCALE
	var top := at + Vector2(-half, -reach * 1.45 - 6.0)
	Fx.box(on, Rect2(top, Vector2(half * 2.0, 4.0 * BAR_SCALE)), Color(0.2, 0, 0))
	Fx.box(on, Rect2(top, Vector2(half * 2.0 * maxf(left, 0.0), 4.0 * BAR_SCALE)), Color(0.2, 0.9, 0.2))
