extends Control
## Informační bublina po podržení prstu (návrh A): název, k čemu to je, cena.
## Drží, dokud je prst dole, po puštění zmizí za STAY sekund.

const HOLD_MS := 450
const STAY_MS := 3500
const WIDE := 380
const FILL := Color(0.11, 0.14, 0.12, 0.97)
const EDGE := Color(0.93, 0.76, 0.35)
const Udaje := preload("res://scripts/udaje.gd")

var _box: PanelContainer
var _title: Label
var _text: Label
var _price: Label
var _stats: Control
var _tip := Vector2.ZERO
var _below := false
var _held := false
var _until := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = FILL
	style.border_color = EDGE
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(14)
	_box.add_theme_stylebox_override("panel", style)
	add_child(_box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	_box.add_child(rows)
	_title = _line(rows, 30, Color(0.96, 0.92, 0.82))
	_text = _line(rows, 21, Color(0.96, 0.92, 0.82))
	_stats = Udaje.new()
	rows.add_child(_stats)
	_price = _line(rows, 21, EDGE)


func _line(parent: Node, size_: int, color: Color) -> Label:
	var label := Label.new()
	label.custom_minimum_size.x = WIDE - 28
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


## what = [název, popis, cena, čísla jednotky], around = místo věci na obrazovce.
func open(what: Array, around: Rect2) -> void:
	_title.text = what[0]
	_text.text = what[1]
	_text.visible = what[1] != ""
	_price.text = what[2] if what.size() > 2 else ""
	_price.visible = _price.text != ""
	_stats.visible = what.size() > 3
	if _stats.visible:
		_stats.put(what[3])
	visible = true
	_held = true
	_box.reset_size()
	_place(around)
	# Výška zalomeného textu je známá až po prvním rozložení.
	_place.call_deferred(around)


func _place(around: Rect2) -> void:
	_box.reset_size()
	var tall := _box.size.y
	var middle := around.get_center().x
	_below = around.position.y - tall - 20.0 < 6.0
	var x := clampf(middle - WIDE / 2.0, 8.0, 1280.0 - WIDE - 8.0)
	var y := around.end.y + 18.0 if _below else around.position.y - tall - 18.0
	_box.position = Vector2(x, clampf(y, 6.0, 720.0 - tall - 6.0))
	_tip = Vector2(clampf(middle, x + 30.0, x + WIDE - 30.0), around.end.y + 2.0 if _below else around.position.y - 2.0)
	queue_redraw()


func release() -> void:
	if _held:
		_held = false
		_until = Time.get_ticks_msec() + STAY_MS


func close() -> void:
	_held = false
	visible = false


func _process(_delta: float) -> void:
	if visible and not _held and Time.get_ticks_msec() >= _until:
		visible = false


func _draw() -> void:
	var edge_y := _box.position.y + 2.0 if _below else _box.position.y + _box.size.y - 2.0
	draw_colored_polygon(PackedVector2Array([Vector2(_tip.x - 13, edge_y), Vector2(_tip.x + 13, edge_y), _tip]), EDGE)
