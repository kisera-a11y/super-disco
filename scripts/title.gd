extends Control
## The title screen: continue the latest save, start a new farm in a slot,
## load a save, or quit.

const SaveSystem := preload("res://scripts/save_system.gd")
const PauseMenuScript := preload("res://scripts/pause_menu.gd")
const MenuListScript := preload("res://scripts/menu_list.gd")
const GAME_SCENE := "res://scenes/main.tscn"

var menu: Control
var scene: Node2D
var time := 0.0
var farmer: Sprite2D


func _ready() -> void:
	size = Vector2(960, 640)
	_build_scene()
	var title := _label("Super Disco Farm", Vector2(0, 46), 56, Color(1.0, 0.88, 0.5))
	title.size.x = size.x
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color(0.18, 0.1, 0.05))
	var sub := _label("Grow it. Build it. Defend it.", Vector2(0, 122), 20, Color(1, 1, 1))
	sub.size.x = size.x
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_constant_override("outline_size", 6)
	sub.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.1))
	menu = MenuListScript.new()
	menu.rect = Rect2(270, 330, 420, 280)
	add_child(menu)
	main_page()


func _label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


## A little farm behind the menu, drawn from the game's own sprites.
func _build_scene() -> void:
	var grass := TextureRect.new()
	grass.texture = load("res://assets/sprites/grass.png")
	grass.stretch_mode = TextureRect.STRETCH_TILE
	grass.size = size
	add_child(grass)
	scene = Node2D.new()
	scene.scale = Vector2(1.5, 1.5)
	add_child(scene)
	var road := TextureRect.new()
	road.texture = load("res://assets/sprites/dirt.png")
	road.stretch_mode = TextureRect.STRETCH_TILE
	road.position = Vector2(0, 194)
	road.size = Vector2(640, 22)
	scene.add_child(road)
	for x in range(24, 152, 32):
		for y in range(236, 332, 32):
			_sprite("soil_wet" if (x / 32 + y / 32) % 3 == 0 else "soil_dry", Vector2(x + 16, y + 32))
	var items := [
		["tree_pine", Vector2(200, 90)], ["tree_round", Vector2(250, 70)], ["tree_big", Vector2(390, 80)],
		["tree_pine_small", Vector2(440, 96)], ["tree_round", Vector2(620, 120)],
		["house", Vector2(90, 190)], ["barn", Vector2(548, 190)],
		["flower_bush", Vector2(176, 192)], ["barrel", Vector2(470, 192)], ["lamp", Vector2(210, 196)],
		["pond", Vector2(575, 425)], ["bush_round", Vector2(170, 330)], ["flowers_a", Vector2(60, 400)],
		["flowers_b", Vector2(150, 410)], ["bush", Vector2(470, 410)],
		["animal_cow", Vector2(520, 300)], ["animal_hen", Vector2(470, 262)], ["animal_chick", Vector2(486, 270)],
		["animal_horse", Vector2(590, 270)],
	]
	for it in items:
		_sprite(it[0], it[1])
	farmer = _sprite("player/walk4_0", Vector2(92, 300))


func _sprite(sprite_name: String, base: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % sprite_name)
	s.position = base
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	scene.add_child(s)
	return s


func _process(delta: float) -> void:
	time += delta
	farmer.position.y = 300 - absf(sin(time * 2.0)) * 2.0


func main_page() -> void:
	var latest := SaveSystem.latest_slot()
	var cont := "Continue"
	if latest > 0:
		var data := SaveSystem.read(latest)
		if not data.is_empty():
			cont += "   (%s)" % data["summary"]["date"]
	menu.show_menu({"title": "", "text": "", "options": [
		{"label": cont, "action": load_slot.bind(latest), "disabled": latest == 0},
		{"label": "New game", "action": slots_page.bind("new")},
		{"label": "Load game", "action": slots_page.bind("load"), "disabled": latest == 0},
		{"label": "Delete save", "action": slots_page.bind("delete"), "disabled": latest == 0},
		{"label": "Quit", "action": func(): get_tree().quit()},
	]})


## mode: "new", "load" or "delete". `text` replaces the usual instructions.
func slots_page(mode: String, text := "") -> void:
	var opts: Array = []
	var actions := {"new": new_game, "load": load_slot, "delete": confirm_delete}
	for slot in range(1, SaveSystem.SLOTS + 1):
		var empty := not SaveSystem.exists(slot)
		opts.append({"label": SaveSystem.describe(slot), "disabled": mode != "new" and empty,
			"action": actions[mode].bind(slot)})
	opts.append({"label": "Back", "action": main_page})
	var titles := {"new": "New game", "load": "Load game", "delete": "Delete save"}
	var texts := {"new": "Choose a slot for your new farm.", "load": "Choose a save to load.",
		"delete": "Choose a save to delete."}
	menu.show_menu({"title": titles[mode], "text": text if text != "" else texts[mode],
		"back": main_page, "options": opts})


func confirm_delete(slot: int) -> void:
	menu.show_menu({"title": "Delete this save?",
		"text": "%s will be gone for good. This can't be undone." % SaveSystem.describe(slot),
		"back": slots_page.bind("delete"), "options": [
			{"label": "No, keep it", "action": slots_page.bind("delete")},
			{"label": "Yes, delete it", "action": delete_slot.bind(slot)},
		]})


func delete_slot(slot: int) -> void:
	SaveSystem.delete(slot)
	if SaveSystem.latest_slot() == 0:
		main_page()
	else:
		slots_page("delete", "Slot %d deleted." % slot)


func new_game(slot: int) -> void:
	if SaveSystem.exists(slot):
		menu.show_menu({"title": "Replace this save?",
			"text": "Slot %d already has a farm. It will be replaced the first time you save." % slot,
			"back": slots_page.bind("new"), "options": [
				{"label": "Start a new farm here", "action": start_new.bind(slot)},
				{"label": "Back", "action": slots_page.bind("new")},
			]})
	else:
		start_new(slot)


func start_new(slot: int) -> void:
	Game.reset()
	Game.pending_load = {}
	Game.current_slot = slot
	get_tree().change_scene_to_file(GAME_SCENE)


func load_slot(slot: int) -> void:
	var data := SaveSystem.read(slot)
	if data.is_empty():
		menu.show_menu({"title": "Can't load", "text": "The save in slot %d couldn't be read." % slot,
			"back": main_page, "options": [{"label": "Back", "action": main_page}]})
		return
	PauseMenuScript.load_save(get_tree(), slot, data)
