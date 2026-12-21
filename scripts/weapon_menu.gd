extends Control
## Ronan's forge: a list of weapons to buy or equip.
## W/S or arrows pick, E buys/equips, Esc or Space leaves.

signal closed

const ROW_HEIGHT := 44.0
const PANEL := Rect2(200, 70, 560, 470)

var selected := 0
var opened_frame := -1
var rows: Array[Dictionary] = []
var gold_label: Label
var desc_label: Label


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(960, 640)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.size = size
	add_child(dim)

	var panel := Panel.new()
	panel.position = PANEL.position
	panel.size = PANEL.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.08, 0.96)
	style.border_color = Color(0.85, 0.62, 0.3)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	_label(panel, "Ronan's Forge", Vector2(20, 10), 22, Color(1.0, 0.8, 0.45))
	gold_label = _label(panel, "", Vector2(400, 14), 18, Color(1, 0.9, 0.4))

	for i in Game.WEAPON_ORDER.size():
		var y := 50 + i * ROW_HEIGHT
		var highlight := ColorRect.new()
		highlight.position = Vector2(12, y)
		highlight.size = Vector2(PANEL.size.x - 24, ROW_HEIGHT - 4)
		panel.add_child(highlight)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/sprites/weapon_%s.png" % Game.WEAPON_ORDER[i])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.position = Vector2(18, y + 1)
		icon.size = Vector2(36, ROW_HEIGHT - 6)
		panel.add_child(icon)
		var name_label := _label(panel, "", Vector2(64, y + 2), 17, Color.WHITE)
		var stats_label := _label(panel, "", Vector2(64, y + 21), 13, Color(0.8, 0.8, 0.8))
		var status_label := _label(panel, "", Vector2(400, y + 10), 16, Color.WHITE)
		rows.append({"highlight": highlight, "name": name_label, "stats": stats_label, "status": status_label})

	desc_label = _label(panel, "", Vector2(20, PANEL.size.y - 66), 15, Color(0.95, 0.88, 0.75))
	_label(panel, "W/S choose    E buy / equip    Esc / Space leave", Vector2(20, PANEL.size.y - 34),
		14, Color(0.7, 0.7, 0.7))


func _label(parent: Node, text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func open() -> void:
	visible = true
	opened_frame = Engine.get_process_frames()
	selected = Game.WEAPON_ORDER.find(Game.weapon)
	_refresh()


func close() -> void:
	visible = false
	closed.emit()


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == opened_frame:
		return
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		selected = posmod(selected - 1, rows.size())
		_refresh()
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		selected = posmod(selected + 1, rows.size())
		_refresh()
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		choose(Game.WEAPON_ORDER[selected])
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("use"):
		close()


## Buys the weapon if needed, then equips it.
func choose(id: String) -> void:
	var w: Dictionary = Game.WEAPONS[id]
	var msg := "Equipped: %s" % w["name"]
	if id not in Game.owned_weapons:
		if Game.gold < w["price"]:
			_say("Ronan: \"Come back with %dG and it's yours.\"" % w["price"])
			return
		Game.gold -= w["price"]
		Game.owned_weapons.append(id)
		msg = "Bought the %s! Ronan: \"Use it well.\"" % w["name"]
	Game.weapon = id
	_refresh()
	_say(msg)


## Shows feedback inside the menu and in the HUD message line.
func _say(text: String) -> void:
	desc_label.text = text
	Game.notify(text)


func _refresh() -> void:
	gold_label.text = "Gold: %dG" % Game.gold
	for i in rows.size():
		var id: String = Game.WEAPON_ORDER[i]
		var w: Dictionary = Game.WEAPONS[id]
		var row: Dictionary = rows[i]
		row["highlight"].color = Color(0.85, 0.62, 0.3, 0.35) if i == selected else Color(1, 1, 1, 0.04)
		row["name"].text = w["name"]
		var reach := "Ranged" if w["kind"] == "bow" else ("Long reach" if w["reach"] > 45 else "Short reach")
		row["stats"].text = "Damage %d   %s   %s" % [w["damage"], Game.speed_label(w["cooldown"]), reach]
		var status: Label = row["status"]
		if id == Game.weapon:
			status.text = "EQUIPPED"
			status.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
		elif id in Game.owned_weapons:
			status.text = "Owned"
			status.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
		else:
			status.text = "%dG" % w["price"]
			var afford: bool = Game.gold >= w["price"]
			status.add_theme_color_override("font_color", Color(1, 0.9, 0.4) if afford else Color(0.7, 0.4, 0.4))
	desc_label.text = Game.WEAPONS[Game.WEAPON_ORDER[selected]]["desc"]
