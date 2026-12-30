extends Node2D
## Co po zvláštní střele zůstane ležet na cestě: mršina (zpomaluje a tráví) nebo balvan (zatarasí).

const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")
const Castice := preload("res://scripts/castice.gd")
const Zvuk := preload("res://scripts/zvuk.gd")
const Schopnost := preload("res://scripts/schopnost.gd")
## Jak daleko od středu mršina působí.
const REACH := 46.0

var kind := "carcass"
## Zranění jednotky, která to vystřelila (pro jed).
var power := 0.0

var _age := 0.0
var _tick := 0.0
var _turn := randf() * TAU


func _ready() -> void:
	if kind == "rock":
		# Balvan je vidět i vedle velkých strojů; zvířata stojí před ním.
		z_index = 1
		Enemy.stones.append(self)
		# Kdo stojí tam, kam dopadl, odskočí před něj.
		for enemy: Enemy in Enemy.all.duplicate():
			enemy.clear_of(position)
		Castice.in_battle("boulder", position, 46.0)
		Zvuk.play("boom", -4.0)
	else:
		Castice.in_battle("blood", position, 0.8)
		Castice.in_battle("dust", position, 1.4)
		Zvuk.play("die")


func _exit_tree() -> void:
	Enemy.stones.erase(self)


func _time() -> float:
	return Schopnost.BOULDER_TIME if kind == "rock" else Schopnost.CARCASS_TIME


func _process(delta: float) -> void:
	_age += delta
	if _age >= _time():
		if kind == "rock":
			Castice.in_battle("boulder", position, 34.0)
			Zvuk.play("fall", -6.0)
		else:
			Castice.in_battle("dust", position, 1.2)
		queue_free()
		return
	if kind == "carcass":
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.2
			for enemy: Enemy in Enemy.all.duplicate():
				if enemy.alive and not enemy.data.flying and not enemy.airborne and enemy.position.distance_to(position) <= REACH:
					enemy.sicken(Schopnost.CARCASS_SLOW, 0.5, power * Schopnost.CARCASS_POISON)
	queue_redraw()


func _draw() -> void:
	var fade := clampf((_time() - _age) / 0.6, 0.0, 1.0)
	var land := 1.0 + 0.35 * maxf(1.0 - _age / 0.18, 0.0)
	if kind == "rock":
		# V poslední sekundě praská a třese se.
		var left := _time() - _age
		var shake := sin(_age * 60.0) * 1.5 if left < 1.0 else 0.0
		Fx.soft(self, Vector2(4, 12), 34.0, Color(0, 0, 0, 0.45))
		var size := 76.0 * land
		draw_texture_rect(Art.named("kamen_lezici"), Rect2(Vector2(shake, -4) - Vector2.ONE * size / 2.0, Vector2.ONE * size), false)
		if left < 1.4:
			var grow := clampf((1.4 - left) / 1.0, 0.0, 1.0)
			var dark := Color(0.16, 0.14, 0.12)
			for crack: Array in [[Vector2(0, -10), Vector2(-5, -1), Vector2(2, 7), Vector2(-2, 17)], [Vector2(2, 7), Vector2(11, 11), Vector2(16, 17)],
					[Vector2(-5, -1), Vector2(-12, 2), Vector2(-15, 10)]]:
				var width := 2.6 if crack.size() == 4 else 1.8
				for i in roundi((crack.size() - 1) * grow):
					var from: Vector2 = crack[i] + Vector2(shake, -4)
					var to: Vector2 = crack[i + 1] + Vector2(shake, -4)
					draw_line(from + Vector2(1.1, 0.6), to + Vector2(1.1, 0.6), Color(0.9, 0.9, 0.86, 0.5), 1.0, true)
					draw_line(from, to, dark, width - i * 0.6, true)
		return
	Fx.soft(self, Vector2.ZERO, 40.0, Color(0.36, 0.42, 0.08, 0.45 * fade))
	draw_set_transform(Vector2.ZERO, _turn, Vector2.ONE * land)
	draw_texture_rect(Art.named("boar_dead"), Rect2(-34, -34, 68, 68), false, Color(0.78, 0.86, 0.6, fade))
	draw_set_transform(Vector2.ZERO)
	# Zelený smrad stoupá a krouží mouchy.
	for i in 4:
		var t := fposmod(_age * 0.7 + i * 0.25, 1.0)
		Fx.soft(self, Vector2((i - 1.5) * 13.0 + sin(t * 6.0 + i) * 4.0, -t * 30.0), 5.0 + t * 9.0, Color(0.5, 0.68, 0.18, 0.7 * (1.0 - t) * fade))
	var fly := Art.named("fx_fly")
	for i in 4:
		var a := _age * (5.0 + i * 0.7) + i * 1.7
		draw_texture_rect(fly, Rect2(Vector2(cos(a) * 26.0, sin(a * 1.4) * 17.0 - 8.0) - Vector2(5, 4), Vector2(10, 8)), false, Color(1, 1, 1, fade))
