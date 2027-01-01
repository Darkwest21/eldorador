class_name Settings
## Nastavení uložené v zařízení.

const FILE := "user://nastaveni.cfg"

## Jen v paměti: po "Nová hra" nebo "Hrát znovu" jít rovnou do hry, ne do menu.
static var skip_menu: bool = false
## Jen v paměti: po přepnutí testovacího režimu pokračovat ve hře, ne v menu.
static var resume: bool = false
## Jen v paměti: kam se po přepnutí testovacího režimu vrátit (osada, nebo boj).
static var village: bool = false
## Jen v paměti: po "Obrana od začátku" nabídnout výběr mapy.
static var offer_maps: bool = false
## Vše odemčené a jídla dost. Taková hra se neukládá, opravdová zůstane.
static var test_mode: bool = false
## Jen v paměti: co si hráč vybral pro novou hru ("" / 0 = náhodně).
static var new_biome: String = ""
static var new_seed: int = 0
static var new_difficulty: String = "stredni"
const SPEEDS: Array[float] = [0.5, 0.75, 1.0, 1.5, 2.0, 3.0]
static var speed: float = 1.0
static var show_ranges: bool = false
static var auto_update: bool = true
static var last_check: int = 0
## Hlasitost zvuků hry a hudby v procentech.
static var volume_game: int = 100
static var volume_music: int = 15
## Grafika: nejvýš tolik snímků za sekundu (0 = bez omezení) a úsporné kreslení v nižším rozlišení.
static var fps_limit: int = 60
static var light_picture: bool = true
## Co už hráč potkal (pro encyklopedii), napříč hrami.
static var known: Array = []
## Na které mapě se brání.
static var battle_map: String = "udoli"
## Jen v paměti: hráč právě přepnul mapu, boj začne znovu (osada zůstane).
static var switch_map: String = ""
## Nejvyšší vlna, kam se hráč kdy dostal (odemyká mapy).
static var best_wave: int = 0
## Nejvyšší dosažená vlna na každé mapě.
static var records: Dictionary = {}
## Dohrané mapy (otevírají další).
static var won: Array = []
## Vysvětlení hvězdy už hráč viděl.
static var seen_star: bool = false
## Tipy pro nováčky (výchozí vypnuto) a které herní už hráč viděl.
static var tips: bool = false
static var seen_tips: Array = []


static func load_all() -> void:
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	speed = float(file.get_value("hra", "speed", 1.0))
	if not speed in SPEEDS:
		speed = 1.0
	show_ranges = file.get_value("hra", "show_ranges", false)
	test_mode = file.get_value("hra", "test_mode", false)
	auto_update = file.get_value("hra", "auto_update", true)
	last_check = file.get_value("hra", "last_check", 0)
	# Kdo měl dřív zvuky vypnuté, má dál ticho.
	var muted: bool = not file.get_value("hra", "sound", true)
	volume_game = clampi(int(file.get_value("zvuk", "game", 0 if muted else 100)), 0, 100)
	volume_music = clampi(int(file.get_value("zvuk", "music", 0 if muted else 15)), 0, 100)
	# Starý výchozí stupeň 30 % se jednou ztiší na nový. Kdo si pak 30 nastaví sám, tomu zůstane.
	if not file.get_value("zvuk", "music_15", false) and volume_music == 30:
		volume_music = 15
	fps_limit = int(file.get_value("grafika", "fps_limit", 60))
	light_picture = bool(file.get_value("grafika", "light_picture", true))
	known = file.get_value("hra", "known", [])
	battle_map = str(file.get_value("hra", "battle_map", "udoli"))
	best_wave = int(file.get_value("hra", "best_wave", 0))
	records = file.get_value("hra", "records", {})
	won = file.get_value("hra", "won", [])
	seen_star = bool(file.get_value("hra", "seen_star", false))
	tips = bool(file.get_value("hra", "tips", false))
	seen_tips = file.get_value("hra", "seen_tips", [])


static func save_all() -> void:
	var file := ConfigFile.new()
	file.set_value("hra", "speed", speed)
	file.set_value("hra", "show_ranges", show_ranges)
	file.set_value("hra", "test_mode", test_mode)
	file.set_value("hra", "auto_update", auto_update)
	file.set_value("hra", "last_check", last_check)
	file.set_value("zvuk", "game", volume_game)
	file.set_value("zvuk", "music", volume_music)
	file.set_value("zvuk", "music_15", true)
	file.set_value("grafika", "fps_limit", fps_limit)
	file.set_value("grafika", "light_picture", light_picture)
	file.set_value("hra", "known", known)
	file.set_value("hra", "battle_map", battle_map)
	file.set_value("hra", "best_wave", best_wave)
	file.set_value("hra", "records", records)
	file.set_value("hra", "won", won)
	file.set_value("hra", "seen_star", seen_star)
	file.set_value("hra", "tips", tips)
	file.set_value("hra", "seen_tips", seen_tips)
	file.save(FILE)


## Úsporný obraz se kreslí v 1280×720 a zvětší: telefon má zhruba o polovinu méně práce.
static func apply_graphics(window: Window) -> void:
	Engine.max_fps = fps_limit
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if light_picture else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
