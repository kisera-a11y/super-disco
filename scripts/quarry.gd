extends Node
## Manages the breakable rocks around the farm: where they lie, which one the
## mallet hits, the rubble they leave, and new rocks surfacing overnight.
##
## Each rock spot (the "o" tiles of the farm layout) always holds the same one
## of the 17 approved R1 rocks (VARIANTS): the biggest in the open, the small
## and medium ones among the young trees of the overgrown south-east.

const RockScript := preload("res://scripts/rock.gd")
const Layout := preload("res://scripts/farm_layout.gd")
const R3A := preload("res://scripts/r3a_library.gd")
## Chance per empty spot per night that a new rock surfaces.
const RESURFACE_CHANCE := 0.15
## How close (pixels) the farmer must be to the edge of a rock's footprint
## to hit it with the mallet.
const REACH := 24.0
## The rock at each spot (tile coordinates). All 17 appear.
const VARIANTS := {
	Vector2i(44, 6): "cluster_04", Vector2i(53, 7): "boulder_01", Vector2i(10, 15): "boulder_02",
	Vector2i(26, 16): "large_02", Vector2i(2, 18): "mossy_02", Vector2i(35, 19): "cluster_02",
	Vector2i(55, 24): "large_01", Vector2i(29, 30): "cluster_03", Vector2i(25, 31): "medium_01",
	Vector2i(37, 30): "medium_02", Vector2i(40, 30): "medium_03", Vector2i(38, 31): "small_01",
	Vector2i(44, 31): "mossy_01", Vector2i(38, 32): "small_02", Vector2i(42, 32): "medium_04",
	Vector2i(46, 32): "debris_04", Vector2i(37, 33): "medium_01", Vector2i(42, 33): "small_01",
	Vector2i(37, 34): "small_02", Vector2i(44, 35): "medium_03", Vector2i(40, 36): "cluster_01",
}

var world: Node2D
## Where the rocks' contact shadows go (under the Y-sorted world).
var shadow_layer: Node2D
var spots: Array[Vector2] = []
## spot index -> rock node (whole or partly broken)
var rocks := {}
## spot index -> rubble left by a broken rock, cleared the next morning
var rubble := {}
var rng := RandomNumberGenerator.new()


func setup(world_node: Node2D, shadows: Node2D = null) -> void:
	world = world_node
	shadow_layer = shadows
	rng.randomize()
	spots.assign(Layout.spots("o"))
	for i in spots.size():
		_spawn(i)


## The rock that always lies at spot `i`.
func variant_at(i: int) -> String:
	return VARIANTS.get(Vector2i(spots[i] / Layout.TILE), "medium_01")


func _spawn(i: int, variant := "") -> Node:
	var rock := RockScript.new()
	rock.variant = variant if variant in R3A.ids() else variant_at(i)
	rock.position = spots[i]
	rock.shadow_layer = shadow_layer
	rock.cleared.connect(_on_cleared.bind(i))
	world.add_child(rock)
	rocks[i] = rock
	return rock


func _on_cleared(rock: Node, i: int) -> void:
	rocks.erase(i)
	rubble[i] = rock


## Puts back rubble from a save.
func restore_rubble(i: int, variant: String) -> void:
	var rock := _spawn(i, variant)
	rocks.erase(i)
	rubble[i] = rock
	rock.make_rubble()


## The rock the farmer at `pos` facing `facing` would hit, or null: the
## nearest one whose footprint is within REACH, in front of the farmer.
## Rubble can't be hit.
func rock_in_reach(pos: Vector2, facing: Vector2) -> Node:
	var best: Node = null
	var best_d := REACH
	for rock in rocks.values():
		var r: Rect2 = rock.world_rect()
		var near := Vector2(clampf(pos.x, r.position.x, r.end.x), clampf(pos.y, r.position.y, r.end.y))
		var to := near - pos
		var d := to.length()
		if d < best_d and (d < 12.0 or absf(angle_difference(facing.angle(), to.angle())) < 1.0):
			best = rock
			best_d = d
	return best


## The tiles a rock covers.
func cells_of(rect: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var t := float(Layout.TILE)
	for y in range(floori(rect.position.y / t), ceili(rect.end.y / t)):
		for x in range(floori(rect.position.x / t), ceili(rect.end.x / t)):
			out.append(Vector2i(x, y))
	return out


## Tiles that rocks block, for raiders' pathfinding (not debris or rubble).
func obstacle_cells() -> Array:
	var out := []
	for rock in rocks.values():
		if rock.blocks():
			out.append_array(cells_of(rock.world_rect()))
	return out


## Overnight the rubble is cleared away, and new rocks may surface in empty
## spots, if nothing's in the way of the whole rock.
func new_day(blocked: Callable) -> void:
	for r in rubble.values():
		r.queue_free()
	rubble.clear()
	for i in spots.size():
		if not rocks.has(i) and rng.randf() < RESURFACE_CHANCE and not _space_blocked(i, blocked):
			_spawn(i)


func _space_blocked(i: int, blocked: Callable) -> bool:
	var area: Rect2 = RockScript.Rocks.footprint(variant_at(i)) if RockScript.Rocks.blocks(variant_at(i)) else RockScript.DEBRIS_BOX
	area.position += spots[i]
	if blocked.call(spots[i]):
		return true
	for c in cells_of(area):
		if blocked.call(Vector2(c * Layout.TILE) + Vector2(Layout.TILE / 2.0, Layout.TILE - 6)):
			return true
	return false
