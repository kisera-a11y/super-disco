extends Node
## Keeps track of placed fences and gates: placing (with a preview), removing,
## joining neighbours up, and handling ones thieves break.

const FenceScript := preload("res://scripts/fence.gd")
const TILE := 32

var world: Node2D
var farm: Node2D
var player: Node2D
## Vector2i -> fence node
var fences := {}
var ghost: Sprite2D


func _ready() -> void:
	ghost = Sprite2D.new()
	ghost.visible = false
	ghost.z_index = 5


func setup(world_node: Node2D, farm_node: Node2D, player_node: Node2D) -> void:
	world = world_node
	farm = farm_node
	player = player_node
	world.get_parent().add_child(ghost)


func has_fence(cell: Vector2i) -> bool:
	return fences.has(cell)


## Why a piece can't go on `cell`, or "" if it can.
func placement_problem(cell: Vector2i, item: String) -> String:
	if not Game.build_area().has_point(cell):
		return "You can't build there."
	if fences.has(cell):
		return "There's already something built there."
	if farm.has_crop(cell):
		return "Something's growing there. Harvest it first."
	var piece: Dictionary = Game.BUILDABLES[item]
	if Game.wood < piece["wood"]:
		return "You need %d wood for a %s (you have %d). Chop some trees!" % [
			piece["wood"], piece["name"].to_lower(), Game.wood]
	if Game.stone < piece["stone"]:
		return "You need %d stone for a %s (you have %d). Break rocks with the mallet!" % [
			piece["stone"], piece["name"].to_lower(), Game.stone]
	# Anything solid there? (buildings, trees, rocks, the farmer, thieves)
	var query := PhysicsShapeQueryParameters2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE - 6, TILE - 6)
	query.shape = box
	query.transform = Transform2D(0, Vector2(cell) * TILE + Vector2(TILE, TILE) / 2.0)
	query.collision_mask = 1 | 2 | 4 | FenceScript.GATE_LAYER | 16  # 16: debris and rubble
	if not world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
		return "Something's in the way."
	return ""


## Builds `item` on `cell`, paying its wood. Returns "" on success or the reason it failed.
func place(cell: Vector2i, item: String) -> String:
	var problem := placement_problem(cell, item)
	if problem != "":
		return problem
	Game.wood -= Game.BUILDABLES[item]["wood"]
	Game.stone -= Game.BUILDABLES[item]["stone"]
	# Building on tilled soil packs it down: it's grass again when the piece goes.
	farm.flatten(cell)
	var fence := FenceScript.new()
	fence.kind = item
	fence.player = player
	fence.place(cell)
	fence.broken.connect(_on_broken)
	world.add_child(fence)
	fences[cell] = fence
	_relink_around(cell)
	return ""


## Puts back a saved piece (no cost, no checks).
func restore(cell: Vector2i, item: String, hp: int) -> void:
	var fence := FenceScript.new()
	fence.kind = item
	fence.player = player
	fence.place(cell)
	fence.broken.connect(_on_broken)
	world.add_child(fence)
	fence.hp = hp
	fences[cell] = fence
	_relink_around(cell)


## Takes a piece down with the axe, refunding its wood.
func dismantle(cell: Vector2i) -> bool:
	if not fences.has(cell):
		return false
	var fence: Node = fences[cell]
	Game.wood += Game.BUILDABLES[fence.kind]["wood"]
	Game.stone += Game.BUILDABLES[fence.kind]["stone"]
	_remove(cell)
	return true


func _on_broken(fence: Node) -> void:
	Game.notify("A thief smashed through your %s!" % fence.kind)
	_remove(fence.cell)


func _remove(cell: Vector2i) -> void:
	var fence: Node = fences[cell]
	fences.erase(cell)
	fence.collision_layer = 0  # stop blocking right away, not at the end of the frame
	fence.queue_free()
	_relink_around(cell)


func _relink_around(cell: Vector2i) -> void:
	for c in [cell, cell + Vector2i.LEFT, cell + Vector2i.RIGHT, cell + Vector2i.UP, cell + Vector2i.DOWN]:
		if fences.has(c):
			var f: Node = fences[c]
			f.link_left = fences.has(c + Vector2i.LEFT)
			f.link_right = fences.has(c + Vector2i.RIGHT)
			f.link_up = fences.has(c + Vector2i.UP)
			f.refresh()


## Shows a see-through preview of the piece on `cell` (green: OK, red: can't).
func show_ghost(cell: Vector2i, item: String) -> void:
	var tex: Texture2D = Game.season_texture({"gate": "gate_closed", "wall": "wall_rail"}.get(item, "fence_rail"))
	ghost.texture = tex
	ghost.offset = Vector2(0, -tex.get_height() / 2.0)
	ghost.position = Vector2(cell.x * TILE + TILE / 2.0, (cell.y + 1) * TILE - 2)
	var ok := placement_problem(cell, item) == ""
	ghost.modulate = Color(0.5, 1.0, 0.5, 0.65) if ok else Color(1.0, 0.4, 0.4, 0.55)
	ghost.visible = true


func hide_ghost() -> void:
	ghost.visible = false
