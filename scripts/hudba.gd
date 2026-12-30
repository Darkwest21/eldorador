extends Node
## Hudba v boji: každá mapa má svou smyčku. Hraje jen, když je vidět bojiště.
## Soubory v hudba/ vyrábí nastroje/hudba.py, jména odpovídají mapám.

## Za jak dlouho se hudba ztiší nebo rozehraje.
const FADE := 0.8

var map: GameMap

var _player := AudioStreamPlayer.new()
var _track := ""
## Jak moc je zrovna slyšet (0 až 1), kvůli plynulému přechodu.
var _level := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_player)


func _process(delta: float) -> void:
	# Menu i osada bojiště schovávají.
	var want: String = map.id if map.visible and Settings.volume_music > 0 else ""
	var real := delta / maxf(Engine.time_scale, 0.01)
	if want != _track:
		_level = maxf(_level - real / FADE, 0.0)
		if _level <= 0.0:
			_start(want)
	else:
		_level = minf(_level + real / FADE, 1.0)
	if _track != "":
		_player.volume_db = linear_to_db(maxf(_level * Settings.volume_music / 100.0, 0.0001))


func _start(track: String) -> void:
	_track = track
	_player.stop()
	var path := "res://hudba/%s.ogg" % track
	if track == "" or not ResourceLoader.exists(path):
		return
	var stream: AudioStreamOggVorbis = load(path)
	stream.loop = true
	_player.stream = stream
	_player.volume_db = -80.0
	_player.play()
