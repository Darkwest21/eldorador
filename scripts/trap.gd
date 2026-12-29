class_name Trap
extends Node2D
## Past na jedné dlaždici údolí. Použitím se neničí.

const Zvuk := preload("res://scripts/zvuk.gd")
const Art := preload("res://scripts/art.gd")
const Castice := preload("res://scripts/castice.gd")
const Vylepseni := preload("res://scripts/vylepseni.gd")
const SNAP := 0.25

var data: TrapData
## 1..0 po sepnutí nebo položení, past poskočí.
var _snap: float = 0.0


func setup(trap_data: TrapData) -> void:
	data = trap_data


const MAX_LEVEL := 3
## Barva bahna podle stupně: čím tmavší, tím silnější.
const MUD_SHADE: Array[Color] = [Color(1.45, 1.4, 1.3), Color.WHITE, Color(0.58, 0.52, 0.48)]

var level := 1
## Kolik masa do pasti opravdu šlo. 0 = dopočítat (starší uložená hra).
var paid := 0


## Základní cena a vylepšení, která past teď má.
func _spent() -> int:
	var sum := data.cost
	for i in level - 1:
		sum += data.upgrade_costs[i]
	return sum


func sell_price() -> int:
	return Unit.nice_price((paid if paid > 0 else _spent()) * 7 / 10)


## 15 % ze všeho, co do pasti šlo (zaokrouhleno nahoru).
func move_price() -> int:
	return ((paid if paid > 0 else _spent()) * 15 + 99) / 100


## Velké vylepšení pasti: stupně i vývoj, kam až to za "budget" dojde.
func plan(budget: int, wave: int) -> Dictionary:
	var kind := data
	var grade := level
	var moves: Array[bool] = []
	var sum := 0
	while true:
		var next := kind.evolves_to as TrapData
		var up := grade <= kind.upgrade_costs.size() and grade < MAX_LEVEL
		var price := 0
		if up:
			price = kind.upgrade_costs[grade - 1]
		elif next != null and (wave >= kind.evolve_wave or Settings.test_mode):
			price = kind.evolve_cost
		else:
			break
		if sum + price > budget and not Settings.test_mode:
			break
		sum += price
		moves.append(not up)
		if up:
			grade += 1
		else:
			kind = next
			grade = 1
	return {"moves": moves, "price": sum, "data": kind, "level": grade, "stars": 0}


func can_upgrade() -> bool:
	return level <= data.upgrade_costs.size() and level < MAX_LEVEL


func upgrade_price() -> int:
	return data.upgrade_costs[level - 1]


func upgrade() -> void:
	if not can_upgrade():
		return
	paid = (paid if paid > 0 else _spent()) + upgrade_price()
	level += 1
	_snap = 1.0
	Castice.in_battle("dust", position, 1.4)
	queue_redraw()


## Vyvinout jde (jako jednotku) až po plném vylepšení.
func can_evolve(wave: int) -> bool:
	return data.evolves_to != null and ((wave >= data.evolve_wave and not can_upgrade()) or Settings.test_mode)


## free = vývoj celé řady, ten se platí zvlášť.
func evolve(free: bool = false) -> void:
	paid = (paid if paid > 0 else _spent()) + (0 if free else data.evolve_cost)
	data = data.evolves_to
	level = 1
	_snap = 1.0
	Castice.in_battle("dust", position, 1.4)
	queue_redraw()


## O kolik zpomaluje na svém stupni.
func strength() -> float:
	return data.slows[level - 1] if data.slow > 0.0 else 0.0


func _enter_tree() -> void:
	if data != null and data.slow > 0.0:
		Enemy.muds.append(self)


func _exit_tree() -> void:
	Enemy.muds.erase(self)


func drop_in() -> void:
	_snap = 1.0
	Castice.in_battle("dust", position)


func affect(enemy: Enemy) -> void:
	_snap = 1.0
	if data.slow > 0.0:
		Castice.in_battle("splash", position, 1.2)
		Zvuk.play("mud")
	if not data.share.is_empty():
		Castice.in_battle("chips", position, 0.8)
		Zvuk.play("stake")
		var left := enemy.max_hp * data.most - enemy.trap_taken
		# Podíl ze zbývajícího života: další kůl ubere vždy méně a sám nikdy nezabije.
		var hit := minf(enemy.hp * data.share[level - 1], left)
		if hit <= 0.0:
			return
		enemy.trap_taken += hit
		if Vylepseni.done.has("poison"):
			var sting := minf(hit * 0.75, left - hit)
			if sting > 0.0:
				enemy.trap_taken += sting
				enemy.afflict("poison", sting, 4.0)
		enemy.take_damage(hit / (1.0 - enemy.data.armor))


func _process(delta: float) -> void:
	if _snap > 0.0:
		_snap = maxf(_snap - delta / SNAP, 0.0)
		queue_redraw()


func _draw() -> void:
	var half := 32.0 * (1.0 + 0.16 * sin(PI * _snap))
	var picture: Texture2D = Art.of(data)
	var shade := Color.WHITE
	if data.slow > 0.0:
		shade = MUD_SHADE[level - 1]
	elif level > 1:
		# Vyšší stupeň: víc detailů a krve.
		picture = Art.named("%s_%d" % [Art.file_of(data), level])
	draw_texture_rect(picture, Rect2(-half, -half, half * 2.0, half * 2.0), false, shade)
	if not data.share.is_empty() and Vylepseni.done.has("poison"):
		for at: Vector2 in [Vector2(-12, -10), Vector2(2, -16), Vector2(14, -6)]:
			draw_circle(at, 3.5, Color(0.72, 0.23, 0.85))
