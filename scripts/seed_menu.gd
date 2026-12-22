extends Control
## Tessa's seed shop: pick a crop to buy seed packets for.
## W/S or arrows pick, E buys one, R buys five, Esc or Space leaves.
## The crop you pick also becomes the seed type you plant.

signal closed

const ROW_HEIGHT := 50.0
const PANEL := Rect2(190, 40, 580, 520)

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
	style.bg_color = Color(0.1, 0.12, 0.08, 0.96)
	style.border_color = Color(0.55, 0.8, 0.4)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	_label(panel, "Tessa's Seeds", Vector2(20, 10), 22, Color(0.7, 1.0, 0.55))
	gold_label = _label(panel, "", Vector2(420, 14), 18, Color(1, 0.9, 0.4))

	for i in Game.CROP_ORDER.size():
		var crop: String = Game.CROP_ORDER[i]
		var row := Control.new()
		row.position = Vector2(12, 50 + i * ROW_HEIGHT)
		panel.add_child(row)
		var highlight := ColorRect.new()
		highlight.size = Vector2(PANEL.size.x - 24, ROW_HEIGHT - 4)
		row.add_child(highlight)
		for j in 2:
			var icon := TextureRect.new()
			icon.texture = load("res://assets/sprites/%s_%s.png" % [["seeds", "produce"][j], crop])
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.position = Vector2(6 + j * 36, 4)
			icon.size = Vector2(32, ROW_HEIGHT - 12)
			row.add_child(icon)
		rows.append({
			"highlight": highlight,
			"name": _label(row, "", Vector2(84, 3), 17, Color.WHITE),
			"stats": _label(row, "", Vector2(84, 24), 13, Color(0.8, 0.8, 0.8)),
			"price": _label(row, "", Vector2(380, 6), 16, Color.WHITE),
			"owned": _label(row, "", Vector2(380, 26), 12, Color(0.75, 0.85, 1.0)),
		})

	desc_label = _label(panel, "", Vector2(20, PANEL.size.y - 64), 15, Color(0.92, 0.95, 0.8))
	var hint := _label(panel, "", Vector2(20, PANEL.size.y - 34), 13, Color(0.7, 0.7, 0.7))
	var set_hint := func():
		hint.text = "%s choose    %s buy 1    %s buy 5    %s leave" % [Game.btn("choose"), Game.btn("pick"),
			Game.btn("buy_more"), Game.btn("leave") if Game.using_pad else "Esc / Space"]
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
	selected = Game.CROP_ORDER.find(Game.selected_crop)
	_refresh()
	if Game.season() == "winter":
		desc_label.text = "Tessa: \"Nothing grows in winter. Come back in spring for seeds!\""
	else:
		desc_label.text = "Tessa: \"Fresh %s seeds! Water them every day and they'll grow.\"" % Game.season()


func close() -> void:
	visible = false
	closed.emit()


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == opened_frame:
		return
	var count := Game.CROP_ORDER.size()
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		selected = posmod(selected - 1, count)
		_refresh()
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		selected = posmod(selected + 1, count)
		_refresh()
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		buy(Game.CROP_ORDER[selected], 1)
	elif Input.is_action_just_pressed("buy_more"):
		buy(Game.CROP_ORDER[selected], 5)
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("use"):
		close()


## Buys up to `amount` packets (as many as you can afford). Returns how many.
func buy(crop: String, amount: int) -> int:
	if not Game.in_season(crop):
		_refresh()
		_say("Tessa: \"%s seeds only grow in %s. I'll have them then!\"" % [Game.crop_name(crop), Game.crop_seasons_text(crop)])
		return 0
	var cost: int = Game.CROPS[crop]["seed_cost"]
	var n := mini(amount, Game.gold / cost)
	Game.selected_crop = crop
	if n <= 0:
		_refresh()
		_say("Tessa: \"%s seeds are %dG each. Come back when you can afford them!\"" % [Game.crop_name(crop), cost])
		return 0
	Game.gold -= n * cost
	Game.seeds[crop] += n
	_refresh()
	_say("Bought %d %s seed%s for %dG." % [n, Game.crop_name(crop), "s" if n > 1 else "", n * cost])
	return n


func _say(text: String) -> void:
	desc_label.text = text
	Game.notify(text)


func _refresh() -> void:
	gold_label.text = "Gold: %dG" % Game.gold
	for i in rows.size():
		var crop: String = Game.CROP_ORDER[i]
		var data: Dictionary = Game.CROPS[crop]
		var row: Dictionary = rows[i]
		row["highlight"].color = Color(0.55, 0.8, 0.4, 0.3) if i == selected else Color(1, 1, 1, 0.04)
		row["name"].text = data["name"]
		var ok := Game.in_season(crop)
		row["stats"].text = "%d days   Sells %dG   %s" % [data["days"], data["sell"],
			", ".join(data["seasons"].map(func(x): return x.capitalize()))]
		var price: Label = row["price"]
		price.text = "%dG" % data["seed_cost"] if ok else "Out of season"
		price.add_theme_color_override("font_color",
			Color(0.55, 0.55, 0.55) if not ok else (Color(1, 0.9, 0.4) if Game.gold >= data["seed_cost"] else Color(0.7, 0.4, 0.4)))
		row["name"].modulate = Color.WHITE if ok else Color(0.6, 0.6, 0.6)
		row["owned"].text = "You have %d" % Game.seeds[crop] if Game.seeds[crop] > 0 else ""
