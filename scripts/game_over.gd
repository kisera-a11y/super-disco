extends Control
## The game over screen, after losing a turn-based battle: with you gone,
## there's no one left to stand up for the town. Load your last save, or go
## back to the title screen.

const SaveSystem := preload("res://scripts/save_system.gd")
const MenuListScript := preload("res://scripts/menu_list.gd")
const PauseMenuScript := preload("res://scripts/pause_menu.gd")
const TITLE_SCENE := "res://scenes/title.tscn"

var menu: Control


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(960, 640)
	var dark := ColorRect.new()
	dark.size = size
	dark.color = Color(0.03, 0.0, 0.02, 0.92)
	add_child(dark)
	var title := Label.new()
	title.text = "GAME OVER"
	title.position = Vector2(0, 110)
	title.size = Vector2(960, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.85, 0.2, 0.2))
	add_child(title)
	var text := Label.new()
	text.text = "You have fallen... and with no one left to stand up for it, the town falls too."
	text.position = Vector2(120, 190)
	text.size = Vector2(720, 60)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 18)
	text.add_theme_color_override("font_color", Color(0.85, 0.82, 0.88))
	add_child(text)
	menu = MenuListScript.new()
	menu.rect = Rect2(280, 290, 400, 200)
	add_child(menu)
	menu.visible = false


## The save to go back to: the slot being played, or else the newest save.
static func last_save_slot() -> int:
	if Game.current_slot > 0 and SaveSystem.exists(Game.current_slot):
		return Game.current_slot
	return SaveSystem.latest_slot()


func open() -> void:
	visible = true
	var slot := last_save_slot()
	menu.show_menu({"title": "", "options": [
		{"label": "Load your last save" + (" (slot %d)" % slot if slot > 0 else ""), "disabled": slot == 0,
			"action": _load.bind(slot)},
		{"label": "Title screen", "action": _title},
	]})


func _load(slot: int) -> void:
	var data := SaveSystem.read(slot)
	if not data.is_empty():
		PauseMenuScript.load_save(get_tree(), slot, data)


func _title() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)
