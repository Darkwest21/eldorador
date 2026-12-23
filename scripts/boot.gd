extends Node
## Start hry. Když je stažená novější verze, načte ji místo té z instalace.
## Tenhle skript se aktualizací nemění, proto nesmí používat nic z ostatních skriptů.

const PACK := "user://aktualizace.pck"
const INFO := "user://aktualizace.cfg"


func _ready() -> void:
	if FileAccess.file_exists(PACK):
		_use_pack()
	get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")


func _use_pack() -> void:
	var info := ConfigFile.new()
	info.load(INFO)
	var build: int = info.get_value("pack", "build", 0)
	var tries: int = info.get_value("pack", "tries", 0)
	if build <= int(ProjectSettings.get_setting("application/config/build", 0)):
		DirAccess.remove_absolute(PACK)
		return
	if tries >= 2:
		# Verze se dvakrát nerozběhla: smazat a už ji nenabízet.
		DirAccess.remove_absolute(PACK)
		info.set_value("pack", "bad", build)
		info.set_value("pack", "tries", 0)
		info.save(INFO)
		return
	info.set_value("pack", "tries", tries + 1)
	info.save(INFO)
	ProjectSettings.load_resource_pack(PACK, true)
