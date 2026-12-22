extends Control
## The in-game menu (Esc, P, or Start): the inventory, save, load, or quit to
## the title. The game is paused while it's open. I (or Back/Select on a
## controller) opens it straight on the inventory.

const SaveSystem := preload("res://scripts/save_system.gd")
const MenuListScript := preload("res://scripts/menu_list.gd")
const InventoryScript := preload("res://scripts/inventory_screen.gd")
const TITLE_SCENE := "res://scenes/title.tscn"
const GAME_SCENE := "res://scenes/main.tscn"

var main: Node
var menu: Control
var inventory: Control
var opened_frame := -1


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
	inventory = InventoryScript.new()
	add_child(inventory)
	inventory.back_requested.connect(_main_page)
	inventory.close_requested.connect(close)


func open() -> void:
	visible = true
	opened_frame = Engine.get_process_frames()
	get_tree().paused = true
	_main_page()


## Opens the pause screen on the inventory.
func open_inventory(start_page := 0) -> void:
	open()
	_inventory_page(start_page)


func close() -> void:
	visible = false
	menu.visible = false
	inventory.close()
	get_tree().paused = false


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == opened_frame:
		return
	# Start / P closes it from anywhere (Esc is "back", handled by the pages).
	if Input.is_action_just_pressed("menu") and not Input.is_action_just_pressed("ui_cancel"):
		close()


func _inventory_page(start_page := 0) -> void:
	menu.visible = false
	inventory.main = main
	inventory.open(start_page)


func _main_page(text := "") -> void:
	inventory.close()
	var status := "%s   %s\nLv %d   HP %d/%d   SP %d/%d   Next level: %d XP" % [Game.date_text(), Game.clock_text(),
		Game.levels["farmer"], Game.party_hp["farmer"], Game.stat("farmer", "hp"), Game.party_sp["farmer"],
		Game.stat("farmer", "sp"), Game.xp_to_next("farmer")]
	menu.show_menu({"title": "Paused", "text": text if text != "" else status,
		"back": close, "options": [
			{"label": "Resume", "action": close},
			{"label": "Inventory", "action": _inventory_page.bind(0)},
			{"label": "Save game", "action": _slots_page.bind("save")},
			{"label": "Load game", "action": _slots_page.bind("load")},
			{"label": "Delete a save", "action": _slots_page.bind("delete")},
			{"label": "Controller buttons: %s" % Game.PAD_STYLE_NAMES[Game.pad_style_setting], "action": _next_pad_style},
			{"label": "Quit to title", "action": _confirm_quit},
		]})


## mode: "save", "load" or "delete". `text` replaces the usual instructions.
func _slots_page(mode: String, text := "") -> void:
	var opts: Array = []
	var actions := {"save": _save_to, "load": _load_from, "delete": _confirm_delete}
	for slot in range(1, SaveSystem.SLOTS + 1):
		var label := SaveSystem.describe(slot)
		if slot == Game.current_slot:
			label += "  *"
		var empty := not SaveSystem.exists(slot)
		opts.append({"label": label, "disabled": mode != "save" and empty, "action": actions[mode].bind(slot)})
	opts.append({"label": "Back", "action": _main_page})
	var titles := {"save": "Save game", "load": "Load game", "delete": "Delete a save"}
	var texts := {"save": "Choose a slot to save in. (* = the slot you're playing)",
		"load": "Choose a save to load. Unsaved progress will be lost.",
		"delete": "Choose a save to delete. (* = the slot you're playing)"}
	menu.show_menu({"title": titles[mode], "text": text if text != "" else texts[mode],
		"back": _main_page, "options": opts})


## Steps the controller button names through Automatic, Xbox, PlayStation, Switch.
func _next_pad_style() -> void:
	var i := Game.PAD_STYLES.find(Game.pad_style_setting)
	Game.set_pad_style(Game.PAD_STYLES[(i + 1) % Game.PAD_STYLES.size()])
	var shown := "from your controller" if Game.pad_style_setting == "auto" else "always"
	_main_page("Controller buttons: %s (%s)." % [Game.PAD_STYLE_NAMES[Game.pad_style_setting], shown])
	menu.selected = 5
	menu._refresh()


func _confirm_delete(slot: int) -> void:
	var text := "%s will be gone for good." % SaveSystem.describe(slot)
	if slot == Game.current_slot:
		text = "This is the farm you're playing. Its save goes, but you keep playing; it's saved again when you sleep."
	menu.show_menu({"title": "Delete slot %d?" % slot, "text": text,
		"back": _slots_page.bind("delete"), "options": [
			{"label": "No, keep it", "action": _slots_page.bind("delete")},
			{"label": "Yes, delete it", "action": _delete.bind(slot)},
		]})


func _delete(slot: int) -> void:
	SaveSystem.delete(slot)
	_slots_page("delete", "Slot %d deleted." % slot)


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
