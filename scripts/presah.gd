extends Texture2D
## Kresba, která přesahuje svůj rámeček (koruna, sekera nad hlavou, parohy).
## AtlasTexture by přesah uřízla, tahle ho nakreslí celý.

var sheet: Texture2D
## Kde leží na listu.
var region: Rect2
## O kolik je ořez posunutý proti levému hornímu rohu rámečku (i záporně).
var offset: Vector2
## Velikost rámečku, do kterého se kresba umisťuje.
var frame: Vector2


func _get_width() -> int:
	return int(frame.x)


func _get_height() -> int:
	return int(frame.y)


func _has_alpha() -> bool:
	return true


func _draw(to: RID, pos: Vector2, modulate: Color, transpose: bool) -> void:
	_draw_rect(to, Rect2(pos, frame), false, modulate, transpose)


func _draw_rect(to: RID, rect: Rect2, _tile: bool, modulate: Color, transpose: bool) -> void:
	var scale := rect.size.abs() / frame
	var at := rect.position + offset * scale
	var size := region.size * scale
	# Záporná šířka kresbu zrcadlí.
	if rect.size.x < 0.0:
		at.x = rect.position.x + (frame.x - offset.x - region.size.x) * scale.x
		size.x = -size.x
	RenderingServer.canvas_item_add_texture_rect_region(to, Rect2(at, size), sheet.get_rid(), region, modulate, transpose)


func _draw_rect_region(to: RID, rect: Rect2, src: Rect2, modulate: Color, transpose: bool, _clip: bool) -> void:
	_draw_rect(to, Rect2(rect.position - src.position * rect.size / src.size, frame * rect.size / src.size), false, modulate, transpose)


func _get_image() -> Image:
	var whole := Image.create(int(frame.x), int(frame.y), false, Image.FORMAT_RGBA8)
	var part := sheet.get_image()
	if part.is_compressed():
		part.decompress()
	part.convert(Image.FORMAT_RGBA8)
	whole.blit_rect(part, region, Vector2i(offset))
	return whole
