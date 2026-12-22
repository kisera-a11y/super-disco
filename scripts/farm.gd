extends Node2D
## The farm plot: soil tiles that can be tilled, watered and planted. You can
## till any open ground in the homestead, so the plot grows as you play.

const TILE := 32
## The homestead (the first screen around the house), in tiles: where the hoe works.
const HOMESTEAD := Rect2i(1, 1, 29, 19)
## Watered soil and crops are drawn a bit darker.
const WET_TINT := Color(0.78, 0.72, 0.72)

## Vector2i -> {"tilled": bool, "watered": bool, "crop": String, "age": int}
var tiles := {}
## Tile the player is currently facing (highlighted).
var cursor_cell := Vector2i(-1, -1)
## "crop:stage" -> growth texture, loaded up front (textures first loaded
## mid-draw can render blank until the next redraw).
var crop_textures := {}
## Ground the hoe can't break, in pixels (the dirt roads). Set by main.
var no_till: Array = []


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
	return HOMESTEAD.has_point(cell)


## Why `cell` can't be tilled, or "" if it can (already tilled counts as fine).
func till_problem(cell: Vector2i) -> String:
	if not in_field(cell):
		return "You can only till the homestead, the land around your house."
	if tiles.has(cell) and tiles[cell]["tilled"]:
		return ""
	var r := Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))
	for road in no_till:
		if r.grow(-4).intersects(road):
			return "The hoe won't break up the road."
	# Anything solid on the tile: buildings, trees, rocks, fences, the pond, the well...
	var query := PhysicsShapeQueryParameters2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE - 8, TILE - 8)
	query.shape = box
	query.transform = Transform2D(0, r.get_center())
	query.collision_mask = 1 | 8
	if not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
		return "Something's in the way of the hoe."
	return ""


func _tile(cell: Vector2i) -> Dictionary:
	if not tiles.has(cell):
		tiles[cell] = {"tilled": false, "watered": false, "crop": "", "age": 0}
	return tiles[cell]


func till(cell: Vector2i) -> bool:
	if till_problem(cell) != "":
		return false
	var t := _tile(cell)
	if t["tilled"]:
		return false
	t["tilled"] = true
	queue_redraw()
	return true


## Pounds empty tilled soil back to grass. Returns false if there's nothing to
## flatten (or a crop is growing there).
func flatten(cell: Vector2i) -> bool:
	if not tiles.has(cell) or not tiles[cell]["tilled"] or tiles[cell]["crop"] != "":
		return false
	tiles.erase(cell)
	queue_redraw()
	return true


func water(cell: Vector2i) -> bool:
	if not tiles.has(cell):
		return false
	var t := _tile(cell)
	if not t["tilled"] or t["watered"]:
		return false
	t["watered"] = true
	queue_redraw()
	return true


func plant(cell: Vector2i, crop: String) -> bool:
	if not tiles.has(cell):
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


## New season: crops that can't grow in it wither away (the soil stays tilled).
## Returns how many withered.
func wither_out_of_season() -> int:
	var n := 0
	for cell in tiles:
		var t: Dictionary = tiles[cell]
		if t["crop"] != "" and not Game.in_season(t["crop"]):
			t["crop"] = ""
			t["age"] = 0
			n += 1
	queue_redraw()
	return n


func set_cursor(cell: Vector2i) -> void:
	if cell != cursor_cell:
		cursor_cell = cell
		queue_redraw()


## This season's tilled soil, dry and watered.
var soil_dry: Texture2D
var soil_wet: Texture2D


func _draw() -> void:
	# Marker stakes along the homestead's edge, where the hoe stops working.
	var home := Rect2(Vector2(HOMESTEAD.position) * TILE, Vector2(HOMESTEAD.size) * TILE)
	for y in range(int(home.position.y) + 16, int(home.end.y), 64):
		_draw_stake(Vector2(home.end.x, y))
	for x in range(int(home.position.x) + 16, int(home.end.x), 64):
		_draw_stake(Vector2(x, home.end.y))

	# Tilled soil, in this season's look (tools/slice_ground.py). Kept in
	# members: a texture only held during _draw is freed before it's shown.
	soil_dry = Game.season_texture("soil_dry")
	soil_wet = Game.season_texture("soil_wet")
	for cell in tiles:
		var t: Dictionary = tiles[cell]
		if t["tilled"] and t["crop"] == "":
			var r := Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))
			draw_texture_rect(soil_wet if t["watered"] else soil_dry, r, false)
	# Crops back-to-front, so tall plants overlap the row behind them.
	var planted := crop_cells()
	planted.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for cell in planted:
		_draw_crop(cell, tiles[cell])

	if in_field(cursor_cell):
		var cr := Rect2(Vector2(cursor_cell) * TILE, Vector2(TILE, TILE))
		draw_rect(cr.grow(-1), Color(1, 1, 1, 0.8), false, 2.0)


func _draw_stake(p: Vector2) -> void:
	draw_line(p + Vector2(0, 5), p - Vector2(0, 7), Color(0.35, 0.22, 0.1), 3.0)
	draw_line(p - Vector2(0, 7), p - Vector2(0, 10), Color(0.9, 0.85, 0.6), 3.0)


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
