extends RefCounted
## Jak vypadá jednotka: který snímek ukázat a kam se při ráně vychýlí. Společné pro bojiště i menu.

const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")
## Tihle po výstřelu zase pomalu nabíjejí, ostatní se napřáhnou až těsně před ranou.
const SLOW_LOAD := ["bow", "crossbow", "gastraphetes", "oxybeles", "balista"]
## Bodají, takže za zbraní není vidět oblouk.
const THRUST := ["spear", "dagger", "knight"]
const WINDUP := 0.24
const STRIKE := 0.3


class Look:
	var rest: Texture2D
	var loaded: Texture2D
	var thrown: Texture2D
	var shadow: Texture2D
	var thrown_shadow: Texture2D
	var back: Array
	var hit: Array
	var slow: bool
	var near: bool
	var slash: bool
	## Jak dlouho je po ráně vidět obrázek "_throw" a jak moc jednotka cukne.
	var after: float
	var kick: float


static var _looks: Dictionary = {}


static func look(data: UnitData) -> Look:
	var file := Art.file_of(data)
	if _looks.has(file):
		return _looks[file]
	var out := Look.new()
	out.rest = Art.named(file)
	out.loaded = Art.named(file + "_load")
	out.thrown = Art.named(file + "_throw")
	out.shadow = Art.named(file + "_shadow")
	out.thrown_shadow = Art.named(file + "_throw_shadow")
	out.back = Art.strip(file + "_a")
	out.hit = Art.strip(file + "_b")
	out.slow = file in SLOW_LOAD
	out.near = data.projectile_speed <= 0.0
	out.slash = out.near and not file in THRUST
	var heavy := data.splash >= 0.7 or data.smoke > 0.0
	out.after = 0.7 if heavy else 0.3
	out.kick = 9.0 if heavy else 4.0
	_looks[file] = out
	return out


## since = sekundy od poslední rány, left = sekundy do další, aims = má na koho mířit, loading = nabíjí (síť).
static func _frame(data: UnitData, of: Look, since: float, left: float, aims: bool, loading: bool) -> Texture2D:
	if loading and of.loaded != null:
		return of.loaded
	if of.slow:
		var done := since / data.cooldown
		return of.thrown if done < 0.28 else of.back[0] if done < 0.5 else of.back[1] if done < 0.72 else of.rest
	if not of.hit.is_empty() and since < STRIKE:
		return of.hit[mini(int(since / STRIKE * of.hit.size()), of.hit.size() - 1)]
	if of.thrown != null and since < of.after:
		return of.thrown
	if aims and not of.back.is_empty():
		if of.back.size() == 4:
			# Prak se před hodem roztočí.
			if left < 0.55:
				return of.back[int((0.55 - left) * 22.0) % 4]
		elif left < WINDUP:
			return of.back[clampi(int((1.0 - left / WINDUP) * of.back.size()), 0, of.back.size() - 1)]
	return of.rest


## Mění se teď na jednotce něco? (Jinak se nemusí kreslit znovu.)
static func moves(data: UnitData, since: float, left: float, aims: bool) -> bool:
	return since < 0.75 or (look(data).slow and since < data.cooldown) or (aims and left < 0.6)


## fresh = 1..0 krátce po postavení nebo vývoji (jednotka „vyskočí“).
static func draw(on: CanvasItem, data: UnitData, at: Vector2, angle: float, since: float, left: float, aims: bool,
		loading: bool = false, fresh: float = 0.0) -> void:
	var of := look(data)
	var ahead := Vector2.from_angle(angle)
	var push := 0.0
	if of.near:
		if since < STRIKE:
			# Výpad: čím delší dosah, tím dál jednotka vyrazí.
			var k := 1.0 - since / STRIKE
			push = clampf((data.attack_range * 64.0 - 70.0) * 0.6, 13.0, 55.0) * k
		elif aims and left < WINDUP:
			push = -6.0 * (1.0 - left / WINDUP)
	elif since < 0.26:
		var k := 1.0 - since / 0.26
		push = -of.kick * k * k
	var scale := Vector2.ONE * (1.0 + 0.28 * sin(PI * clampf(fresh, 0.0, 1.0)))
	var rect := Rect2(Vector2.ONE * -data.draw_size / 2.0, Vector2.ONE * data.draw_size)
	# Velké stroje mají zvlášť stín, posunutý pořád stejně bez ohledu na natočení.
	var shade := of.thrown_shadow if since < of.after and of.thrown_shadow != null else of.shadow
	if shade != null:
		on.draw_set_transform(at + Vector2(10, 14), angle, scale)
		on.draw_texture_rect(shade, rect, false)
		on.draw_set_transform(Vector2.ZERO)
	elif data.draw_size <= 84.0:
		on.draw_set_transform(at + Vector2(7, 11), 0.0, Vector2(1.0, 0.85))
		Fx.soft(on, Vector2.ZERO, 34.0, Color(0, 0, 0, 0.62))
		on.draw_set_transform(Vector2.ZERO)
	on.draw_set_transform(at + ahead * push, angle, scale)
	on.draw_texture_rect(_frame(data, of, since, left, aims, loading), rect, false)
	if of.slash and since < 0.17:
		var reach := 50.0
		on.draw_texture_rect(Art.named("fx_slash"), Rect2(4.0, -reach * 80.0 / 78.0, reach * 80.0 / 78.0, reach * 160.0 / 78.0), false,
			Color(1, 1, 1, 0.8 * (1.0 - since / 0.17)))
	on.draw_set_transform(Vector2.ZERO)
