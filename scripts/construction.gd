extends Node
## Lays out and tracks buildings built with wood: the barn, the stable and the
## farmhouse expansions. Works with the Build tool: placing a site, the
## footprint preview, and hammering sites, expansions and ruins.

signal door_changed(kind: String, door: Variant)

const StructureScript := preload("res://scripts/structure.gd")
const TILE := 32

var world: Node2D
var farm: Node2D
var fences: Node
var player: Node2D
var house: Node
## kind -> structure (one barn and one stable for now; the town will add more).
var buildings := {}
var ghost: Node2D
var ghost_rect := Rect2()
var ghost_ok := false
var ghost_sprite: Sprite2D


func setup(world_node: Node2D, farm_node: Node2D, fences_node: Node, player_node: Node2D, house_base: Vector2) -> void:
	world = world_node
	farm = farm_node
	fences = fences_node
	player = player_node
	house = StructureScript.new()
	house.kind = "house"
	house.base = house_base
	house.completed.connect(_on_completed)
	world.add_child(house)

	ghost = Node2D.new()
	ghost.z_index = 5
	ghost.visible = false
	ghost.draw.connect(func():
		var c := Color(0.4, 1.0, 0.4, 0.3) if ghost_ok else Color(1.0, 0.35, 0.35, 0.3)
		ghost.draw_rect(ghost_rect, c)
		ghost.draw_rect(ghost_rect, Color(c, 0.9), false, 2.0))
	ghost_sprite = Sprite2D.new()
	ghost_sprite.modulate = Color(1, 1, 1, 0.45)
	ghost.add_child(ghost_sprite)
	world.get_parent().add_child(ghost)


## Top-left tile of a `kind` footprint placed in front of a farmer facing `facing`,
## whose target tile is `cell`.
func footprint(kind: String, cell: Vector2i, facing: Vector2) -> Rect2i:
	var size: Vector2i = Game.STRUCTURES[kind]["tiles"]
	var origin := Vector2i(cell.x - size.x / 2, cell.y - size.y + 1)  # facing up: in front
	if facing == Vector2.DOWN:
		origin.y = cell.y
	elif facing == Vector2.LEFT:
		origin = Vector2i(cell.x - size.x + 1, cell.y - size.y / 2)
	elif facing == Vector2.RIGHT:
		origin = Vector2i(cell.x, cell.y - size.y / 2)
	return Rect2i(origin, size)


func base_of(area: Rect2i) -> Vector2:
	return Vector2((area.position.x + area.size.x / 2.0) * TILE, area.end.y * TILE)


## Why `kind` can't be built on `area`, or "" if it can.
func placement_problem(kind: String, area: Rect2i) -> String:
	if buildings.has(kind):
		return "You already have a %s." % Game.STRUCTURES[kind]["name"].to_lower()
	if not Game.build_area().encloses(area):
		return "Not enough room there."
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			var c := Vector2i(x, y)
			if fences.has_fence(c):
				return "Take down the fences there first."
			if farm.has_crop(c):
				return "Crops are growing there. Harvest them first."
			if farm.Layout.cell(c) in "dcsb":
				return "Keep the paths clear."
	if Game.wood < Game.STRUCTURES[kind]["wood"]:
		return "A %s needs %d wood (you have %d). Chop more trees!" % [
			Game.STRUCTURES[kind]["name"].to_lower(), Game.STRUCTURES[kind]["wood"], Game.wood]
	var px := Rect2(Vector2(area.position) * TILE, Vector2(area.size) * TILE).grow(-3)
	if _blocked(px):
		return "Something's in the way."
	return ""


## True if anything solid (walls, trees, people, fences) overlaps `rect`.
func _blocked(rect: Rect2, exclude: Array[RID] = []) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	query.shape = box
	query.transform = Transform2D(0, rect.get_center())
	query.collision_mask = 1 | 2 | 4 | 8 | 16  # 16: debris and rubble
	query.exclude = exclude
	return not world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## Lays out a construction site for `kind`, paying its wood. Returns "" or the reason it failed.
func place(kind: String, area: Rect2i) -> String:
	var problem := placement_problem(kind, area)
	if problem != "":
		return problem
	Game.wood -= Game.STRUCTURES[kind]["wood"]
	_flatten(Rect2(Vector2(area.position) * TILE, Vector2(area.size) * TILE))
	var s := StructureScript.new()
	s.kind = kind
	s.base = base_of(area)
	s.completed.connect(_on_completed)
	s.ruined.connect(_on_ruined)
	world.add_child(s)
	buildings[kind] = s
	return ""


## Puts back a saved barn or stable at `base` (no cost; the save sets its state).
func restore(kind: String, base: Vector2) -> Node:
	var s := StructureScript.new()
	s.kind = kind
	s.base = base
	s.completed.connect(_on_completed)
	s.ruined.connect(_on_ruined)
	world.add_child(s)
	buildings[kind] = s
	return s


## Adds one of the town's buildings (already standing) at `base`.
func add_town_building(kind: String, base: Vector2) -> Node:
	var s := StructureScript.new()
	s.kind = kind
	s.base = base
	s.completed.connect(_on_completed)
	s.ruined.connect(_on_ruined)
	world.add_child(s)
	buildings[kind] = s
	return s


## The building at world point `point` (the hammer's target), or null.
func structure_at(point: Vector2) -> Node:
	for s in get_tree().get_nodes_in_group("structures"):
		if s.covers(point):
			return s
	return null


## Starts the next house expansion, if there's room for the new wing.
func start_house_upgrade() -> String:
	if not house.upgrading and Game.house_level + 1 < Game.HOUSE_LEVELS.size():
		var h: float = Game.HOUSE_LEVELS[Game.house_level + 1]["wing"]
		var w := h * 107.0 / 140.0
		var wing := Rect2(house.base + Vector2(72.0, -h * 0.88), Vector2(w, h * 0.66))
		if _blocked(wing, [house.get_rid()]):
			return "Clear the space to the right of your house first."
		if _crops_in(wing):
			return "Crops are growing where the new wing goes. Harvest them first."
		var said: String = house.start_upgrade()
		if house.upgrading:
			_flatten(wing)
		return said
	return house.start_upgrade()


## Tiles a pixel rect touches (shrunk a little, so a neighbour's edge doesn't count).
func _cells_in(rect: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r := rect.grow(-2)
	for x in range(floori(r.position.x / TILE), floori(r.end.x / TILE) + 1):
		for y in range(floori(r.position.y / TILE), floori(r.end.y / TILE) + 1):
			out.append(Vector2i(x, y))
	return out


func _crops_in(rect: Rect2) -> bool:
	return _cells_in(rect).any(func(c): return farm.has_crop(c))


## Building over tilled soil packs it down: it's grass again if the building goes.
func _flatten(rect: Rect2) -> void:
	for c in _cells_in(rect):
		farm.flatten(c)


func _on_completed(s: Node) -> void:
	if s.kind != "house":
		door_changed.emit(s.kind, s.door_position())


func _on_ruined(s: Node) -> void:
	if s.is_town():
		Game.notify("Bandits wrecked the %s! Hammer it with the Build tool to rebuild." % s.display_name())
	else:
		Game.notify("Raiders wrecked your %s! Hammer it to rebuild." % s.display_name())
	door_changed.emit(s.kind, null)


## Preview of the selected building in front of the farmer (green: fits, red: doesn't).
func show_ghost(kind: String, cell: Vector2i, facing: Vector2) -> void:
	var area := footprint(kind, cell, facing)
	ghost_rect = Rect2(Vector2(area.position) * TILE, Vector2(area.size) * TILE)
	ghost_ok = placement_problem(kind, area) == ""
	var tex: Texture2D = load("res://assets/sprites/%s.png" % Game.STRUCTURES[kind]["sprite"])
	ghost_sprite.texture = tex
	ghost_sprite.offset = Vector2(0, -tex.get_height() / 2.0)
	ghost_sprite.position = base_of(area)
	ghost.visible = true
	ghost.queue_redraw()


func hide_ghost() -> void:
	ghost.visible = false
