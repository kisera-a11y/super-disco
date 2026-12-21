extends Node
## Manages the breakable rocks around the farm: where they lie, which one the
## mallet hits, and new boulders surfacing overnight.

const RockScript := preload("res://scripts/rock.gd")
## Where rocks lie (base, pixels): meadow corners away from the trees.
const SPOTS := [
	Vector2(60, 372), Vector2(150, 446), Vector2(880, 346), Vector2(470, 598),
	Vector2(250, 600), Vector2(640, 604), Vector2(205, 566), Vector2(910, 470),
]
## Chance per empty spot per night that a new boulder surfaces.
const RESURFACE_CHANCE := 0.15
const REACH := 36.0

var world: Node2D
## spot index -> rock node
var rocks := {}
var rng := RandomNumberGenerator.new()


func setup(world_node: Node2D) -> void:
	world = world_node
	rng.randomize()
	for i in SPOTS.size():
		_spawn(i)


func _spawn(i: int) -> Node:
	var rock := RockScript.new()
	rock.position = SPOTS[i]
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
	for i in SPOTS.size():
		if not rocks.has(i) and rng.randf() < RESURFACE_CHANCE and not blocked.call(SPOTS[i]):
			_spawn(i)
