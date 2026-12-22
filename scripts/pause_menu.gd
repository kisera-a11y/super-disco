extends Control
## The in-game menu (Esc or P): resume, save, load, or quit to the title.
## The game is paused while it's open.

const SaveSystem := preload("res://scripts/save_system.gd")
const MenuListScript := preload("res://scripts/menu_list.gd")
const TITLE_SCENE := "res://scenes/title.tscn"
const GAME_SCENE := "res://scenes/main.tscn"

var main: Node
var menu: Control


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(960, 640)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.size = size
	add_child(dim)
	menu = MenuListScript.new()
	add_child(menu)


func open() -> void:
	visible = true
	get_tree().paused = true
	_main_page()


func close() -> void:
	visible = false
	menu.visible = false
	get_tree().paused = false


func _main_page(text := "") -> void:
	menu.show_menu({"title": "Paused", "text": text if text != "" else Game.date_text() + "   " + Game.clock_text(),
		"back": close, "options": [
			{"label": "Resume", "action": close},
			{"label": "Save game", "action": _slots_page.bind("save")},
			{"label": "Load game", "action": _slots_page.bind("load")},
			{"label": "Quit to title", "action": _confirm_quit},
		]})


func _slots_page(mode: String) -> void:
	var opts: Array = []
	for slot in range(1, SaveSystem.SLOTS + 1):
		var label := SaveSystem.describe(slot)
		if slot == Game.current_slot:
			label += "  *"
		var empty := not SaveSystem.exists(slot)
		opts.append({"label": label, "disabled": mode == "load" and empty,
			"action": (_save_to if mode == "save" else _load_from).bind(slot)})
	opts.append({"label": "Back", "action": _main_page})
	var text := "Choose a slot to save in. (* = the slot you're playing)" if mode == "save" \
		else "Choose a save to load. Unsaved progress will be lost."
	menu.show_menu({"title": "Save game" if mode == "save" else "Load game", "text": text,
		"back": _main_page, "options": opts})


func _save_to(slot: int) -> void:
	if SaveSystem.exists(slot) and slot != Game.current_slot:
		menu.show_menu({"title": "Overwrite?", "text": "Slot %d already has a save. Replace it?" % slot,
			"back": _slots_page.bind("save"), "options": [
				{"label": "Yes, save over it", "action": _do_save.bind(slot)},
				{"label": "No", "action": _slots_page.bind("save")},
			]})
	else:
		_do_save(slot)


func _do_save(slot: int) -> void:
	var problem := SaveSystem.save_game(main, slot)
	_main_page("Saved in slot %d." % slot if problem == "" else problem)


func _load_from(slot: int) -> void:
	var data := SaveSystem.read(slot)
	if data.is_empty():
		_main_page("That save couldn't be read.")
		return
	load_save(get_tree(), slot, data)


func _confirm_quit() -> void:
	menu.show_menu({"title": "Quit to title?", "text": "Anything since your last save will be lost.",
		"back": _main_page, "options": [
			{"label": "Quit to title", "action": _quit},
			{"label": "Keep playing", "action": _main_page},
		]})


func _quit() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)


## Starts the game from save `data` (from `slot`): Game's variables now, the
## world once the game scene has been made.
static func load_save(tree: SceneTree, slot: int, data: Dictionary) -> void:
	Game.import_state(data["game"])
	Game.pending_load = data
	Game.current_slot = slot
	tree.paused = false
	tree.change_scene_to_file(GAME_SCENE)
