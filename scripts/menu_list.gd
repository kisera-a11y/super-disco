extends Control
## A boxed list of options, used by the title screen and the pause menu.
## W/S or arrows choose, E / Enter / Space picks, Esc goes back.
## show_menu({title, text, options: [{label, action: Callable, disabled}], back: Callable})

const PANEL := Rect2(230, 150, 500, 360)

## Where the box goes (set before adding the node).
var rect := PANEL
var options: Array = []
var selected := 0
var back := Callable()
var opened_frame := -1
var panel: Panel
var title_label: Label
var text_label: Label
var option_labels: Array[Label] = []


func _ready() -> void:
	size = Vector2(960, 640)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.13, 0.95)
	style.border_color = Color(0.85, 0.68, 0.35)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	title_label = _label(Vector2(24, 14), 24, Color(1.0, 0.85, 0.5))
	text_label = _label(Vector2(24, 52), 15, Color(0.85, 0.85, 0.9))
	text_label.size = Vector2(rect.size.x - 48, 40)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 7:
		option_labels.append(_label(Vector2(24, 104 + i * 32), 17, Color.WHITE))
	var hint := _label(Vector2(24, rect.size.y - 28), 12, Color(0.6, 0.6, 0.65))
	var set_hint := func():
		hint.text = "%s choose    %s pick    %s back" % [Game.btn("choose"),
			Game.btn("pick") if Game.using_pad else "E / Enter", Game.btn("back")]
	set_hint.call()
	Game.input_device_changed.connect(set_hint)


func _label(pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	panel.add_child(l)
	return l


func show_menu(menu: Dictionary) -> void:
	visible = true
	opened_frame = Engine.get_process_frames()
	title_label.text = menu.get("title", "")
	text_label.text = menu.get("text", "")
	text_label.visible = text_label.text != ""
	for i in option_labels.size():
		option_labels[i].position.y = (104 if text_label.visible else 60) + i * 32
	options = menu["options"]
	back = menu.get("back", Callable())
	selected = 0
	while selected < options.size() - 1 and options[selected].get("disabled", false):
		selected += 1
	_refresh()


## Picks option `i` (as if chosen with E). Disabled options do nothing.
func choose(i: int) -> void:
	if i >= 0 and i < options.size() and not options[i].get("disabled", false):
		var action: Callable = options[i]["action"]
		action.call()


## Picks the option whose label starts with `label` (for tests and tools).
func choose_label(label: String) -> bool:
	for i in options.size():
		if (options[i]["label"] as String).begins_with(label):
			choose(i)
			return true
	return false


func _refresh() -> void:
	for i in option_labels.size():
		var l := option_labels[i]
		if i < options.size():
			var off: bool = options[i].get("disabled", false)
			l.text = ("▶ " if i == selected else "   ") + options[i]["label"]
			var col := Color(1, 0.9, 0.5) if i == selected else Color(0.9, 0.9, 0.9)
			l.add_theme_color_override("font_color", Color(0.45, 0.45, 0.5) if off else col)
		else:
			l.text = ""


func _move(step: int) -> void:
	for n in options.size():
		selected = posmod(selected + step, options.size())
		if not options[selected].get("disabled", false):
			break
	_refresh()


func _process(_delta: float) -> void:
	if not visible or options.is_empty() or Engine.get_process_frames() == opened_frame:
		return
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		_move(-1)
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		_move(1)
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		choose(selected)
	elif Input.is_action_just_pressed("ui_cancel") and back.is_valid():
		back.call()
