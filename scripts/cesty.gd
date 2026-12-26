extends RefCounted
## Kudy se v osadě chodí: domy, ploty, kmeny a skály se obcházejí, na pole vede branka vepředu.
## Mřížka má krok půl pole a políčko 2c+1 leží přesně uprostřed pole c. Mezi věcmi na sousedních
## řadách polí tak vždycky zbývá volná ulička a nikdo se nemůže zavřít.

const STEP := 32.0

var _grid := AStarGrid2D.new()
## Políčka s plotem pole: projdou se (přelezením), ale cesta se jim vyhýbá.
var _fence := {}
const CLIMB_COST := 7.0


func _init(area: Rect2i) -> void:
	_grid.region = Rect2i(area.position * 2 + Vector2i.ONE, area.size * 2 - Vector2i.ONE)
	_grid.cell_size = Vector2(STEP, STEP)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()


func rebuild(things: Dictionary, buildings: Dictionary, sites: Dictionary) -> void:
	_grid.fill_solid_region(_grid.region, false)
	_grid.fill_weight_scale_region(_grid.region, 1.0)
	_fence.clear()
	var gates: Array[Vector2i] = []
	for cell: Vector2i in things:
		match things[cell]:
			"tree":
				_fill(cell, Rect2i(0, 0, 1, 1))
			"rock", "berry", "redrock", "ore", "cactus", "tar", "poison", "sandstone":
				_fill(cell, Rect2i(-1, 0, 3, 1))
			"mountain":
				_fill(cell, Rect2i(-2, -1, 5, 2))
			"water":
				_fill(cell, Rect2i(-1, -1, 3, 3))
	for cell: Vector2i in sites:
		_fill(cell, Rect2i(-2, -1, 5, 2))
	for cell: Vector2i in buildings:
		match buildings[cell]:
			"farm":
				var middle := cell * 2 + Vector2i.ONE
				for x in range(-3, 4):
					for y in range(-3, 2):
						if absi(x) == 3 or y == -3 or y == 1:
							_fence[middle + Vector2i(x, y)] = true
				gates.append(middle + Vector2i(0, 1))
			"townhall":
				_fill(cell, Rect2i(-3, -2, 7, 3))
			_:
				_fill(cell, Rect2i(-2, -1, 5, 2))
	for at in gates:
		_fence.erase(at)
	for at: Vector2i in _fence:
		if _grid.region.has_point(at):
			_grid.set_point_weight_scale(at, CLIMB_COST)


## Je na tom místě plot, přes který se leze?
func fence(at: Vector2) -> bool:
	return _fence.has(Vector2i((at / STEP).round()))


## Na která z míst se dá dojít od okraje osady. Skončí, jakmile najde všechna (pole čísel je rychlé i na telefonu).
func reached(places: Array) -> Array:
	var area := _grid.region
	var wide := area.size.x
	var total := wide * area.size.y
	# 0 = nezkoušené, 1 = už ve frontě, 2 = zeď.
	var seen := PackedByteArray()
	seen.resize(total)
	var queue := PackedInt32Array()
	queue.resize(total)
	var wanted := {}
	var spots := PackedInt32Array()
	for at: Vector2 in places:
		var cell: Vector2i = Vector2i((at / STEP).round()) - area.position
		var index: int = -1
		if Rect2i(Vector2i.ZERO, area.size).has_point(cell):
			index = cell.x + cell.y * wide
		spots.append(index)
		if index >= 0:
			wanted[index] = true
	var found := 0
	var tail := 0
	# Začíná se ze všech volných políček na kraji: samotný roh může být obrostlý lesem.
	for y in area.size.y:
		var edge_row := y == 0 or y == area.size.y - 1
		for x in (range(wide) if edge_row else [0, wide - 1]):
			if not _grid.is_point_solid(area.position + Vector2i(x, y)):
				var index: int = x + y * wide
				seen[index] = 1
				queue[tail] = index
				tail += 1
				if wanted.has(index):
					found += 1
	var head := 0
	while head < tail and found < wanted.size():
		var here: int = queue[head]
		head += 1
		var x: int = here % wide
		for near in [here - 1 if x > 0 else -1, here + 1 if x < wide - 1 else -1, here - wide, here + wide]:
			if near < 0 or near >= total or seen[near] != 0:
				continue
			if _grid.is_point_solid(area.position + Vector2i(near % wide, near / wide)):
				seen[near] = 2
				continue
			seen[near] = 1
			queue[tail] = near
			tail += 1
			if wanted.has(near):
				found += 1
	return Array(spots).map(func(index: int) -> bool: return index >= 0 and seen[index] == 1)


## rect = v políčkách mřížky kolem středu pole.
func _fill(cell: Vector2i, rect: Rect2i, wall: bool = true) -> void:
	_grid.fill_solid_region(Rect2i(cell * 2 + Vector2i.ONE + rect.position, rect.size), wall)


## Stojí na tom místě něco, čím se nedá projít?
func solid(at: Vector2) -> bool:
	return _wall(Vector2i((at / STEP).round())) or fence(at)


func _wall(cell: Vector2i) -> bool:
	return _grid.region.has_point(cell) and _grid.is_point_solid(cell)


## Dá se dojít rovně? Projde všechna políčka, přes která úsečka vede.
func clear(from: Vector2, to: Vector2) -> bool:
	var begin := from / STEP + Vector2(0.5, 0.5)
	var way := (to - from) / STEP
	var cell := Vector2i(begin.floor())
	var last := Vector2i((begin + way).floor())
	var step := Vector2i(way.sign())
	# Kolikátá část úsečky chybí k další svislé a vodorovné čáře mřížky.
	var next := Vector2(INF, INF)
	if step.x != 0:
		next.x = (cell.x + maxi(step.x, 0) - begin.x) / way.x
	if step.y != 0:
		next.y = (cell.y + maxi(step.y, 0) - begin.y) / way.y
	for i in absi(last.x - cell.x) + absi(last.y - cell.y) + 1:
		# Přes plot se nezkracuje, rozhodne hledání cesty (radši brankou).
		if _wall(cell) or _fence.has(cell):
			return false
		if next.x < next.y:
			next.x += 1.0 / absf(way.x)
			cell.x += step.x
		elif step.y != 0:
			next.y += 1.0 / absf(way.y)
			cell.y += step.y
	return true


## Body, přes které se jde. Když žádná cesta nevede, jde se rovně.
func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var straight := PackedVector2Array([to])
	if clear(from, to):
		return straight
	var steps := _grid.get_point_path(_open(from, to), _open(to, from))
	if steps.is_empty():
		return straight
	steps.append(to)
	# Cesta po mřížce je samý zub: vynechají se body, za které je vidět.
	var way := PackedVector2Array()
	var at := from
	var i := 0
	while i < steps.size():
		while i + 1 < steps.size() and clear(at, steps[i + 1]):
			i += 1
		at = steps[i]
		way.append(at)
		i += 1
	return way


## Nejbližší místo, kde nic nestojí.
func open_place(at: Vector2, other: Vector2) -> Vector2:
	return Vector2(_open(at, other)) * STEP if solid(at) else at


## Nejbližší volné políčko; ze stejně dobrých to blíž k druhému konci cesty.
func _open(at: Vector2, other: Vector2) -> Vector2i:
	var cell := Vector2i((at / STEP).round()).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)
	if not _grid.is_point_solid(cell) and not _fence.has(cell):
		return cell
	var best := cell
	var least := INF
	for y in range(-4, 5):
		for x in range(-4, 5):
			var near := cell + Vector2i(x, y)
			if not _grid.region.has_point(near) or _grid.is_point_solid(near) or _fence.has(near):
				continue
			var far := at.distance_to(Vector2(near) * STEP) + (Vector2(near) * STEP).distance_to(other)
			if far < least:
				least = far
				best = near
	return best
