extends RefCounted
## Nehybné pozadí jako jedna síť: telefon si ji nechá v grafice a kreslí ji jediným voláním.

const Art := preload("res://scripts/art.gd")

var _spots := PackedVector2Array()
var _uv := PackedVector2Array()
var _tint := PackedColorArray()
var _order := PackedInt32Array()


## Obrázek se středem v at; size = šířka a výška celé kresby.
func put(file: String, at: Vector2, size: Vector2, color: Color = Color.WHITE, mirror: bool = false) -> void:
	var spot: Array = Art.Listy.MAP[file]
	var scale := Vector2(size.x / spot[6], size.y / spot[7])
	var rect := Rect2(at - size / 2.0 + Vector2(spot[4], spot[5]) * scale, Vector2(spot[2], spot[3]) * scale)
	_quad(rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), Art.region(file), color, mirror)


func box(rect: Rect2, color: Color) -> void:
	_quad(rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y),
		Art.region("fx_px").grow(-4.0), color, false)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, region: Rect2, color: Color, mirror: bool) -> void:
	var first := _spots.size()
	var sheet := Vector2(Art.SHEET.get_size())
	var from := region.position / sheet
	var to := region.end / sheet
	if mirror:
		var x := from.x
		from.x = to.x
		to.x = x
	_spots.append_array(PackedVector2Array([a, b, c, d]))
	_uv.append_array(PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)]))
	_tint.append_array(PackedColorArray([color, color, color, color]))
	_order.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _spots
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_COLOR] = _tint
	arrays[Mesh.ARRAY_INDEX] = _order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
