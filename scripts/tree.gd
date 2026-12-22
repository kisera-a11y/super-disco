extends StaticBody2D
## A choppable tree. Axe it down to a stump (wood!), then dig the stump out for a
## little more. Saplings regrow in empty spots and become trees after a few days.

signal cleared(tree: Node)

const STAGE_HP := {"sapling": 1, "tree": 4, "stump": 2}
const DAYS_TO_GROW := 2

var stage := "tree"
var hp := 4
## Days since this spot was replanted (saplings only).
var age := 0
var tree_sprite := "tree_round"
var shake := 0.0
var sprite: Sprite2D


func _ready() -> void:
	add_to_group("trees")
	collision_layer = 1
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(18, 10)
	shape.shape = box
	shape.position = Vector2(0, -5)
	add_child(shape)
	sprite = Sprite2D.new()
	add_child(sprite)
	set_stage(stage)


func set_stage(new_stage: String) -> void:
	stage = new_stage
	hp = STAGE_HP[stage]
	refresh_look()


## Sets the sprite for the stage and season (leafy stages are tinted until
## there's seasonal art).
func refresh_look() -> void:
	var sprite_name := tree_sprite if stage == "tree" else stage
	var tex: Texture2D = Game.season_texture(sprite_name)
	sprite.texture = tex
	sprite.offset = Vector2(0, -tex.get_height() / 2.0 + 2)
	sprite.material = Game.season_material_for(sprite_name) if stage != "stump" else null


## One axe blow, worth `power` blows (upgraded axes hit harder). Returns the
## wood it yielded (0 until the stage is cleared).
func chop(power := 1) -> int:
	hp -= power
	shake = 0.2
	if hp > 0:
		return 0
	match stage:
		"tree":
			set_stage("stump")
			return Game.TREE_WOOD
		"stump":
			cleared.emit(self)
			queue_free()
			return Game.STUMP_WOOD
		_:
			cleared.emit(self)
			queue_free()
			return 0


func grow_a_day() -> void:
	if stage == "sapling":
		age += 1
		if age >= DAYS_TO_GROW:
			set_stage("tree")


func _process(delta: float) -> void:
	shake = maxf(shake - delta, 0.0)
	sprite.position.x = sin(shake * 70.0) * 2.0 if shake > 0.0 else 0.0
