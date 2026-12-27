extends Button
## Tipy pro nováčky: bublina se žárovkou. V menu se tipy střídají, ve hře se každý ukáže jen jednou.

const Fx := preload("res://scripts/fx.gd")

## V menu: po 15 sekundách nebo ťuknutí další.
const MENU := [
	"Kůl ubere zvířeti část života, ale sám ho nezabije.",
	"Bahno zpomaluje, dokud v něm zvíře stojí.",
	"Podrž tlačítko vylepšení a uvidíš, o kolik jednotka zesílí.",
	"Krumpáčem odstraníš strom nebo kámen a uvolníš místo.",
	"Šipky střelcům prodlužují dosah, jednotkám nablízko zrychlují útok.",
	"Ptáci přeletí bahno i kůly.",
	"Luk po třech zabitích chvíli střílí dvakrát rychleji.",
]
## Ve hře: ukáže se ve chvíli, kdy se hodí.
const ACTIVE := {
	"start": "Kyj stav hned vedle cesty, dál nedosáhne.",
	"maso": "Maso dostaneš za každé poražené zvíře.",
	"vlna": "Spusť vlnu dřív a dostaneš maso za ušetřený čas.",
	"ptaci": "Na ptáky dosáhnou jen střelci.",
	"sipky": "Vývoj dá novou jednotku, hvězda nechá tu samou.",
	"club": "Kyj občas praští do okolí a zraní všechny kolem dvojnásobně.",
	"stone": "Kámen občas hodí hovno: zvíře zpomalí a ostatní ho nepředběhnou.",
	"dagger": "Dýka zraní o 30 % víc, jen když stojí zvířeti za zády.",
	"trebuchet": "Každý třetí hod trebuchetu zatarasí na chvíli cestu.",
}
const ROTATE := 15.0
const SHOWN := 9.0

var menu := false
var _label := Label.new()
var _index := 0
var _left := 0.0
var _queue: Array[String] = []


func _init(in_menu: bool = false) -> void:
	menu = in_menu
	focus_mode = Control.FOCUS_NONE
	visible = false
	position = Vector2(668, 8) if in_menu else Vector2(270, 80)
	size = Vector2(600, 80) if in_menu else Vector2(740, 72)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.14, 0.12, 0.93)
	style.border_color = Color(0.92, 0.75, 0.39)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	for state: String in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, style)
	_label.position = Vector2(62, 6)
	_label.size = Vector2(size.x - (76 if in_menu else 120), size.y - 12)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.89))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	pressed.connect(_next)
	if in_menu:
		_index = randi() % MENU.size()
		_label.text = MENU[_index]
		_left = ROTATE


## Ukáže herní tip, pokud ho hráč ještě neviděl.
func offer(id: String) -> void:
	if Settings.tips and not Settings.seen_tips.has(id) and not _queue.has(id):
		_queue.append(id)


func _next() -> void:
	if menu:
		_index = (_index + 1) % MENU.size()
		_label.text = MENU[_index]
		_left = ROTATE
	else:
		_left = 0.0
		visible = false


func _process(delta: float) -> void:
	# Rychlost hry z nastavení se tipů netýká.
	var dt := delta / Engine.time_scale
	if menu:
		visible = Settings.tips
		_left -= dt
		if visible and _left <= 0.0:
			_next()
		return
	if not Settings.tips:
		_queue.clear()
		visible = false
		return
	if get_tree().paused:
		return
	if visible:
		_left -= dt
		if _left <= 0.0:
			visible = false
	elif not _queue.is_empty():
		var id: String = _queue.pop_front()
		Settings.seen_tips.append(id)
		Settings.save_all()
		_label.text = ACTIVE[id]
		_left = SHOWN
		visible = true


func _draw() -> void:
	# Žárovka.
	var at := Vector2(34, size.y / 2.0 - 4)
	draw_circle(at, 13, Color(1.0, 0.85, 0.25))
	draw_rect(Rect2(at + Vector2(-7, 11), Vector2(14, 10)), Color(0.66, 0.68, 0.7))
	draw_line(at + Vector2(-7, 16), at + Vector2(7, 16), Color(0.3, 0.3, 0.32), 2.0)
	if not menu:
		var x := Vector2(size.x - 30, size.y / 2.0)
		draw_line(x + Vector2(-9, -9), x + Vector2(9, 9), Color(0.95, 0.93, 0.89), 3.0, true)
		draw_line(x + Vector2(-9, 9), x + Vector2(9, -9), Color(0.95, 0.93, 0.89), 3.0, true)
