extends Node2D
## The town, painted: the concept painting is the ground, town_walk.png says
## where you can walk (it becomes the walls, and the grid townsfolk and
## bandits find their way on), plus the market stalls, hidden treasure chests
## and the tree canopies you walk behind on the hidden paths.
##
## Positions in Layout (town_layout.gd, made by tools/build_town.py) are game
## pixels from the town's top-left corner, which sits at main.TOWN_ORIGIN.

const Layout := preload("res://scripts/town_layout.gd")
const MAP := preload("res://assets/maps/town_map.png")
const WALK := preload("res://assets/maps/town_walk.png")

## Market stalls on the square. days: weekdays they open (0 = Monday).
const STALLS := {
	"builder": {"name": "Builder's Stall", "days": [1, 4], "from": 8 * 60, "to": 16 * 60,
		"hello": "Timber and stone, cut and ready! Saves you a day of chopping.",
		"goods": [{"label": "10 wood", "price": 60, "give": {"wood": 10}},
			{"label": "10 stone", "price": 80, "give": {"stone": 10}}]},
	"market": {"name": "Market Stall", "days": [2, 5], "from": 8 * 60, "to": 16 * 60,
		"hello": "Fresh from the valley farms! Something warm, or feed for your animals?",
		"goods": [{"label": "Hearty stew (restores health)", "price": 40, "give": {"heal": true}},
			{"label": "5 fodder", "price": 40, "give": {"fodder": 5}}]},
}
## What each hidden chest holds.
const TREASURE := {
	"oak": {"gold": 150},
	"pine": {"seeds": {"strawberry": 4, "corn": 4}},
	"bridge": {"wood": 25, "stone": 15},
}
const REACH := 56.0

var main: Node2D
var origin := Vector2.ZERO
## The painting as an image, read when you first fish (to find the water).
var map_image: Image
## Walkability, one entry per cell (Layout.CELL game pixels).
var grid_size := Vector2i.ZERO
var walkable: PackedByteArray = []
var astar := AStarGrid2D.new()
var sellers := {}   # stall id -> seller sprite
var chests := {}    # chest id -> sprite


func setup(main_node: Node2D) -> void:
	main = main_node
	origin = main.TOWN_ORIGIN
	var ground := Sprite2D.new()
	ground.texture = MAP
	ground.centered = false
	ground.position = origin
	ground.z_index = -10
	add_child(ground)
	_load_grid()
	_build_walls()
	for id in Layout.CANOPIES:
		_add_canopy(id)
	for id in STALLS:
		var s := Sprite2D.new()
		s.texture = load("res://assets/sprites/shopkeeper.png")
		s.position = origin + Layout.STALLS[id]["seller"]
		s.offset = Vector2(0, -s.texture.get_height() / 2.0)
		main.world.add_child(s)
		sellers[id] = s
	refresh()


## Shows today's stall sellers and the chests not yet found.
func refresh() -> void:
	for id in sellers:
		sellers[id].visible = stall_open(id)
	for id in Layout.CHESTS:
		var found: bool = ("chest_" + id) in Game.flags
		if found and chests.has(id):
			chests[id].queue_free()
			chests.erase(id)
		elif not found and not chests.has(id):
			var c := Sprite2D.new()
			c.texture = load("res://assets/sprites/chest.png")
			c.position = origin + Layout.CHESTS[id]
			c.offset = Vector2(0, -c.texture.get_height() / 2.0)
			main.world.add_child(c)
			chests[id] = c


# --- Walking -----------------------------------------------------------------

func _load_grid() -> void:
	var img: Image = WALK.get_image()
	img.decompress()
	grid_size = Vector2i(img.get_width(), img.get_height())
	walkable.resize(grid_size.x * grid_size.y)
	astar.region = Rect2i(Vector2i.ZERO, grid_size)
	astar.cell_size = Vector2(Layout.CELL, Layout.CELL)
	astar.offset = origin + Vector2(Layout.CELL, Layout.CELL) / 2.0
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in grid_size.y:
		for x in grid_size.x:
			var open := img.get_pixel(x, y).r > 0.5
			walkable[y * grid_size.x + x] = 1 if open else 0
			astar.set_point_solid(Vector2i(x, y), not open)
			if open and not _open(x, y, 1):
				# Hug the middle of paths: cells next to a wall cost more.
				astar.set_point_weight_scale(Vector2i(x, y), 3.0)


## True if the cell and every neighbour within `r` cells is walkable.
func _open(cx: int, cy: int, r: int) -> bool:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if not is_walkable_cell(Vector2i(x, y)):
				return false
	return true


func is_walkable_cell(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= grid_size.x or c.y >= grid_size.y:
		return false
	return walkable[c.y * grid_size.x + c.x] == 1


func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(((p - origin) / Layout.CELL).floor())


func cell_center(c: Vector2i) -> Vector2:
	return origin + (Vector2(c) + Vector2(0.5, 0.5)) * Layout.CELL


## The fishing spot ("river" or "sea") if `p` is on painted water you can
## fish in, else "".
func water_at(p: Vector2) -> String:
	var local := p - origin
	for spot in Layout.FISHING:
		if Layout.FISHING[spot].has_point(local) and not is_walkable(p):
			if map_image == null:
				map_image = MAP.get_image()
			var px := Vector2i(local.floor())
			if px.x < 0 or px.y < 0 or px.x >= map_image.get_width() or px.y >= map_image.get_height():
				return ""
			return spot if Game.is_water_color(map_image.get_pixelv(px)) else ""
	return ""


## True if a town position is somewhere you can stand.
func is_walkable(p: Vector2) -> bool:
	return is_walkable_cell(cell_of(p))


## The walkable cell nearest to `p` (p's own cell if it's walkable).
func nearest_open(p: Vector2) -> Vector2i:
	var c := cell_of(p)
	if is_walkable_cell(c):
		return c
	for r in range(1, 12):
		var best := Vector2i(-1, -1)
		var best_d := INF
		for y in range(c.y - r, c.y + r + 1):
			for x in range(c.x - r, c.x + r + 1):
				var n := Vector2i(x, y)
				if is_walkable_cell(n) and cell_center(n).distance_to(p) < best_d:
					best = n
					best_d = cell_center(n).distance_to(p)
		if best.x >= 0:
			return best
	return c


## Waypoints along the town's paths from `a` to `b` (empty if there's no way).
## Straight stretches are merged, and the last point is `b` itself.
func path(a: Vector2, b: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var from := nearest_open(a)
	var to := nearest_open(b)
	if not astar.is_in_boundsv(from) or not astar.is_in_boundsv(to):
		return out  # one end isn't in town
	var ids := astar.get_id_path(from, to)
	if ids.is_empty():
		return out
	var last_dir := Vector2i.ZERO
	for i in range(1, ids.size()):
		var dir: Vector2i = ids[i] - ids[i - 1]
		if dir != last_dir and i > 1:
			out.append(cell_center(ids[i - 1]))
		last_dir = dir
	out.append(b)
	return out


func _build_walls() -> void:
	# Merge each row's blocked runs, then stack identical runs from row to row.
	var open_rects := {}  # Vector2i(x0, x1) -> Rect2i being grown
	var rects: Array[Rect2i] = []
	for y in grid_size.y + 1:
		var runs := {}
		if y < grid_size.y:
			var x := 0
			while x < grid_size.x:
				if not is_walkable_cell(Vector2i(x, y)):
					var x0 := x
					while x < grid_size.x and not is_walkable_cell(Vector2i(x, y)):
						x += 1
					runs[Vector2i(x0, x)] = true
				else:
					x += 1
		for key in open_rects.keys():
			if runs.has(key):
				open_rects[key].size.y += 1
				runs.erase(key)
			else:
				rects.append(open_rects[key])
				open_rects.erase(key)
		for key in runs:
			open_rects[key] = Rect2i(key.x, y, key.y - key.x, 1)
	for r in rects:
		main._add_wall(Rect2(origin + Vector2(r.position) * Layout.CELL, Vector2(r.size) * Layout.CELL))
	# And a frame round the whole town, so nothing walks off its edges.
	var s := Layout.SIZE
	for r in [Rect2(-40, -40, s.x + 80, 40), Rect2(-40, s.y, s.x + 80, 40), Rect2(s.x, 0, 40, s.y)]:
		main._add_wall(Rect2(origin + r.position, r.size))
	var e := Layout.ENTRY
	main._add_wall(Rect2(origin + Vector2(-40, 0), Vector2(40, e.y - 30)))
	main._add_wall(Rect2(origin + Vector2(-40, e.y + 30), Vector2(40, s.y - e.y - 30)))


func _add_canopy(id: String) -> void:
	var c: Dictionary = Layout.CANOPIES[id]
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/townmap_canopy_%s.png" % id)
	s.position = origin + Vector2(c["center_x"], c["base_y"])
	s.offset = Vector2(0, c["top"] - c["base_y"] + s.texture.get_height() / 2.0)
	main.world.add_child(s)


# --- Market stalls and treasure ----------------------------------------------

func weekday() -> int:
	return (Game.day - 1) % 7


func stall_open(id: String) -> bool:
	var s: Dictionary = STALLS[id]
	return weekday() in s["days"] and Game.minutes >= s["from"] and Game.minutes < s["to"]


func days_text(id: String) -> String:
	var names := ["Mondays", "Tuesdays", "Wednesdays", "Thursdays", "Fridays", "Saturdays", "Sundays"]
	return " and ".join(STALLS[id]["days"].map(func(d): return names[d]))


## E in town: a stall or a chest within reach. Returns true if something answered.
func interact(pos: Vector2) -> bool:
	for id in Layout.CHESTS:
		if chests.has(id) and pos.distance_to(origin + Layout.CHESTS[id]) < REACH * 0.8:
			open_chest(id)
			return true
	for id in STALLS:
		if pos.distance_to(origin + Layout.STALLS[id]["center"]) < REACH + 30:
			if stall_open(id):
				show_stall(id, STALLS[id]["hello"])
			else:
				Game.notify("The %s is shut. It opens on %s, %d:00-%d:00." % [STALLS[id]["name"].to_lower(),
					days_text(id), STALLS[id]["from"] / 60, STALLS[id]["to"] / 60])
			return true
	return false


func open_chest(id: String) -> void:
	Game.flags.append("chest_" + id)
	main.player.play_action("open", 0.5)
	var got: String = main._give_reward(TREASURE[id])
	refresh()
	Game.notify("A hidden chest! " + got)


func show_stall(id: String, text: String) -> void:
	var s: Dictionary = STALLS[id]
	var opts: Array = []
	for g in s["goods"]:
		opts.append({"label": "%s - %dG" % [g["label"], g["price"]], "action": buy.bind(id, g)})
	opts.append({"label": "Goodbye", "action": main.hud.dialogue.close})
	main.player.frozen = true
	main.hud.dialogue.show_page({"name": s["name"], "portrait": load("res://assets/sprites/shopkeeper.png"),
		"hearts": -1, "text": text + "\n\nYou have %dG." % Game.gold, "options": opts})


func buy(id: String, goods: Dictionary) -> void:
	if Game.gold < goods["price"]:
		show_stall(id, "Ah, you're a little short for that.")
		return
	Game.gold -= goods["price"]
	var give: Dictionary = goods["give"]
	if give.has("fodder"):
		Game.fodder += give["fodder"]
	var reward := give.duplicate()
	reward.erase("fodder")
	if not reward.is_empty():
		main._give_reward(reward)
	show_stall(id, "Here you are: %s. Anything else?" % goods["label"].to_lower())
