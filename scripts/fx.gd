extends RefCounted
## Kolečka, čáry a obdélníky z téhož listu jako obrázky, takže nepřeruší kreslení v jedné dávce.
## draw_circle() a draw_arc() by při každém snímku vyráběly nový tvar pro grafiku, a to mobil brzdí.

const Art := preload("res://scripts/art.gd")

static var _px := Art.region("fx_px").grow(-4.0)
static var _dot := Art.region("fx_dot")
static var _soft := Art.region("fx_soft")
static var _ring := Art.region("fx_ring")
static var _quarter := Art.region("fx_quarter")


static func dot(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	on.draw_texture_rect_region(Art.SHEET, Rect2(at.x - radius, at.y - radius, radius * 2.0, radius * 2.0), _dot, color)


## Kolečko s měkkým okrajem: stíny, prach, záře.
static func soft(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	on.draw_texture_rect_region(Art.SHEET, Rect2(at.x - radius, at.y - radius, radius * 2.0, radius * 2.0), _soft, color)


static func ring(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	on.draw_texture_rect_region(Art.SHEET, Rect2(at.x - radius, at.y - radius, radius * 2.0, radius * 2.0), _ring, color)


## Velký kruh s tenkou čarou, složený ze čtyř zrcadlených čtvrtin.
static func circle(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	for side: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		on.draw_set_transform(at, 0.0, side)
		on.draw_texture_rect_region(Art.SHEET, Rect2(0, 0, radius, radius), _quarter, color)
	on.draw_set_transform(Vector2.ZERO)


static func box(on: CanvasItem, rect: Rect2, color: Color) -> void:
	on.draw_texture_rect_region(Art.SHEET, rect, _px, color)


## Obrys obdélníku.
static func frame(on: CanvasItem, rect: Rect2, color: Color, width: float) -> void:
	box(on, Rect2(rect.position, Vector2(rect.size.x, width)), color)
	box(on, Rect2(rect.position.x, rect.end.y - width, rect.size.x, width), color)
	box(on, Rect2(rect.position.x, rect.position.y + width, width, rect.size.y - width * 2.0), color)
	box(on, Rect2(rect.end.x - width, rect.position.y + width, width, rect.size.y - width * 2.0), color)


## Úsečka. base = kam je zrovna posunuté kreslení (vrátí se zpátky).
static func line(on: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float, base: Transform2D = Transform2D.IDENTITY) -> void:
	var along := to - from
	on.draw_set_transform_matrix(base * Transform2D(along.angle(), from))
	on.draw_texture_rect_region(Art.SHEET, Rect2(0.0, -width / 2.0, along.length(), width), _px, color)
	on.draw_set_transform_matrix(base)
