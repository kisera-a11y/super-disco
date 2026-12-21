extends CanvasLayer
## On-screen status: clock, gold, health, tools, seeds and messages.

const PlayerScript := preload("res://scripts/player.gd")
const WeaponMenuScript := preload("res://scripts/weapon_menu.gd")

var player: Node
var top_label: Label
var bottom_label: Label
var message_label: Label
var message_time := 0.0
var weapon_menu: Control


func _ready() -> void:
	_make_panel(Rect2(0, 0, 960, 28))
	_make_panel(Rect2(0, 640 - 62, 960, 62))
	top_label = _make_label(Vector2(8, 4))
	bottom_label = _make_label(Vector2(8, 640 - 58))
	message_label = _make_label(Vector2(0, 40))
	message_label.size = Vector2(960, 30)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Game.message.connect(show_message)
	weapon_menu = WeaponMenuScript.new()
	add_child(weapon_menu)


func _make_panel(rect: Rect2) -> void:
	var panel := ColorRect.new()
	panel.color = Color(0.05, 0.06, 0.12, 0.6)
	panel.position = rect.position
	panel.size = rect.size
	add_child(panel)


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


func _process(delta: float) -> void:
	var raiders := get_tree().get_nodes_in_group("enemies").size()
	var hearts := "♥".repeat(Game.health) + "♡".repeat(Game.max_health - Game.health)
	var top := "Day %d   %s   %dG   %s" % [Game.day, Game.clock_text(), Game.gold, hearts]
	top += "   Basket: %d   Bin: %dG" % [Game.produce_count(), Game.shipped_value]
	if raiders > 0:
		top += "   RAIDERS: %d" % raiders
	top_label.text = top

	var tools := []
	for i in PlayerScript.TOOL_NAMES.size():
		var name: String = PlayerScript.TOOL_NAMES[i]
		if i == PlayerScript.Tool.SWORD:
			name = Game.weapon_data()["name"]
		if i == PlayerScript.Tool.SEEDS:
			name = "%s Seeds x%d" % [Game.crop_name(Game.selected_crop), Game.seeds[Game.selected_crop]]
		tools.append(("[%d %s]" if i == player.tool else " %d %s ") % [i + 1, name])
	var shield_text := "  Shield: %s" % Game.shield_data()["name"] if Game.shield != "" else ""
	bottom_label.text = "  ".join(tools) + shield_text
	bottom_label.text += "\nMove WASD/Arrows  Use Space/J  Interact E/K  Tools 1-4/Tab  Seed Q  Weapon R  Block Shift/L"

	message_time = maxf(message_time - delta, 0.0)
	message_label.modulate.a = clampf(message_time, 0.0, 1.0)
