extends Control
## Talking to a townsperson: their portrait, name, friendship hearts, what
## they say, and a list of choices. W/S picks, E chooses, Esc or Space leaves.
##
## show_page({name, portrait, hearts, text, options: [{label, action}]}):
## `action` is a Callable run when the choice is picked (it can show another
## page, or close the box).

signal closed

const PANEL := Rect2(16, 392, 928, 184)

var options: Array = []
var selected := 0
var opened_frame := -1
var portrait: TextureRect
var name_label: Label
var hearts_label: Label
var text_label: Label
var option_labels: Array[Label] = []


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(960, 640)
	var panel := Panel.new()
	panel.position = PANEL.position
	panel.size = PANEL.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.12, 0.95)
	style.border_color = Color(0.85, 0.7, 0.4)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.position = Vector2(10, 14)
	portrait.size = Vector2(156, 156)
	panel.add_child(portrait)
	name_label = _label(panel, Vector2(180, 10), 22, Color(1.0, 0.85, 0.5))
	hearts_label = _label(panel, Vector2(300, 14), 17, Color(1.0, 0.45, 0.55))
	text_label = _label(panel, Vector2(180, 46), 17, Color(0.95, 0.95, 0.95))
	text_label.size = Vector2(500, 124)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 7:
		var l := _label(panel, Vector2(706, 12 + i * 22), 16, Color.WHITE)
		option_labels.append(l)
	var hint := _label(panel, Vector2(180, 160), 11, Color(0.6, 0.6, 0.6))
	var set_hint := func():
		hint.text = "%s choose    %s pick    %s leave" % [Game.btn("choose"), Game.btn("pick"),
			Game.btn("leave") if Game.using_pad else "Esc / Space"]
	set_hint.call()
	Game.input_device_changed.connect(set_hint)


func _label(parent: Node, pos: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func show_page(page: Dictionary) -> void:
	if not visible:
		opened_frame = Engine.get_process_frames()
	visible = true
	portrait.texture = page["portrait"]
	# Without a portrait (the narrator), the text moves over and gets wider.
	var left := 180.0 if page["portrait"] != null else 40.0
	name_label.position.x = left
	text_label.position.x = left
	text_label.size.x = 680.0 - left
	name_label.text = page["name"]
	var h: int = page["hearts"]
	hearts_label.position.x = left + name_label.get_minimum_size().x + 14
	hearts_label.text = "♥".repeat(h) + "♡".repeat(10 - h) if h >= 0 else ""
	text_label.text = page["text"]
	options = page["options"]
	selected = 0
	_refresh()


## Picks option `i` (as if chosen with E).
func choose(i: int) -> void:
	if i >= 0 and i < options.size():
		var action: Callable = options[i]["action"]
		action.call()


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func _refresh() -> void:
	for i in option_labels.size():
		var l := option_labels[i]
		if i < options.size():
			l.text = ("▶ " if i == selected else "   ") + options[i]["label"]
			l.add_theme_color_override("font_color", Color(1, 0.9, 0.5) if i == selected else Color(0.85, 0.85, 0.85))
		else:
			l.text = ""


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == opened_frame:
		return
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		selected = posmod(selected - 1, options.size())
		_refresh()
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		selected = posmod(selected + 1, options.size())
		_refresh()
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		choose(selected)
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("use"):
		close()
