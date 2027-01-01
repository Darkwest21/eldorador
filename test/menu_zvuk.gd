extends SceneTree
## Zvuk menu: všechny soubory existují, druh se hned neopakuje, pořadí je ptáci, řeka, hudba.

const MenuZvuk := preload("res://scripts/menu_zvuk.gd")
const Settings := preload("res://scripts/settings.gd")


class FakeHud extends Node:
	var open := true
	func menu_open() -> bool:
		return open


var sound: Node
var hud: FakeHud
var frame := 0
var bad := 0


func _init() -> void:
	Settings.volume_game = 100
	Settings.volume_music = 15
	hud = FakeHud.new()
	sound = MenuZvuk.new()
	sound.hud = hud
	root.add_child(sound)


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("CHYBA: ", what)


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 2:
		for name: String in MenuZvuk.BIRDS:
			for v in MenuZvuk.VARIANTS:
				_check(load("res://zvuky/menu/%s%d.ogg" % [name, v]) != null, "chybí %s%d" % [name, v])
		var picks: Array = []
		var seen := {}
		for i in 5000:
			var one: String = sound.pick()
			_check(picks.size() < 2 or (one != picks[-1] and one != picks[-2]), "opakuje se " + one)
			picks.append(one)
			seen[one] = true
		_check(seen.size() >= 6, "málo druhů")
	_check(sound.get_children().filter(func(c: Node) -> bool: return c is AudioStreamPlayer).size() == 3, "jen řeka, hudba a jeden pták")
	# --fixed-fps 60: snímek je šedesátina vteřiny.
	if frame == 120:
		_check(not sound._river.playing and not sound._music.playing, "ve 2. s smí zpívat jen ptáci")
		_check(sound._voice.stream != null, "ptáci nezpívají")
	if frame == 360:
		_check(sound._river.playing and not sound._music.playing, "v 6. s má téct řeka bez hudby")
	if frame == 840:
		_check(sound._river.playing and sound._music.playing, "ve 14. s má hrát hudba")
		hud.open = false
	if frame == 845:
		_check(not sound._river.playing and not sound._music.playing, "po zavření menu je ticho")
		print("menu zvuk, chyb: ", bad)
		quit(1 if bad > 0 else 0)
	return false
