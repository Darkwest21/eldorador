extends Node
## Zvuky hry. Soubory vyrábí nastroje/zvuky.py. Volá se přes Zvuk.play("jméno").

## Stejný zvuk nejdřív za tolik milisekund, ať se hromada jednotek neslije v rámus.
const GAP := {"hit": 70, "throw": 90, "bow": 80, "thud": 90, "blade": 90, "wolf": 140, "boar": 180,
	"bear": 300, "hippo": 350, "mammoth": 500, "stake": 200, "mud": 250, "saw": 420, "chop": 120,
	"hammer": 110, "rustle": 220, "apple": 180, "pig": 2500, "chicken": 2500, "cow": 4500, "food": 250,
	"wood": 300, "rip": 160, "growl": 900, "alarm": 300, "tap": 40,
	"wind": 2500, "splash": 150, "sling": 90, "atlatl": 90, "crossbow": 80, "gastra": 90, "oxy": 90, "ballista": 110, "knock_stone": 60, "knock_ore": 60, "roar": 700, "die": 130, "bones": 280, "hiss": 900, "neigh": 900, "bellow": 900, "swipe": 250}
const NAMES := ["rip", "growl", "smash", "throw", "bow", "thud", "blade", "catapult", "boom", "net", "musket", "cannon",
	"rocket", "pop", "hit", "splat", "wolf", "boar", "bear", "hippo", "mammoth", "alarm", "horn",
	"lose", "mud", "stake", "chop", "saw", "hammer", "hammer2", "fall", "log", "rustle", "apple", "pig",
	"chicken", "cow", "food", "wood", "done", "newcomer", "bird1", "bird2", "tap", "build", "upgrade", "knap", "made", "roar", "hiss", "neigh", "bellow", "swipe", "die", "place_stake", "place_mud", "bones", "trumpet", "wind", "snap", "splash", "sling", "atlatl", "crossbow", "gastra", "oxy", "ballista",
	"leap", "plunge", "monkey", "knock_stone", "knock_ore"]
const VOICES := 12

static var node: Node
## Kolikrát který zvuk zazněl (pro testy).
static var played: Dictionary = {}

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _last: Dictionary = {}
## Vlastní náhoda: hlasitost a výška nesmí měnit průběh hry.
var _rng := RandomNumberGenerator.new()


static func play(sound: String, volume: float = 0.0, tune: float = 1.0) -> void:
	if is_instance_valid(node):
		node._play(sound, volume, tune)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound: String in NAMES:
		_streams[sound] = load("res://zvuky/%s.wav" % sound)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	node = self


func _exit_tree() -> void:
	if node == self:
		node = null


func _play(sound: String, volume: float, tune: float = 1.0) -> void:
	if Settings.volume_game <= 0 or not _streams.has(sound):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(sound, -100000)) < int(GAP.get(sound, 60)):
		return
	for voice in _voices:
		if voice.playing:
			continue
		_last[sound] = now
		played[sound] = int(played.get(sound, 0)) + 1
		# Kladivo má dva zvuky, ať to nezní pořád stejně.
		voice.stream = _streams["hammer2" if sound == "hammer" and _rng.randf() < 0.5 else sound]
		voice.volume_db = volume + linear_to_db(Settings.volume_game / 100.0)
		voice.pitch_scale = _rng.randf_range(0.93, 1.07) * tune
		voice.play()
		return
