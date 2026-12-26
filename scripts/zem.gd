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


## Souvislá plocha s měkkými fleky [střed, velikost, barva]. Barvy se spočítají předem do rohů čtverečků,
## takže fleky nestojí při kreslení nic. Průhledné vrstvy přes sebe by telefon brzdily.
func cover(rect: Rect2, base: Color, blots: Array, step: float = 32.0) -> void:
	var count := Vector2i((rect.size / step).ceil())
	var grid := rect.size / Vector2(count)
	var white := Art.region("fx_px").get_center() / Vector2(Art.SHEET.get_size())
	var first := _spots.size()
	var row := count.x + 1
	for y in count.y + 1:
		for x in row:
			_spots.append(rect.position + Vector2(x, y) * grid)
			_uv.append(white)
			_tint.append(base)
	for blot: Array in blots:
		var middle: Vector2 = blot[0]
		var half: Vector2 = blot[1] / 2.0
		var color: Color = blot[2]
		var from := Vector2i(((middle - half - rect.position) / grid).ceil()).clamp(Vector2i.ZERO, count)
		var to := Vector2i(((middle + half - rect.position) / grid).floor()).clamp(Vector2i.ZERO, count)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var i := first + y * row + x
				var far := ((_spots[i] - middle) / half).length()
				if far < 1.0:
					_tint[i] = _tint[i].lerp(Color(color, 1.0), color.a * _fade(far))
	for y in count.y:
		for x in count.x:
			var i := first + y * row + x
			_order.append_array(PackedInt32Array([i, i + 1, i + row + 1, i, i + row + 1, i + row]))


## Jak flek slábne od středu (0) k okraji (1), stejně jako kresba fx_soft.
func _fade(far: float) -> float:
	if far < 0.45:
		return lerpf(1.0, 0.72, far / 0.45)
	return lerpf(0.72, 0.2, (far - 0.45) / 0.35) if far < 0.8 else lerpf(0.2, 0.0, (far - 0.8) / 0.2)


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
	if _spots.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _spots
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_COLOR] = _tint
	arrays[Mesh.ARRAY_INDEX] = _order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
