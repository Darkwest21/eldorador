extends ColorRect
## Poznámky k verzím a hlášení chyby. Hlášení se jen zkopíruje do schránky,
## hráč ho pošle ručně. Nikam se samo neodesílá.

const Novinky := preload("res://scripts/novinky.gd")
const Zaznam := preload("res://scripts/zaznam.gd")
const GOLD := Color(0.92, 0.75, 0.39)
const CREAM := Color(0.953, 0.933, 0.894)


## Zapamatuje si poslední chyby hry, ať jdou přiložit k hlášení.
class Catcher extends Logger:
	var lines: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		var text := "%s:%d %s: %s" % [file.get_file(), line, function, rationale if rationale != "" else code]
		if lines.is_empty() or lines[lines.size() - 1] != text:
			lines.append(text)
			if lines.size() > 12:
				lines.remove_at(0)
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


static var _catcher: Catcher

## Stopa na disku: přežije i vypnutí zaseknuté hry, takže ji hlášení přiloží po novém spuštění.
const TRAIL := "user://stopa.json"
static var _trail: Array = []
static var _clean := false
static var _previous: Dictionary = {}
static var _saved_errors := ""


static func note(text: String) -> void:
	if text == "":
		return
	_trail.append("%s %s" % [Time.get_time_string_from_system(), text])
	if _trail.size() > 30:
		_trail.remove_at(0)
	_store()


## clean = hra odešla do pozadí nebo se zavřela normálně.
static func mark(clean: bool) -> void:
	_clean = clean
	_store()


## Volá se každý snímek: nově zachycenou chybu hned uloží.
static func flush() -> void:
	if _catcher != null and not _catcher.lines.is_empty() and _catcher.lines[_catcher.lines.size() - 1] != _saved_errors:
		_saved_errors = _catcher.lines[_catcher.lines.size() - 1]
		_store()


static func _store() -> void:
	var file := FileAccess.open(TRAIL, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"clean": _clean, "trail": _trail, "errors": Array(_catcher.lines) if _catcher != null else []}))

## Vrací popis stavu hry (nastaví main.gd).
var state: Callable

var _title: Label
var _notes: ScrollContainer
var _form: Control
var _text: TextEdit
var _said: Label
var _games: Button
var _count := 0
var _preview: Label
var _scroll: ScrollContainer


static func listen() -> void:
	if _catcher == null:
		_catcher = Catcher.new()
		OS.add_logger(_catcher)
		if FileAccess.file_exists(TRAIL):
			var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(TRAIL))
			if old is Dictionary:
				_previous = old
		_store()


func _init() -> void:
	color = Color(0.11, 0.129, 0.118)
	size = Vector2(1280, 720)
	visible = false


func open(report: bool, paint: Callable) -> void:
	if _title == null:
		_build(paint)
	_title.text = "Nahlásit chybu" if report else "Poznámky k verzím"
	_notes.visible = not report
	_notes.scroll_vertical = 0
	_form.visible = report
	_said.text = ""
	if report:
		_count = Zaznam.fresh()
		_games.queue_redraw()
		_preview.text = report_text()
		_scroll.scroll_vertical = 0
	visible = true


## Záznamy jako jeden soubor do Stažených. Vrací jeho jméno, "" = nepovedlo se.
func _save_games(text: String) -> String:
	var stamp := Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-")
	var file_name := "vezar-hry-%s.zip" % stamp
	var android := Engine.has_singleton("AndroidRuntime")
	# Na telefonu se nejdřív zabalí k sobě a do Stažených se předá přes systém.
	var path := "user://hry.zip" if android else OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS).path_join(file_name)
	# Zabalené: je to malé a Claude to zpracuje skriptem, aniž by to celé četl.
	var zip := ZIPPacker.new()
	if zip.open(path) != OK:
		return ""
	var failed := zip.start_file("hry.txt") != OK or zip.write_file(text.to_utf8_buffer()) != OK
	zip.close_file()
	zip.close()
	if failed or not FileAccess.file_exists(path):
		return ""
	if android and not _to_downloads(file_name, FileAccess.get_file_as_bytes(path)):
		return ""
	return file_name


## Android dovolí zapsat do Stažených jen přes svůj seznam médií (MediaStore).
func _to_downloads(file_name: String, bytes: PackedByteArray) -> bool:
	var activity: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity == null:
		return false
	var resolver: Variant = activity.getContentResolver()
	var values: Variant = JavaClassWrapper.wrap("android.content.ContentValues").ContentValues()
	values.put("_display_name", file_name)
	values.put("mime_type", "application/zip")
	var folder: Variant = JavaClassWrapper.wrap("android.net.Uri").parse("content://media/external/downloads")
	var uri: Variant = resolver.insert(folder, values)
	if uri == null or JavaClassWrapper.get_exception() != null:
		return false
	var stream: Variant = resolver.openOutputStream(uri)
	if stream == null:
		return false
	stream.write(bytes)
	var written := JavaClassWrapper.get_exception() == null
	stream.close()
	return written


func _build(paint: Callable) -> void:
	_title = _label(self, 34, GOLD)
	_title.position = Vector2(40, 26)
	var close := _button(self, "Zpět", Vector2(1040, 18), Vector2(200, 62))
	paint.call(close, true)
	close.pressed.connect(func() -> void: visible = false)

	_notes = ScrollContainer.new()
	_notes.position = Vector2(40, 100)
	_notes.size = Vector2(1200, 600)
	_notes.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_notes)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	_notes.add_child(list)
	for item: Array in Novinky.LIST:
		var head := _label(list, 28, GOLD)
		head.text = "Verze %d" % item[0]
		var body := _label(list, 22, CREAM)
		body.text = str(item[1]) + "\n"
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = 1180

	_form = Control.new()
	add_child(_form)
	var ask := _label(_form, 24, CREAM)
	ask.text = "Napiš stručně, co se stalo (nemusíš):"
	ask.position = Vector2(40, 96)
	_text = TextEdit.new()
	_text.position = Vector2(40, 136)
	_text.size = Vector2(1200, 190)
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.add_theme_font_size_override("font_size", 24)
	_form.add_child(_text)
	# Tlačítko je nahoře pod polem, ať ho nezakryje klávesnice.
	var copy := _button(_form, "Zkopírovat hlášení", Vector2(40, 342), Vector2(420, 70))
	paint.call(copy, true)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(report_text())
		DisplayServer.virtual_keyboard_hide()
		_said.text = "Zkopírováno. Teď ho vlož do chatu s Claudem.")
	_said = _label(_form, 21, Color(0.55, 1.0, 0.4))
	_said.position = Vector2(610, 336)
	# Hodiny: uloží záznamy nových her do souboru.
	_games = _button(_form, "", Vector2(480, 342), Vector2(100, 70))
	paint.call(_games, true)
	_games.draw.connect(_draw_games)
	_games.pressed.connect(func() -> void:
		var out: Array = Zaznam.export_new()
		if out[1] == 0:
			_said.text = "Zatím žádná zapsaná hra."
			return
		DisplayServer.virtual_keyboard_hide()
		# Do schránky vždy, ať hry jdou poslat, i kdyby soubor telefon nedovolil.
		DisplayServer.clipboard_set(out[0])
		_said.text = "Hry (%d) jsou zkopírované,\nstačí je vložit do chatu." % out[1]
		var file := _save_games(out[0])
		if file != "":
			_said.text += "\nSoubor: Stažené/%s" % file
		_count = 0
		_games.queue_redraw())
	# Celé hlášení je vidět, ať si ho jde před odesláním projít.
	var back := ColorRect.new()
	back.color = Color(0.07, 0.085, 0.078)
	back.position = Vector2(40, 430)
	back.size = Vector2(1200, 270)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_form.add_child(back)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(56, 440)
	_scroll.size = Vector2(1176, 250)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_form.add_child(_scroll)
	_preview = _label(_scroll, 20, CREAM)
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview.custom_minimum_size.x = 1150
	_text.text_changed.connect(func() -> void: _preview.text = report_text())


func report_text() -> String:
	var version := preload("res://scripts/version.gd")
	var lines: PackedStringArray = [
		"Hlášení chyby – Věžař verze %d" % version.BUILD,
		"Popis: " + (_text.text.strip_edges() if _text != null and _text.text.strip_edges() != "" else "(bez popisu)"),
		"Zařízení: %s, %s %s, obrazovka %s, %d FPS" % [OS.get_model_name(), OS.get_name(), OS.get_version(), DisplayServer.screen_get_size(), Engine.get_frames_per_second()],
	]
	if state.is_valid():
		lines.append(str(state.call()))
	if _catcher != null and not _catcher.lines.is_empty():
		lines.append("Poslední chyby:\n" + "\n".join(_catcher.lines))
	else:
		lines.append("Poslední chyby: žádné zachycené")
	if not _trail.is_empty():
		lines.append("Poslední události:\n" + "\n".join(_trail))
	if not _previous.is_empty():
		lines.append("Minulé spuštění: " + ("ukončeno běžně" if _previous.get("clean", false) else "ukončeno nečekaně"))
		for key: Array in [["trail", "události"], ["errors", "chyby"]]:
			var old: Array = _previous.get(key[0], [])
			if not old.is_empty():
				lines.append("Minulé %s:\n%s" % [key[1], "\n".join(PackedStringArray(old))])
	return "\n".join(lines)


func _label(parent: Node, font: int, tint: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font)
	label.add_theme_color_override("font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(parent: Node, text: String, at: Vector2, extent: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = extent
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 26)
	parent.add_child(button)
	return button


## Hodiny na tlačítku a počet her, které ještě nebyly zkopírované.
func _draw_games() -> void:
	var mid := Vector2(46, 35)
	_games.draw_arc(mid, 19.0, 0.0, TAU, 32, CREAM, 4.0, true)
	_games.draw_polyline(PackedVector2Array([mid + Vector2(0, -12), mid, mid + Vector2(10, 5)]), CREAM, 4.0, true)
	if _count > 0:
		var dot := Vector2(82, 16)
		_games.draw_circle(dot, 13.0, Color(0.56, 0.84, 0.35), true, -1.0, true)
		var font := _games.get_theme_default_font()
		_games.draw_string(font, dot + Vector2(-13, 6), str(_count), HORIZONTAL_ALIGNMENT_CENTER, 26.0, 17, Color(0.08, 0.09, 0.08))
