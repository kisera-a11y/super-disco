extends Control
## The inventory, on the pause screen: pages of slots for tools, weapons,
## shields, seeds and items, all reachable with a keyboard or a controller.
##   Move: W/A/S/D, arrows, d-pad or left stick.
##   Page: Q / R, or LB / RB.
##   Pick (equip / put in hand): E, Enter, or A.
##   Back to the pause menu: Esc or B.  Close (back to the game): I or Back/Select.
## With a mouse: point at a slot to see it, click to pick it, click a page's
## name (or turn the wheel) to change page, right-click to go back, and the
## Back / Close buttons at the top.

signal back_requested
signal close_requested

const MineralData := preload("res://scripts/mineral_data.gd")
const DepositLib := preload("res://scripts/destructible_library.gd")
const PAGES := ["tools", "weapons", "shields", "seeds", "items"]
const PAGE_TITLES := ["Tools", "Weapons", "Shields", "Seeds", "Items"]
const PANEL := Rect2(100, 36, 760, 534)
const COLS := 8
const SLOT := 72.0
const GAP := 8.0
const GRID_POS := Vector2(28, 92)
const ROWS := 3

## The game (for the farmer, whose tool and weapon change).
var main: Node
var page := 0
var selected := 0
var entries: Array[Dictionary] = []
var opened_frame := -1
var panel: Panel
var tab_labels: Array[Label] = []
var slots: Array[Dictionary] = []
var empty_label: Label
var detail_icon: TextureRect
var detail_name: Label
var detail_status: Label
var detail_desc: Label
var detail_hint: Label
var feedback := ""
var back_button: Label
var close_button: Label


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(960, 640)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = Panel.new()
	panel.position = PANEL.position
	panel.size = PANEL.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.13, 0.96)
	style.border_color = Color(0.85, 0.68, 0.35)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	panel.gui_input.connect(_on_panel_input)
	Game.input_device_changed.connect(func(): if visible: _refresh())

	_label(panel, "Inventory", Vector2(24, 12), 24, Color(1.0, 0.85, 0.5))
	var x := 24.0
	for i in PAGES.size():
		var l := _label(panel, PAGE_TITLES[i], Vector2(x, 52), 17, Color.WHITE)
		_make_clickable(l, show_page.bind(i))
		tab_labels.append(l)
		x += 128.0
	back_button = _label(panel, "Back", Vector2(PANEL.size.x - 150, 16), 16, Color(0.85, 0.8, 0.7))
	_make_clickable(back_button, func(): back_requested.emit())
	close_button = _label(panel, "Close", Vector2(PANEL.size.x - 82, 16), 16, Color(0.85, 0.8, 0.7))
	_make_clickable(close_button, func(): close_requested.emit())

	for i in COLS * ROWS:
		var root := Panel.new()
		root.position = GRID_POS + Vector2((i % COLS) * (SLOT + GAP), int(i / COLS) * (SLOT + GAP))
		root.size = Vector2(SLOT, SLOT)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.16, 0.14, 0.2)
		box.set_border_width_all(2)
		box.set_corner_radius_all(4)
		root.add_theme_stylebox_override("panel", box)
		# Clicks and hovering are handled here; the wheel and right-click pass
		# on to the panel.
		root.mouse_filter = Control.MOUSE_FILTER_PASS
		root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		root.mouse_entered.connect(hover.bind(i))
		root.gui_input.connect(_on_slot_input.bind(i))
		panel.add_child(root)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.position = Vector2(8, 6)
		icon.size = Vector2(SLOT - 16, SLOT - 20)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(icon)
		var count := _label(root, "", Vector2(4, SLOT - 22), 13, Color.WHITE)
		count.size = Vector2(SLOT - 8, 18)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var mark := _label(root, "", Vector2(5, 1), 12, Color(0.5, 1.0, 0.5))
		slots.append({"root": root, "style": box, "icon": icon, "count": count, "mark": mark})

	empty_label = _label(panel, "", GRID_POS + Vector2(4, 20), 16, Color(0.7, 0.7, 0.75))

	var detail_y := GRID_POS.y + ROWS * (SLOT + GAP) + 10
	var line := ColorRect.new()
	line.color = Color(0.85, 0.68, 0.35, 0.4)
	line.position = Vector2(24, detail_y)
	line.size = Vector2(PANEL.size.x - 48, 2)
	panel.add_child(line)
	detail_icon = TextureRect.new()
	detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	detail_icon.position = Vector2(28, detail_y + 16)
	detail_icon.size = Vector2(80, 80)
	panel.add_child(detail_icon)
	detail_name = _label(panel, "", Vector2(124, detail_y + 14), 21, Color(1.0, 0.9, 0.6))
	detail_status = _label(panel, "", Vector2(124, detail_y + 44), 15, Color(0.6, 0.95, 0.6))
	detail_desc = _label(panel, "", Vector2(124, detail_y + 68), 15, Color(0.88, 0.86, 0.92))
	detail_desc.size = Vector2(PANEL.size.x - 150, 60)
	detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_hint = _label(panel, "", Vector2(24, PANEL.size.y - 30), 13, Color(0.62, 0.62, 0.68))


func _label(parent: Node, text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


## A label that does `action` when clicked (and lights up under the pointer).
func _make_clickable(l: Label, action: Callable) -> void:
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	l.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			l.accept_event()
			action.call())
	l.mouse_entered.connect(func(): l.modulate = Color(1.3, 1.2, 0.8))
	l.mouse_exited.connect(func(): l.modulate = Color.WHITE)


## The pointer moved onto slot `i`: show it.
func hover(i: int) -> void:
	if i < entries.size() and i != selected:
		selected = i
		feedback = ""
		_refresh()


func _on_slot_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and i < entries.size():
		slots[i]["root"].accept_event()
		selected = i
		pick()


## Wheel: change page. Right-click: back to the pause menu.
func _on_panel_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			show_page(page - 1)
		MOUSE_BUTTON_WHEEL_DOWN:
			show_page(page + 1)
		MOUSE_BUTTON_RIGHT:
			back_requested.emit()
		_:
			return
	panel.accept_event()


func open(start_page := 0) -> void:
	visible = true
	opened_frame = Engine.get_process_frames()
	feedback = ""
	show_page(start_page)


func close() -> void:
	visible = false


func show_page(index: int) -> void:
	page = posmod(index, PAGES.size())
	entries = _entries_for(PAGES[page])
	selected = 0
	# Start on what's in use (the tool in hand, the equipped weapon...).
	for i in entries.size():
		if entries[i].get("active", false):
			selected = i
			break
	feedback = ""
	_refresh()


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == opened_frame:
		return
	if Input.is_action_just_pressed("inventory") and not Input.is_action_just_pressed("ui_cancel"):
		close_requested.emit()
	elif Input.is_action_just_pressed("page_prev"):
		show_page(page - 1)
	elif Input.is_action_just_pressed("page_next"):
		show_page(page + 1)
	elif Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left"):
		move(-1, 0)
	elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right"):
		move(1, 0)
	elif Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		move(0, -1)
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		move(0, 1)
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		pick()
	elif Input.is_action_just_pressed("ui_cancel"):
		back_requested.emit()


## Moves the highlight around the grid. Off either end of a row it carries on
## to the next row; it stops at the first and last slots.
func move(dx: int, dy: int) -> void:
	if entries.is_empty():
		return
	var next := selected + dx + dy * COLS
	if dy != 0 and (next < 0 or next >= entries.size()):
		return
	selected = clampi(next, 0, entries.size() - 1)
	feedback = ""
	_refresh()


## Uses the highlighted slot: puts a tool in hand, equips a weapon or shield,
## or picks the seeds to plant.
func pick() -> void:
	if entries.is_empty():
		return
	var e: Dictionary = entries[selected]
	var player: Node = main.player if main else null
	match PAGES[page]:
		"tools":
			if player:
				player.tool = e["tool"]
			feedback = "In hand: %s" % e["name"]
		"weapons":
			if not e["owned"]:
				feedback = "Ronan sells the %s at the forge for %dG." % [e["name"], e["price"]]
			else:
				Game.weapon = e["id"]
				if player:
					player.tool = player.Tool.SWORD
				feedback = "Equipped: %s" % e["name"]
		"shields":
			if not e["owned"]:
				feedback = "Ronan sells the %s at the forge for %dG." % [e["name"], e["price"]]
			elif Game.shield == e["id"]:
				Game.shield = ""
				feedback = "Put the %s away." % e["name"]
			else:
				Game.shield = e["id"]
				feedback = "Equipped: %s (hold to block)" % e["name"]
		"seeds":
			if Game.seeds.get(e["id"], 0) <= 0:
				feedback = "No %s seeds. Tessa sells them at the shop." % e["name"]
			else:
				Game.selected_crop = e["id"]
				if player:
					player.tool = player.Tool.SEEDS
				feedback = "Ready to plant: %s seeds" % e["name"]
		"items":
			feedback = e["use"]
	var keep := selected
	entries = _entries_for(PAGES[page])
	selected = mini(keep, entries.size() - 1)
	_refresh()


## The slots on a page. Each: name, icon, desc, status, count ("" or "x3"),
## active (in use right now), plus what pick() needs.
func _entries_for(page_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var player: Node = main.player if main else null
	var in_hand: int = player.tool if player else -1
	match page_id:
		"tools":
			var T: Dictionary = player.Tool if player else {}
			var tools := [
				["hoe", "HOE", "Till soil for planting.", "Hoe"],
				["can", "WATER", "Water tilled soil and seedlings every day.", "Watering Can"],
				["axe", "AXE", "Chop trees and stumps for wood; take down wooden fences.", "Axe"],
				["mallet", "MALLET", "Break rocks for stone, flatten soil, take down stone walls.", "Mallet"],
				["scythe", "SCYTHE", "Harvest ripe crops, or cut down ones you don't want.", "Scythe"],
				["rod", "ROD", "Face water and cast. Press again when a fish bites.", "Fishing Rod"],
				["build", "BUILD", "Build fences, walls and buildings, and hammer them up.", "Build Hammer"],
			]
			for t in tools:
				var upgradable: bool = Game.TOOL_UPGRADES.has(t[0])
				var tool_index: int = T.get(t[1], -1)
				var status := "Level: %s" % ["Basic", "Iron", "Gold"][Game.tool_level(t[0])] if upgradable else ""
				var icon: Texture2D
				if upgradable:
					icon = Game.tool_icon(t[0])
				elif t[0] == "rod":
					icon = load("res://assets/sprites/tool_rod.png")
				else:
					icon = load("res://assets/sprites/tool_mallet.png")
				out.append({"name": Game.tool_name(t[0]) if upgradable else t[3], "icon": icon, "desc": t[2],
					"status": status, "count": "", "tool": tool_index, "active": tool_index == in_hand,
					"mark": "IN HAND" if tool_index == in_hand else ""})
		"weapons":
			for id in Game.WEAPON_ORDER:
				var w: Dictionary = Game.WEAPONS[id]
				var owned: bool = id in Game.owned_weapons
				var on: bool = owned and id == Game.weapon
				out.append({"id": id, "name": w["name"], "icon": load("res://assets/sprites/weapon_%s.png" % id),
					"desc": w["desc"], "owned": owned, "price": w["price"], "active": on,
					"status": "Damage %d   %s" % [w["damage"], Game.speed_label(w["cooldown"])] if owned else "Not owned: %dG at the forge" % w["price"],
					"count": "", "mark": "EQUIPPED" if on else "", "locked": not owned})
		"shields":
			for id in Game.SHIELD_ORDER:
				var s: Dictionary = Game.SHIELDS[id]
				var owned: bool = id in Game.owned_shields
				var on: bool = owned and id == Game.shield
				out.append({"id": id, "name": s["name"], "icon": load("res://assets/sprites/shield_%s.png" % id),
					"desc": s["desc"] + " Hold %s to raise it." % Game.btn("block"), "owned": owned, "price": s["price"],
					"active": on, "status": "Guards %d°" % roundi(s["guard"] * 2) if owned else "Not owned: %dG at the forge" % s["price"],
					"count": "", "mark": "EQUIPPED" if on else "", "locked": not owned})
		"seeds":
			for id in Game.CROPS:
				var n: int = Game.seeds.get(id, 0)
				var on: bool = id == Game.selected_crop and in_hand == (player.Tool.SEEDS if player else -2)
				var season_text := "In season" if Game.in_season(id) else "Out of season (grows in %s)" % Game.crop_seasons_text(id)
				out.append({"id": id, "name": Game.crop_name(id), "icon": load("res://assets/sprites/seeds_%s.png" % id),
					"desc": "Grows in %d days. Sells for %dG. %s." % [Game.CROPS[id]["days"], Game.CROPS[id]["sell"], season_text],
					"count": "x%d" % n, "status": "%d seeds" % n, "active": on or id == Game.selected_crop,
					"mark": "READY" if on else "", "locked": n <= 0})
		"items":
			for id in Game.produce:
				var n: int = Game.produce[id]
				if n <= 0:
					continue
				var icon_path := "res://assets/sprites/produce_%s.png" % id
				if Game.FISH.has(id):
					icon_path = "res://assets/sprites/fish_%s.png" % id
				elif id.begins_with("egg"):
					icon_path = "res://assets/sprites/item_egg.png"
				elif id.begins_with("milk"):
					icon_path = "res://assets/sprites/item_milk.png"
				out.append({"id": id, "name": Game.item_name(id), "icon": load(icon_path) if ResourceLoader.exists(icon_path) else null,
					"desc": "Sells for %dG each. Put it in the shipping bin, or give it as a gift." % Game.sell_price(id),
					"count": "x%d" % n, "status": "%d in your basket" % n, "mark": "",
					"use": "Ship it from the bin by your house, or give it to a friend in town."})
			for m in [["wood", Game.wood, "Chop trees with the axe. Builds fences, gates and buildings."],
					["stone", Game.stone, "Break rocks with the mallet. Builds stone walls; Ronan uses it for tool upgrades."]]:
				if m[1] > 0:
					out.append({"id": m[0], "name": m[0].capitalize(), "icon": load("res://assets/sprites/%s_icon.png" % m[0]),
						"desc": m[2], "count": "x%d" % m[1], "status": "%d %s" % [m[1], m[0]], "mark": "",
						"use": "Used for building (Build hammer, slot 6)."})
			# Ores and gems from mineral deposits (ENV-002 R2).
			for id in MineralData.MINERALS:
				var n: int = int(Game.minerals.get(id, 0))
				if n <= 0:
					continue
				var md: Dictionary = MineralData.MINERALS[id]
				out.append({"id": id, "name": md["name"], "icon": DepositLib.item_icon(id),
					"desc": "Mined from a %s deposit with the mallet." % id,
					"count": "x%d" % n, "status": "%d %s" % [n, md["name"]], "mark": "",
					"use": "Not used for anything yet."})
	return out


func _refresh() -> void:
	for i in tab_labels.size():
		var on := i == page
		tab_labels[i].text = ("[%s]" if on else " %s ") % PAGE_TITLES[i]
		tab_labels[i].add_theme_color_override("font_color", Color(1.0, 0.85, 0.5) if on else Color(0.55, 0.52, 0.6))
	empty_label.text = "Nothing here yet." if entries.is_empty() else ""
	for i in slots.size():
		var s: Dictionary = slots[i]
		var has := i < entries.size()
		s["root"].visible = has
		if not has:
			continue
		var e: Dictionary = entries[i]
		s["icon"].texture = e["icon"]
		s["icon"].modulate = Color(1, 1, 1, 0.35) if e.get("locked", false) else Color.WHITE
		s["count"].text = e["count"]
		s["mark"].text = "●" if e["mark"] != "" else ""
		var box: StyleBoxFlat = s["style"]
		box.border_color = Color(1.0, 0.82, 0.35) if i == selected else (Color(0.4, 0.75, 0.4) if e["mark"] != "" else Color(0.3, 0.28, 0.36))
		box.bg_color = Color(0.26, 0.22, 0.16) if i == selected else Color(0.16, 0.14, 0.2)
	var action: String = {"tools": "Put in hand", "weapons": "Equip", "shields": "Equip / put away",
		"seeds": "Get ready to plant", "items": "About"}[PAGES[page]]
	if Game.using_pad:
		detail_hint.text = "Move: D-pad / left stick    Page: %s    %s: %s    Back: %s    Close: %s" % [
			Game.btn("page"), action, Game.btn("pick"), Game.btn("back"), Game.btn("inventory")]
	else:
		detail_hint.text = "Move: WASD    Page: Q / R or wheel    %s: E or click    Back: Esc or right-click    Close: I" % action
	if entries.is_empty():
		detail_icon.texture = null
		detail_name.text = ""
		detail_status.text = ""
		detail_desc.text = "Harvest crops, catch fish, or collect eggs and milk to fill your basket." if PAGES[page] == "items" else ""
		return
	var sel: Dictionary = entries[selected]
	detail_icon.texture = sel["icon"]
	detail_name.text = sel["name"] + ("   (%s)" % sel["mark"].to_lower() if sel["mark"] != "" else "")
	detail_status.text = feedback if feedback != "" else sel["status"]
	detail_status.add_theme_color_override("font_color", Color(1, 0.9, 0.5) if feedback != "" else Color(0.6, 0.95, 0.6))
	detail_desc.text = sel["desc"]
