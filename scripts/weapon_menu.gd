extends Control
## Ronan's forge: buy or equip weapons and shields, and upgrade farm tools,
## on three tabs. W/S or arrows pick, A/D switch tab, E buys/equips/upgrades,
## Esc or Space leaves.

signal closed

const ROW_HEIGHT := 44.0
const MAX_ROWS := 7
const PANEL := Rect2(200, 64, 560, 492)
const TABS := ["weapons", "shields", "tools"]
const TAB_TITLES := ["Weapons", "Shields", "Tools"]

var tab := 0
var selected := 0
var opened_frame := -1
var rows: Array[Dictionary] = []
var tab_labels: Array[Label] = []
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
	tab_labels.append(_label(panel, "Weapons", Vector2(24, 44), 17, Color.WHITE))
	tab_labels.append(_label(panel, "Shields", Vector2(130, 44), 17, Color.WHITE))
	tab_labels.append(_label(panel, "Tools", Vector2(230, 44), 17, Color.WHITE))

	for i in MAX_ROWS:
		var y := 76 + i * ROW_HEIGHT
		var row := Control.new()
		row.position = Vector2(12, y)
		panel.add_child(row)
		var highlight := ColorRect.new()
		highlight.size = Vector2(PANEL.size.x - 24, ROW_HEIGHT - 4)
		row.add_child(highlight)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.position = Vector2(6, 1)
		icon.size = Vector2(36, ROW_HEIGHT - 6)
		row.add_child(icon)
		rows.append({
			"root": row,
			"highlight": highlight,
			"icon": icon,
			"name": _label(row, "", Vector2(52, 2), 17, Color.WHITE),
			"stats": _label(row, "", Vector2(52, 21), 13, Color(0.8, 0.8, 0.8)),
			"status": _label(row, "", Vector2(388, 10), 16, Color.WHITE),
			"next": _label(row, "", Vector2(52, 21), 13, Color(0.6, 0.95, 0.6)),
		})

	desc_label = _label(panel, "", Vector2(20, PANEL.size.y - 66), 15, Color(0.95, 0.88, 0.75))
	var hint := _label(panel, "", Vector2(20, PANEL.size.y - 34), 13, Color(0.7, 0.7, 0.7))
	var set_hint := func():
		hint.text = "%s choose    %s switch tab    %s buy / equip / upgrade    %s leave" % [Game.btn("choose"),
			Game.btn("tabs"), Game.btn("pick"), Game.btn("leave") if Game.using_pad else "Esc / Space"]
	set_hint.call()
	Game.input_device_changed.connect(set_hint)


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
	show_tab(0)


func close() -> void:
	visible = false
	closed.emit()


## Switches to a tab ("weapons" = 0, "shields" = 1, "tools" = 2) and selects
## the equipped item.
func show_tab(index: int) -> void:
	tab = index
	var equipped: String = [Game.weapon, Game.shield, ""][tab]
	selected = maxi(_order().find(equipped), 0)
	_refresh()


func _order() -> Array:
	return [Game.WEAPON_ORDER, Game.SHIELD_ORDER, Game.TOOL_ORDER][tab]


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == opened_frame:
		return
	var count := _order().size()
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		selected = posmod(selected - 1, count)
		_refresh()
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		selected = posmod(selected + 1, count)
		_refresh()
	elif Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left"):
		show_tab(posmod(tab - 1, TABS.size()))
	elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right"):
		show_tab(posmod(tab + 1, TABS.size()))
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		match tab:
			0: choose(_order()[selected])
			1: choose_shield(_order()[selected])
			2: upgrade(_order()[selected])
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("use"):
		close()


## Buys the weapon if needed, then equips it.
func choose(id: String) -> void:
	var msg := _buy(id, Game.WEAPONS[id], Game.owned_weapons)
	if msg != "":
		Game.weapon = id
		_refresh()
		_say(msg)


## Buys the shield if needed, then equips it. Choosing the equipped one unequips it.
func choose_shield(id: String) -> void:
	if id == Game.shield:
		Game.shield = ""
		_refresh()
		_say("Put the %s away." % Game.SHIELDS[id]["name"])
		return
	var msg := _buy(id, Game.SHIELDS[id], Game.owned_shields)
	if msg != "":
		Game.shield = id
		_refresh()
		_say(msg)


## Upgrades a farm tool to its next level (basic -> iron -> gold).
func upgrade(tool_id: String) -> void:
	var problem := Game.upgrade_problem(tool_id)
	if problem != "":
		_say(problem)
		return
	Game.upgrade_tool(tool_id)
	_refresh()
	_say("Ronan hands you the %s. \"%s now.\"" % [Game.tool_name(tool_id),
		Game.TOOL_UPGRADES[tool_id]["effect"][Game.tool_level(tool_id)]])


## Pays for an item if it isn't owned yet. Returns the message to show once it is
## equipped, or "" if it couldn't be bought.
func _buy(id: String, item: Dictionary, owned: Array) -> String:
	if id in owned:
		return "Equipped: %s" % item["name"]
	if Game.gold < item["price"]:
		_say("Ronan: \"Come back with %dG and it's yours.\"" % item["price"])
		return ""
	Game.gold -= item["price"]
	owned.append(id)
	return "Bought the %s! Ronan: \"Use it well.\"" % item["name"]


## Shows feedback inside the menu and in the HUD message line.
func _say(text: String) -> void:
	desc_label.text = text
	Game.notify(text)


func _refresh() -> void:
	gold_label.text = "Gold: %dG" % Game.gold
	gold_label.position.x = 400
	for i in tab_labels.size():
		tab_labels[i].add_theme_color_override("font_color",
			Color(1.0, 0.8, 0.45) if i == tab else Color(0.55, 0.5, 0.45))
		tab_labels[i].text = ("[%s]" if i == tab else " %s ") % TAB_TITLES[i]
	if tab == 2:
		_refresh_tools()
		return
	var order := _order()
	for i in rows.size():
		var row: Dictionary = rows[i]
		row["root"].visible = i < order.size()
		row["next"].text = ""
		if i >= order.size():
			continue
		var id: String = order[i]
		var item: Dictionary
		var equipped: bool
		var owned: bool
		if tab == 0:
			item = Game.WEAPONS[id]
			equipped = id == Game.weapon
			owned = id in Game.owned_weapons
			var reach := "Ranged" if item["kind"] == "bow" else ("Long reach" if item["reach"] > 45 else "Short reach")
			row["stats"].text = "Damage %d   %s   %s" % [item["damage"], Game.speed_label(item["cooldown"]), reach]
			row["icon"].texture = load("res://assets/sprites/weapon_%s.png" % id)
		else:
			item = Game.SHIELDS[id]
			equipped = id == Game.shield
			owned = id in Game.owned_shields
			var passive := "   Auto-block %d%%" % roundi(item["passive"] * 100) if item["passive"] > 0 else ""
			row["stats"].text = "Guards %d°%s" % [roundi(item["guard"] * 2), passive]
			row["icon"].texture = load("res://assets/sprites/shield_%s.png" % id)
		row["highlight"].color = Color(0.85, 0.62, 0.3, 0.35) if i == selected else Color(1, 1, 1, 0.04)
		row["name"].text = item["name"]
		var status: Label = row["status"]
		if equipped:
			status.text = "EQUIPPED"
			status.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
		elif owned:
			status.text = "Owned"
			status.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
		else:
			status.text = "%dG" % item["price"]
			var afford: bool = Game.gold >= item["price"]
			status.add_theme_color_override("font_color", Color(1, 0.9, 0.4) if afford else Color(0.7, 0.4, 0.4))
	var desc: String = (Game.WEAPONS if tab == 0 else Game.SHIELDS)[order[selected]]["desc"]
	if tab == 1:
		desc += " Hold %s to block." % Game.btn("block")
	desc_label.text = desc


## The Tools tab: each tool's level, what it does now, what the next level
## does, and what that costs (gold and stone).
func _refresh_tools() -> void:
	gold_label.text = "Gold: %dG   Stone: %d" % [Game.gold, Game.stone]
	gold_label.position.x = PANEL.size.x - 20 - gold_label.get_minimum_size().x
	var order := _order()
	for i in rows.size():
		var row: Dictionary = rows[i]
		row["root"].visible = i < order.size()
		if i >= order.size():
			continue
		var id: String = order[i]
		var info: Dictionary = Game.TOOL_UPGRADES[id]
		var lv := Game.tool_level(id)
		row["highlight"].color = Color(0.85, 0.62, 0.3, 0.35) if i == selected else Color(1, 1, 1, 0.04)
		row["icon"].texture = Game.tool_icon(id)
		row["name"].text = Game.tool_name(id)
		row["stats"].text = info["effect"][lv]
		var status: Label = row["status"]
		if lv >= 2:
			row["next"].text = ""
			status.text = "MAX"
			status.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
			continue
		row["next"].text = "→ %s" % info["effect"][lv + 1]
		row["next"].position.x = 60 + row["stats"].get_minimum_size().x
		var cost: Dictionary = info["cost"][lv]
		status.text = "%dG + %d stone" % [cost["gold"], cost["stone"]]
		var afford: bool = Game.gold >= cost["gold"] and Game.stone >= cost["stone"]
		status.add_theme_color_override("font_color", Color(1, 0.9, 0.4) if afford else Color(0.7, 0.4, 0.4))
	var sel: String = order[selected]
	var lv_sel := Game.tool_level(sel)
	desc_label.text = "Upgrade to the %s." % Game.tool_name(sel, lv_sel + 1) if lv_sel < 2 \
		else "Ronan: \"Can't make that %s any better.\"" % Game.TOOL_UPGRADES[sel]["name"].to_lower()
