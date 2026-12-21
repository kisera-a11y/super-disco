extends Node
## Manages the choppable trees: where they grow, chopping, and regrowth.

const TreeScript := preload("res://scripts/tree.gd")
## Where trees can grow (base of trunk, pixels): meadows around the field.
const SPOTS := [
	Vector2(70, 262), Vector2(150, 270), Vector2(110, 340), Vector2(180, 380), Vector2(70, 430),
	Vector2(790, 270), Vector2(870, 300), Vector2(800, 360), Vector2(900, 400),
	Vector2(300, 556), Vector2(390, 548), Vector2(650, 556), Vector2(730, 540),
]
## Chance per empty spot per night that a sapling sprouts.
const REGROW_CHANCE := 0.35
const REACH := 36.0

var world: Node2D
## spot index -> tree node
var trees := {}
var rng := RandomNumberGenerator.new()


func setup(world_node: Node2D) -> void:
	world = world_node
	rng.randomize()
	for i in SPOTS.size():
		_spawn(i, "tree")


func _spawn(i: int, stage: String) -> Node:
	var tree := TreeScript.new()
	tree.tree_sprite = "tree_round" if i % 3 != 2 else "tree_small"
	tree.stage = stage
	tree.position = SPOTS[i]
	tree.cleared.connect(func(_t): trees.erase(i))
	world.add_child(tree)
	trees[i] = tree
	return tree


## The tree the farmer at `pos` facing `facing` would hit, or null.
func tree_in_reach(pos: Vector2, facing: Vector2) -> Node:
	var best: Node = null
	var best_d := REACH
	for tree in trees.values():
		var to: Vector2 = tree.global_position - pos
		var d := to.length()
		if d < best_d and (d < 12.0 or absf(angle_difference(facing.angle(), to.angle())) < 1.0):
			best = tree
			best_d = d
	return best


## Overnight: saplings grow, and empty spots may sprout new ones (if nothing's in the way).
func new_day(blocked: Callable) -> void:
	for tree in trees.values():
		tree.grow_a_day()
	for i in SPOTS.size():
		if not trees.has(i) and rng.randf() < REGROW_CHANCE and not blocked.call(SPOTS[i]):
			_spawn(i, "sapling")
