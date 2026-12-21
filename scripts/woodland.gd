extends Node
## Manages the choppable trees: where they grow, chopping, and regrowth.

const TreeScript := preload("res://scripts/tree.gd")
## Where trees can grow (base of trunk, pixels): meadows around the field.
const SPOTS := [
	Vector2(70, 262), Vector2(150, 270), Vector2(110, 340), Vector2(180, 380), Vector2(70, 430),
	Vector2(790, 270), Vector2(870, 300), Vector2(800, 360), Vector2(900, 400),
	Vector2(300, 556), Vector2(390, 548), Vector2(650, 556), Vector2(730, 540),
]
## The forest in the south-east: a loose grid of trees (spacing, pixels).
const FOREST := Rect2(1290, 790, 570, 420)
const FOREST_STEP := Vector2(68, 60)
## A few more trees around the east meadows.
const EXTRA_SPOTS := [
	Vector2(1150, 420), Vector2(1240, 640), Vector2(1700, 460), Vector2(1820, 330),
	Vector2(220, 700), Vector2(360, 790), Vector2(760, 820), Vector2(880, 1080), Vector2(150, 1180),
]
## Chance per empty spot per night that a sapling sprouts.
const REGROW_CHANCE := 0.35
const REACH := 36.0

var world: Node2D
## Every tree spot: the meadow spots, the extras and the forest grid.
var spots: Array[Vector2] = []
## spot index -> tree node
var trees := {}
var rng := RandomNumberGenerator.new()


func setup(world_node: Node2D) -> void:
	world = world_node
	rng.randomize()
	spots.assign(SPOTS + EXTRA_SPOTS + forest_spots())
	for i in spots.size():
		_spawn(i, "tree")


func _spawn(i: int, stage: String) -> Node:
	var tree := TreeScript.new()
	tree.tree_sprite = "tree_round" if i % 3 != 2 else "tree_small"
	tree.stage = stage
	tree.position = spots[i]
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
	for i in spots.size():
		if not trees.has(i) and rng.randf() < REGROW_CHANCE and not blocked.call(spots[i]):
			_spawn(i, "sapling")


## Tree spots for the forest: a grid, nudged about so it doesn't look planted.
static func forest_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var j := 0
	var y := FOREST.position.y
	while y < FOREST.end.y:
		var i := 0
		var x := FOREST.position.x + (FOREST_STEP.x / 2.0 if j % 2 == 1 else 0.0)
		while x < FOREST.end.x:
			var p := Vector2(x + ((i * 37 + j * 11) % 23) - 11, y + ((i * 53 + j * 29) % 19) - 9)
			# Keep the road clear.
			if not (p.y > 1130 and p.y < 1215 and p.x < 1560):
				out.append(p)
			x += FOREST_STEP.x
			i += 1
		y += FOREST_STEP.y
		j += 1
	return out
