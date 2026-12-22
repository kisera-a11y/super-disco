extends CanvasLayer
## On-screen status: clock, gold, health, tools, seeds and messages.

const PlayerScript := preload("res://scripts/player.gd")
const WeaponMenuScript := preload("res://scripts/weapon_menu.gd")
const SeedMenuScript := preload("res://scripts/seed_menu.gd")
const LivestockMenuScript := preload("res://scripts/livestock_menu.gd")
const DialogueScript := preload("res://scripts/dialogue_box.gd")
const PauseMenuScript := preload("res://scripts/pause_menu.gd")
const SLOT := 44.0
const AXE_ICON := preload("res://assets/sprites/tool_axe.png")
const FENCE_ICON := preload("res://assets/sprites/fence_rail.png")
const GATE_ICON := preload("res://assets/sprites/gate_closed.png")
const WALL_ICON := preload("res://assets/sprites/wall_rail.png")
const MALLET_ICON := preload("res://assets/sprites/tool_mallet.png")
const SCYTHE_ICON := preload("res://assets/sprites/tool_scythe.png")
const ROD_ICON := preload("res://assets/sprites/tool_rod.png")
const HOTBAR := Vector2(8, 585)

var player: Node
var top_label: Label
var bottom_label: Label
var message_label: Label
var message_time := 0.0
var weapon_menu: Control
var seed_menu: Control
var livestock_menu: Control
var dialogue: Control
var pause_menu: Control
## Hotbar slots (one per tool, then the shield): {panel, style, icon, count}.
var slots: Array[Dictionary] = []
var hint_label: Label
## The current story goal, under the top bar.
var objective_label: Label


func _ready() -> void:
	_make_panel(Rect2(0, 0, 960, 28))
	_make_panel(Rect2(0, 640 - 62, 960, 62))
	top_label = _make_label(Vector2(8, 4))
	for i in 10:
		var x := HOTBAR.x + i * (SLOT + 4) + (8 if i == 9 else 0)
		slots.append(_make_slot(Vector2(x, HOTBAR.y), "Shift" if i == 9 else str(i + 1)))
	Game.input_device_changed.connect(_update_hints)
	bottom_label = _make_label(Vector2(510, 584))
	hint_label = _make_label(Vector2(510, 612))
	hint_label.add_theme_font_size_override("font_size", 13)
	bottom_label.add_theme_font_size_override("font_size", 15)
	hint_label.add_theme_font_size_override("font_size", 13)
	hint_label.modulate = Color(0.85, 0.85, 0.85)
	_update_hints()
	objective_label = _make_label(Vector2(8, 30))
	objective_label.add_theme_font_size_override("font_size", 14)
	objective_label.modulate = Color(1.0, 0.92, 0.6)
	message_label = _make_label(Vector2(30, 52))
	message_label.size = Vector2(900, 30)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Long messages (the morning summary) wrap onto a second line.
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Game.message.connect(show_message)
	weapon_menu = WeaponMenuScript.new()
	add_child(weapon_menu)
	seed_menu = SeedMenuScript.new()
	add_child(seed_menu)
	livestock_menu = LivestockMenuScript.new()
	add_child(livestock_menu)
	dialogue = DialogueScript.new()
	add_child(dialogue)
	pause_menu = PauseMenuScript.new()
	add_child(pause_menu)


func _make_panel(rect: Rect2) -> void:
	var panel := ColorRect.new()
	panel.color = Color(0.05, 0.06, 0.12, 0.6)
	panel.position = rect.position
	panel.size = rect.size
	add_child(panel)


func _make_slot(pos: Vector2, key: String) -> Dictionary:
	var panel := Panel.new()
	panel.position = pos
	panel.size = Vector2(SLOT, SLOT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.08, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.position = Vector2(5, 5)
	icon.size = Vector2(SLOT - 10, SLOT - 10)
	panel.add_child(icon)
	var key_label := Label.new()
	key_label.text = key
	key_label.position = Vector2(3, -2)
	key_label.add_theme_font_size_override("font_size", 11)
	key_label.add_theme_constant_override("outline_size", 4)
	key_label.add_theme_color_override("font_outline_color", Color.BLACK)
	panel.add_child(key_label)
	var count := Label.new()
	count.position = Vector2(0, SLOT - 18)
	count.size = Vector2(SLOT - 3, 16)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_font_size_override("font_size", 12)
	count.add_theme_constant_override("outline_size", 4)
	count.add_theme_color_override("font_outline_color", Color.BLACK)
	panel.add_child(count)
	# Small picture in the top-right corner (the piece the Build tool will make).
	var badge := TextureRect.new()
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	badge.position = Vector2(SLOT - 25, 3)
	badge.size = Vector2(23, 23)
	panel.add_child(badge)
	return {"panel": panel, "style": style, "icon": icon, "count": count, "badge": badge, "key": key_label}


func _make_label(pos: Vector2) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_child(label)
	return label


func show_message(text: String) -> void:
	message_label.text = text
	message_time = 4.0


## True while a shop, chat or other menu is up.
func menu_open() -> bool:
	return dialogue.visible or seed_menu.visible or weapon_menu.visible or livestock_menu.visible or pause_menu.visible


func _process(delta: float) -> void:
	# Esc / P opens the pause menu (menus that are open use Esc to close).
	if Input.is_action_just_pressed("menu") and not menu_open():
		pause_menu.open()
	elif Input.is_action_just_pressed("inventory") and not menu_open():
		pause_menu.open_inventory()
	var raiders := get_tree().get_nodes_in_group("enemies").size()
	var hearts := "♥".repeat(Game.health) + "♡".repeat(Game.max_health - Game.health)
	var top := "%s %d   %s   %dG   %s" % [Game.season().capitalize(), Game.day_of_season(), Game.clock_text(), Game.gold, hearts]
	top += "   Wood: %d  Stone: %d" % [Game.wood, Game.stone]
	if not Game.animals.is_empty() or Game.fodder > 0:
		top += "   Fodder: %d" % Game.fodder
	top += "   Basket: %d   Bin: %dG" % [Game.produce_count(), Game.shipped_value]
	if raiders > 0:
		top += "   RAIDERS: %d" % raiders
	top_label.text = top
	objective_label.text = ("Goal: " + Game.objective) if Game.objective != "" else ""

	_update_hotbar()

	message_time = maxf(message_time - delta, 0.0)
	message_label.modulate.a = clampf(message_time, 0.0, 1.0)


func _build_icon(item: String) -> Texture2D:
	match item:
		"fence": return FENCE_ICON
		"gate": return GATE_ICON
		"wall": return WALL_ICON
		"house": return load("res://assets/sprites/house.png")
	return load("res://assets/sprites/%s.png" % Game.STRUCTURES[item]["sprite"])


func _build_text() -> String:
	var item := Game.build_item
	var site: Node = player._work_target()
	if site:
		return "%s: hammer the %s (%d/%d)" % [Game.btn("use"), site.display_name(), site.work, site.work_needed] \
			if site.state != "ruined" else "%s: rebuild the %s (%d wood)" % [Game.btn("use"), site.display_name(), site.rebuild_cost()]
	if item == "house":
		if Game.house_level + 1 >= Game.HOUSE_LEVELS.size():
			return "House fully expanded  (%s: next)" % Game.btn("cycle_seed")
		var next: Dictionary = Game.HOUSE_LEVELS[Game.house_level + 1]
		return "Expand house to %s (%d wood, have %d): face it  (%s)" % [next["name"], next["wood"], Game.wood, Game.btn("cycle_seed")]
	return "Build %s (%s)  (%s: next)" % [Game.build_name(item), Game.build_cost_text(item), Game.btn("cycle_seed")]


func _update_hotbar() -> void:
	var crop := Game.selected_crop
	var icons := [
		Game.tool_icon("hoe"),
		Game.tool_icon("can"),
		load("res://assets/sprites/seeds_%s.png" % crop),
		load("res://assets/sprites/weapon_%s.png" % Game.weapon),
		Game.tool_icon("axe"),
		MALLET_ICON,
		Game.tool_icon("mallet"),
		Game.tool_icon("scythe"),
		ROD_ICON,
		load("res://assets/sprites/shield_%s.png" % Game.shield) if Game.shield != "" else null,
	]
	for i in slots.size():
		var slot: Dictionary = slots[i]
		slot["icon"].texture = icons[i]
		var active: bool = i == player.tool or (i == 9 and player.blocking)
		slot["style"].border_color = Color(1.0, 0.8, 0.35) if active else Color(0.35, 0.3, 0.25)
		slot["count"].text = ""
	slots[2]["count"].text = "x%d" % Game.seeds[crop]
	slots[5]["count"].text = Game.build_cost_short(Game.build_item)
	slots[5]["badge"].texture = _build_icon(Game.build_item)
	slots[5]["icon"].position = Vector2(3, 14)
	slots[5]["icon"].size = Vector2(26, 26)

	var names := [Game.tool_name("hoe") + ": till soil", Game.tool_name("can") + ": water crops",
		"%s Seeds x%d  (%s: change type)" % [Game.crop_name(crop), Game.seeds[crop], Game.btn("cycle_seed")],
		Game.weapon_data()["name"] + "  (%s: switch)" % Game.btn("cycle_weapon"),
		Game.tool_name("axe") + ": chop trees and stumps, take down fences",
		_build_text(),
		Game.tool_name("mallet") + ": break rocks, flatten soil, take down walls",
		Game.tool_name("scythe") + ": cut down crops (harvests ripe ones)",
		"Fishing Rod: face the water and cast (%s)" % Game.btn("use")]
	bottom_label.text = names[player.tool]
	match player.fish_state:
		"wait":
			bottom_label.text = "Waiting for a bite...  (walk away to stop)"
		"bite":
			bottom_label.text = "A bite! Press %s!" % Game.btn("use")
		"reel":
			bottom_label.text = "Reeling it in..."
	if player.riding():
		bottom_label.text = "Riding %s  (F: get off)" % player.mount["name"]


## The controls line under the hotbar, and the shield slot's button, in the
## names of the device in use (keyboard or controller).
func _update_hints() -> void:
	var parts := [["use", "use"], ["interact", "act"], ["block", "block"], ["run", "run"], ["roll", "roll"],
		["ride", "ride"], ["inventory", "items"]]
	if not Game.using_pad:
		parts.insert(2, ["cycle_seed", "seed"])
		parts.insert(3, ["cycle_weapon", "weapon"])
	var text := ""
	for p in parts:
		text += "%s %s  " % [Game.btn(p[0]), p[1]]
	hint_label.text = text.strip_edges()
	# Longer button names (PlayStation's) get smaller text to fit the bar.
	for font_size in [13, 12, 11]:
		hint_label.add_theme_font_size_override("font_size", font_size)
		if hint_label.get_minimum_size().x <= 960 - hint_label.position.x - 6:
			break
	if slots.size() > 9:
		slots[9]["key"].text = Game.btn("block")
	for i in mini(slots.size(), 9):
		slots[i]["key"].text = "" if Game.using_pad else str(i + 1)
