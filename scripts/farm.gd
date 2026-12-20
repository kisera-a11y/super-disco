extends Node2D
## The farm field: a grid of soil tiles that can be tilled, watered and planted.

const TILE := 32
## Field area in tile coordinates.
const FIELD := Rect2i(7, 7, 16, 9)
const DIRT := preload("res://assets/sprites/dirt.png")

## Vector2i -> {"tilled": bool, "watered": bool, "crop": String, "age": int}
var tiles := {}
## Tile the player is currently facing (highlighted).
var cursor_cell := Vector2i(-1, -1)


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR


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
		var r := Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))
		if t["tilled"]:
			var soil := Color(0.5, 0.36, 0.26) if t["watered"] else Color(0.85, 0.7, 0.55)
			draw_texture_rect(DIRT, r.grow(-1), true, soil)
			for i in 3:
				var y := r.position.y + 8 + i * 8
				draw_line(Vector2(r.position.x + 5, y), Vector2(r.end.x - 5, y), Color(0.25, 0.15, 0.08, 0.5), 2.0)
		if t["crop"] != "":
			_draw_crop(cell_center(cell), t["crop"], t["age"])

	if in_field(cursor_cell):
		var cr := Rect2(Vector2(cursor_cell) * TILE, Vector2(TILE, TILE))
		draw_rect(cr.grow(-1), Color(1, 1, 1, 0.8), false, 2.0)


func _draw_crop(c: Vector2, crop: String, age: int) -> void:
	var data: Dictionary = Game.CROPS[crop]
	var leaf := Color(0.25, 0.7, 0.25)
	if age == 0:
		for off in [Vector2(-6, 2), Vector2(0, -3), Vector2(6, 2)]:
			draw_circle(c + off, 2.0, Color(0.9, 0.85, 0.6))
		return
	var p := clampf(float(age) / data["days"], 0.0, 1.0)
	if p < 1.0:
		var h := 4.0 + 10.0 * p
		draw_line(c + Vector2(0, 8), c + Vector2(0, 8 - h), leaf, 2.0)
		draw_circle(c + Vector2(-3, 8 - h), 2.0 + 3.0 * p, leaf)
		draw_circle(c + Vector2(3, 8 - h), 2.0 + 3.0 * p, leaf)
		return
	# Ripe.
	match crop:
		"corn":
			draw_line(c + Vector2(0, 12), c + Vector2(0, -12), leaf.darkened(0.2), 3.0)
			draw_circle(c + Vector2(-6, 0), 4, leaf)
			draw_rect(Rect2(c + Vector2(1, -9), Vector2(7, 14)), data["color"])
		_:
			draw_circle(c + Vector2(-5, -6), 5, leaf)
			draw_circle(c + Vector2(5, -6), 5, leaf)
			draw_circle(c + Vector2(0, 4), 8, data["color"])
	# Sparkle so ripe crops stand out.
	draw_circle(c + Vector2(9, -10), 2.0, Color(1, 1, 0.7))
