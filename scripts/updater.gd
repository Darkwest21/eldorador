class_name Updater
extends Node
## Aktualizace uvnitř hry: jeden soubor v paměti appky, nová verze nahradí starou.
## Do Stažených se nic neukládá a nic se neinstaluje.

signal changed

const PACK := "user://aktualizace.pck"
const INFO := "user://aktualizace.cfg"
const TEMP := "user://aktualizace.tmp"
const DAY := 86400

var offer: Dictionary = {}
var message: String = ""
var busy: bool = false

var _http: HTTPRequest
var _url: String


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_url = ProjectSettings.get_setting("application/config/update_url", "")
	_http = HTTPRequest.new()
	_http.timeout = 30.0
	add_child(_http)
	DirAccess.remove_absolute(TEMP)
	# Hra se rozběhla, stažená verze je tedy v pořádku.
	get_tree().create_timer(3.0, true, false, true).timeout.connect(_confirm_running)
	var now := int(Time.get_unix_time_from_system())
	if is_supported() and Settings.auto_update and absi(now - Settings.last_check) > DAY:
		check()


## V prohlížeči se hra aktualizuje sama se stránkou.
func is_supported() -> bool:
	return _url != "" and not OS.has_feature("web")


func has_offer() -> bool:
	return not offer.is_empty()


func check() -> void:
	if busy:
		return
	_set_state(true, "Hledám novou verzi…")
	var body := await _fetch(_url + "/verze.json")
	var data: Variant = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	if not data is Dictionary or not data.has_all(["build", "name", "file", "sha256"]):
		_set_state(false, "Nepodařilo se zjistit novou verzi. Zkus to později.")
		return
	Settings.last_check = int(Time.get_unix_time_from_system())
	Settings.save_all()
	var info := ConfigFile.new()
	info.load(INFO)
	offer = {}
	if int(data["build"]) > Version.BUILD and int(data["build"]) != int(info.get_value("pack", "bad", 0)):
		offer = data
	_set_state(false, "" if has_offer() else "Máš nejnovější verzi.")


func install() -> void:
	if busy or not has_offer():
		return
	_set_state(true, "Aktualizuji…")
	var body := await _fetch(_url + "/" + str(offer["file"]).get_file())
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	if not body.is_empty():
		hasher.update(body)
	if hasher.finish().hex_encode() != offer["sha256"]:
		_set_state(false, "Aktualizace se nepovedla. Zkus to znovu.")
		return
	var file := FileAccess.open(TEMP, FileAccess.WRITE)
	if file == null or not file.store_buffer(body):
		_set_state(false, "V telefonu není místo na aktualizaci.")
		return
	file.close()
	var info := ConfigFile.new()
	info.load(INFO)
	info.set_value("pack", "build", int(offer["build"]))
	info.set_value("pack", "tries", 0)
	DirAccess.remove_absolute(PACK)
	info.save(INFO)
	DirAccess.rename_absolute(TEMP, PACK)
	_set_state(true, "Hotovo. Kdyby se hra sama neotevřela, spusť ji znovu.")
	await get_tree().create_timer(0.8, true, false, true).timeout
	OS.set_restart_on_exit(true)
	get_tree().quit()


func _fetch(url: String) -> PackedByteArray:
	if _http.request(url, ["Cache-Control: no-cache"]) != OK:
		return PackedByteArray()
	var result: Array = await _http.request_completed
	if result[0] != HTTPRequest.RESULT_SUCCESS or result[1] != 200:
		return PackedByteArray()
	return result[3]


func _confirm_running() -> void:
	var info := ConfigFile.new()
	if info.load(INFO) == OK and int(info.get_value("pack", "tries", 0)) > 0:
		info.set_value("pack", "tries", 0)
		info.save(INFO)


func _set_state(is_busy: bool, text: String) -> void:
	busy = is_busy
	message = text
	changed.emit()
