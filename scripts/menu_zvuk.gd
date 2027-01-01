extends Node
## Zvuk hlavního menu: hned zpívají ptáci, pak se přidá řeka a nakonec hudba.
## Soubory vyrábí nastroje/hudba_menu.py. Ptáci a řeka patří ke zvukům hry, hudba k hudbě.

const BIRDS: Array[String] = ["sykora", "vrabec", "skrivan", "kos", "kukacka", "hrdlicka", "slavik", "datel"]
const VARIANTS := 3
const RIVER_AT := 3.5
const MUSIC_AT := 9.0
const FADE := 3.0

## Říká, jestli je menu otevřené.
var hud: Node

var _t := 0.0
var _open := false
var _wait := 0.0
## Dva poslední druhy, ty se hned neopakují.
var _last: Array[String] = []
## Vlastní náhoda, ať zpěv nemění průběh hry.
var _rng := RandomNumberGenerator.new()
var _river := AudioStreamPlayer.new()
var _music := AudioStreamPlayer.new()
## Zpívá vždy jen jeden pták.
var _voice := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_river.stream = _looped("res://zvuky/menu/reka.ogg")
	_music.stream = _looped("res://hudba/menu.ogg")
	add_child(_river)
	add_child(_music)
	add_child(_voice)


static func _looped(path: String) -> AudioStreamOggVorbis:
	var stream: AudioStreamOggVorbis = load(path)
	stream.loop = true
	return stream


## Další druh: nikdy žádný ze dvou posledních.
func pick() -> String:
	var choice: String = BIRDS[_rng.randi() % BIRDS.size()]
	while choice in _last:
		choice = BIRDS[_rng.randi() % BIRDS.size()]
	_last.append(choice)
	if _last.size() > 2:
		_last.pop_front()
	return choice


func _process(delta: float) -> void:
	var open: bool = hud.menu_open()
	if open != _open:
		_open = open
		_t = 0.0
		_wait = 0.2
		if not open:
			_river.stop()
			_music.stop()
			_voice.stop()
	if not open:
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	_t += real
	var game := Settings.volume_game / 100.0
	_fade(_river, clampf((_t - RIVER_AT) / FADE, 0.0, 1.0), game * db_to_linear(-4.0 if _t < MUSIC_AT else -10.0))
	_fade(_music, clampf((_t - MUSIC_AT) / FADE, 0.0, 1.0), Settings.volume_music / 100.0)
	# Pauza se počítá až po dozpívání, takže se ptáci nikdy nepřekrývají.
	if _voice.playing or game <= 0.0:
		return
	_wait -= real
	if _wait <= 0.0:
		_sing(game)


## Hlasitost se mění plynule, ztišený zdroj se zastaví.
func _fade(player: AudioStreamPlayer, level: float, volume: float) -> void:
	if level * volume <= 0.0:
		player.stop()
		return
	var target := linear_to_db(level * volume)
	if not player.playing:
		player.volume_db = target
		player.play()
	player.volume_db = move_toward(player.volume_db, target, 0.5)


func _sing(game: float) -> void:
	# Než nastoupí hudba, ozývají se častěji a hlasitěji, potom jen občas.
	var early := _t < MUSIC_AT
	_wait = _rng.randf_range(1.5, 2.5) if early else _rng.randf_range(7.0, 12.0)
	_voice.stream = load("res://zvuky/menu/%s%d.ogg" % [pick(), _rng.randi() % VARIANTS])
	_voice.volume_db = linear_to_db(game) + _rng.randf_range(-5.0, 0.0) - (8.0 if early else 14.0)
	_voice.pitch_scale = _rng.randf_range(0.92, 1.08)
	_voice.play()
