extends Node
## Manages the breakable rocks around the farm: where they lie, which one the
## mallet hits, and new boulders surfacing overnight.

const RockScript := preload("res://scripts/rock.gd")
const Layout := preload("res://scripts/farm_layout.gd")
## Chance per empty spot per night that a new boulder surfaces.
const RESURFACE_CHANCE := 0.15
const REACH := 36.0

var world: Node2D
var spots: Array[Vector2] = []
## spot index -> rock node
var rocks := {}
var rng := RandomNumberGenerator.new()


func setup(world_node: Node2D) -> void:
	world = world_node
	rng.randomize()
	# Where rocks lie: the "o" tiles of the farm layout.
	spots.assign(Layout.spots("o"))
	for i in spots.size():
		_spawn(i)


func _spawn(i: int) -> Node:
	var rock := RockScript.new()
	rock.position = spots[i]
	rock.cleared.connect(func(_r): rocks.erase(i))
	world.add_child(rock)
	rocks[i] = rock
	return rock


## The rock the farmer at `pos` facing `facing` would hit, or null.
func rock_in_reach(pos: Vector2, facing: Vector2) -> Node:
	var best: Node = null
	var best_d := REACH
	for rock in rocks.values():
		var to: Vector2 = rock.global_position - pos
		var d := to.length()
		if d < best_d and (d < 12.0 or absf(angle_difference(facing.angle(), to.angle())) < 1.0):
			best = rock
			best_d = d
	return best


## Overnight, new boulders may surface in empty spots (if nothing's in the way).
func new_day(blocked: Callable) -> void:
	for i in spots.size():
		if not rocks.has(i) and rng.randf() < RESURFACE_CHANCE and not blocked.call(spots[i]):
			_spawn(i)
