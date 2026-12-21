extends Node2D
## The farm field: a grid of soil tiles that can be tilled, watered and planted.

const TILE := 32
## Field area in tile coordinates.
const FIELD := Rect2i(7, 7, 16, 9)
const SOIL_DRY := preload("res://assets/sprites/soil_dry.png")
const SOIL_WET := preload("res://assets/sprites/soil_wet.png")
## Watered soil and crops are drawn a bit darker.
const WET_TINT := Color(0.78, 0.72, 0.72)

## Vector2i -> {"tilled": bool, "watered": bool, "crop": String, "age": int}
var tiles := {}
## Tile the player is currently facing (highlighted).
var cursor_cell := Vector2i(-1, -1)
## "crop:stage" -> growth texture, loaded up front (textures first loaded
## mid-draw can render blank until the next redraw).
var crop_textures := {}


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	for crop in Game.CROP_ORDER:
		for i in Game.CROPS[crop]["stages"]:
			crop_textures["%s:%d" % [crop, i]] = load("res://assets/sprites/crop_%s_%d.png" % [crop, i])


func world_to_cell(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / TILE), floori(pos.y / TILE))


func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2(TILE, TILE) * 0.5


func in_field(cell: Vector2i) -> bool:
	return FIELD.has_point(cell)


func _tile(cell: Vector2i) -> Dictionary:
	if not tiles.has(cell):
		tiles[cell] = {"tilled": false, "watered": false, "crop": "", "age": 0}
	return tiles[cell]


func till(cell: Vector2i) -> bool:
	if not in_field(cell):
		return false
	var t := _tile(cell)
	if t["tilled"]:
		return false
	t["tilled"] = true
	queue_redraw()
	return true


func water(cell: Vector2i) -> bool:
	if not in_field(cell):
		return false
	var t := _tile(cell)
	if not t["tilled"] or t["watered"]:
		return false
	t["watered"] = true
	queue_redraw()
	return true


func plant(cell: Vector2i, crop: String) -> bool:
	if not in_field(cell):
		return false
	var t := _tile(cell)
	if not t["tilled"] or t["crop"] != "":
		return false
	t["crop"] = crop
	t["age"] = 0
	queue_redraw()
	return true


func has_crop(cell: Vector2i) -> bool:
	return tiles.has(cell) and tiles[cell]["crop"] != ""


func is_ripe(cell: Vector2i) -> bool:
	if not has_crop(cell):
		return false
	var t: Dictionary = tiles[cell]
	return t["age"] >= Game.CROPS[t["crop"]]["days"]


## Returns the harvested crop id, or "" if nothing was ripe.
func harvest(cell: Vector2i) -> String:
	if not is_ripe(cell):
		return ""
	var t: Dictionary = tiles[cell]
	var crop: String = t["crop"]
	t["crop"] = ""
	t["age"] = 0
	queue_redraw()
	return crop


func destroy_crop(cell: Vector2i) -> void:
	if has_crop(cell):
		tiles[cell]["crop"] = ""
		tiles[cell]["age"] = 0
		queue_redraw()


func crop_cells() -> Array:
	var out := []
	for cell in tiles:
		if tiles[cell]["crop"] != "":
			out.append(cell)
	return out


## Nearest planted cell to `pos`, or null when the field is empty.
func nearest_crop(pos: Vector2) -> Variant:
	var best: Variant = null
	var best_d := INF
	for cell in crop_cells():
		var d := pos.distance_squared_to(cell_center(cell))
		if d < best_d:
			best_d = d
			best = cell
	return best


## Overnight: watered crops grow one day, all soil dries out.
func advance_day() -> void:
	for cell in tiles:
		var t: Dictionary = tiles[cell]
		if t["crop"] != "" and t["watered"] and not is_ripe(cell):
			t["age"] += 1
		t["watered"] = false
	queue_redraw()


func set_cursor(cell: Vector2i) -> void:
	if cell != cursor_cell:
		cursor_cell = cell
		queue_redraw()


func _draw() -> void:
	var field_rect := Rect2(Vector2(FIELD.position) * TILE, Vector2(FIELD.size) * TILE)
	draw_rect(field_rect, Color(0.2, 0.35, 0.1, 0.25))
	draw_rect(field_rect.grow(2), Color(0.45, 0.33, 0.2, 0.8), false, 3.0)

	for cell in tiles:
		var t: Dictionary = tiles[cell]
		if t["tilled"] and t["crop"] == "":
			var r := Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))
			draw_texture_rect(SOIL_WET if t["watered"] else SOIL_DRY, r, false)
	# Crops back-to-front, so tall plants overlap the row behind them.
	var planted := crop_cells()
	planted.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for cell in planted:
		_draw_crop(cell, tiles[cell])

	if in_field(cursor_cell):
		var cr := Rect2(Vector2(cursor_cell) * TILE, Vector2(TILE, TILE))
		draw_rect(cr.grow(-1), Color(1, 1, 1, 0.8), false, 2.0)


## Draws a crop's growth sprite (which includes its own soil) on its tile.
func _draw_crop(cell: Vector2i, t: Dictionary) -> void:
	var crop: String = t["crop"]
	var tex := crop_texture(crop, t["age"])
	# Soil square sits on the tile; taller plants stick up above it.
	var bottom := Vector2(cell_center(cell).x, (cell.y + 1) * TILE)
	var pos := bottom - Vector2(tex.get_width() / 2.0, tex.get_height())
	draw_texture(tex, pos.round(), WET_TINT if t["watered"] else Color.WHITE)
	if is_ripe(cell):
		# Sparkle so ripe crops stand out.
		var c := cell_center(cell) + Vector2(11, -12)
		draw_line(c - Vector2(3, 0), c + Vector2(3, 0), Color(1, 1, 0.75), 1.5)
		draw_line(c - Vector2(0, 3), c + Vector2(0, 3), Color(1, 1, 0.75), 1.5)


func crop_texture(crop: String, age: int) -> Texture2D:
	return crop_textures["%s:%d" % [crop, Game.crop_stage(crop, age)]]
