extends Control
## The livestock catalog (a board inside the barn and the stable): buy chickens,
## horses and fodder, or sell a grown chicken.
## W/S or arrows pick, E buys (or sells), R buys 10 fodder, Esc or Space leaves.

signal closed
## Asked to put new animals in their building.
signal animals_changed

const ROW_HEIGHT := 60.0
const PANEL := Rect2(190, 40, 580, 540)
const ROWS := ["chicken", "cow", "horse", "fodder", "sell_chicken"]

var selected := 0
var opened_frame := -1
## Which buildings are standing: {"barn": bool, "stable": bool}. Set by main.
var homes := {}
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
	style.bg_color = Color(0.13, 0.1, 0.07, 0.96)
	style.border_color = Color(0.85, 0.65, 0.35)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	_label(panel, "Livestock Catalog", Vector2(20, 10), 22, Color(1.0, 0.8, 0.5))
	gold_label = _label(panel, "", Vector2(420, 14), 18, Color(1, 0.9, 0.4))
	var icons := ["animal_chicken", "animal_cow", "animal_horse", "hay_bale", "animal_hen"]
	for i in ROWS.size():
		var row := Control.new()
		row.position = Vector2(12, 50 + i * ROW_HEIGHT)
		panel.add_child(row)
		var highlight := ColorRect.new()
		highlight.size = Vector2(PANEL.size.x - 24, ROW_HEIGHT - 4)
		row.add_child(highlight)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/sprites/%s.png" % icons[i])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.position = Vector2(6, 4)
		icon.size = Vector2(64, ROW_HEIGHT - 12)
		row.add_child(icon)
		rows.append({
			"highlight": highlight,
			"name": _label(row, "", Vector2(84, 4), 17, Color.WHITE),
			"stats": _label(row, "", Vector2(84, 28), 13, Color(0.8, 0.8, 0.8)),
			"price": _label(row, "", Vector2(400, 8), 16, Color.WHITE),
			"owned": _label(row, "", Vector2(400, 30), 12, Color(0.75, 0.85, 1.0)),
		})
	desc_label = _label(panel, "", Vector2(20, PANEL.size.y - 84), 15, Color(0.95, 0.9, 0.8))
	desc_label.size = Vector2(PANEL.size.x - 40, 36)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	var hint := _label(panel, "", Vector2(20, PANEL.size.y - 30), 13, Color(0.7, 0.7, 0.7))
	var set_hint := func():
		hint.text = "%s choose    %s buy / sell    %s buy 10 fodder    %s leave" % [Game.btn("choose"),
			Game.btn("pick"), Game.btn("buy_more"), Game.btn("leave") if Game.using_pad else "Esc / Space"]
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
	_refresh()
	desc_label.text = "Animals arrive right away. Feed them every day and pet them (%s) to keep them happy. Happy animals give more." % Game.btn("interact")


func close() -> void:
	visible = false
	closed.emit()


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == opened_frame:
		return
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		selected = posmod(selected - 1, ROWS.size())
		_refresh()
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		selected = posmod(selected + 1, ROWS.size())
		_refresh()
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		choose(ROWS[selected])
	elif Input.is_action_just_pressed("buy_more") and ROWS[selected] == "fodder":
		buy_fodder(10)
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("use"):
		close()


## Acts on a row. Returns the message shown.
func choose(row: String) -> String:
	var text := ""
	match row:
		"fodder":
			text = buy_fodder(1)
		"sell_chicken":
			text = sell_chicken()
		_:
			text = buy_animal(row)
	_say(text)
	return text


func buy_animal(kind: String) -> String:
	var info: Dictionary = Game.ANIMALS[kind]
	var home: String = info["home"]
	if not homes.get(home, false):
		return "You need a %s to keep a %s. Build one first." % [home, info["name"].to_lower()]
	if not Game.has_room(home):
		return "Your %s is full (%d places)." % [home, Game.HOME_CAPACITY[home]]
	if Game.gold < info["price"]:
		return "A %s costs %dG." % [info["name"].to_lower(), info["price"]]
	Game.gold -= info["price"]
	var a := Game.add_animal(kind)
	animals_changed.emit()
	return "%s has arrived in your %s! Feed it at the trough every day." % [a["name"], home]


func buy_fodder(amount: int) -> String:
	var n := mini(amount, Game.gold / Game.FODDER_PRICE)
	if n <= 0:
		return "Fodder is %dG a bale." % Game.FODDER_PRICE
	Game.gold -= n * Game.FODDER_PRICE
	Game.fodder += n
	return "Bought %d fodder for %dG. (%d in storage)" % [n, n * Game.FODDER_PRICE, Game.fodder]


## Sells the first grown chicken.
func sell_chicken() -> String:
	for a in Game.animals:
		if a["kind"] == "chicken" and a["adult"]:
			Game.animals.erase(a)
			var price: int = Game.ANIMALS["chicken"]["sell"]
			Game.gold += price
			animals_changed.emit()
			return "Sold %s for %dG." % [a["name"], price]
	return "You have no grown chickens to sell."


func _say(text: String) -> void:
	desc_label.text = text
	Game.notify(text)
	_refresh()


func _refresh() -> void:
	gold_label.text = "Gold: %dG" % Game.gold
	for i in rows.size():
		var row: Dictionary = rows[i]
		var key: String = ROWS[i]
		row["highlight"].color = Color(0.85, 0.65, 0.35, 0.3) if i == selected else Color(1, 1, 1, 0.04)
		var price := 0
		match key:
			"chicken", "cow", "horse":
				var info: Dictionary = Game.ANIMALS[key]
				var home: String = info["home"]
				price = info["price"]
				row["name"].text = info["name"]
				if info["product"] == "":
					row["stats"].text = "%s. For riding (coming soon)." % home.capitalize()
				else:
					var product: Dictionary = Game.PRODUCTS[info["product"]]
					row["stats"].text = "%s. Gives %s (%dG) when fed." % [home.capitalize(), product["name"].to_lower(), product["sell"]]
				row["owned"].text = "%s: %d/%d" % [home.capitalize(), Game.home_used(home), Game.HOME_CAPACITY[home]] \
					if homes.get(home, false) else "Needs a %s" % home
			"fodder":
				price = Game.FODDER_PRICE
				row["name"].text = "Fodder"
				row["stats"].text = "Feeds one animal for a day."
				row["owned"].text = "In storage: %d" % Game.fodder
			"sell_chicken":
				price = -Game.ANIMALS["chicken"]["sell"]
				row["name"].text = "Sell a chicken"
				row["stats"].text = "A grown chicken fetches %dG." % Game.ANIMALS["chicken"]["sell"]
				var grown := 0
				for a in Game.animals:
					if a["kind"] == "chicken" and a["adult"]:
						grown += 1
				row["owned"].text = "Grown chickens: %d" % grown
		var price_label: Label = row["price"]
		price_label.text = "%dG" % price if price >= 0 else "+%dG" % -price
		price_label.add_theme_color_override("font_color",
			Color(0.6, 1.0, 0.6) if price < 0 else (Color(1, 0.9, 0.4) if Game.gold >= price else Color(0.7, 0.4, 0.4)))
