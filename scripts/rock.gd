extends StaticBody2D
## A rock to break with the mallet for stone. Breaks down big -> medium ->
## small -> gone, giving stone each time a stage breaks.

signal cleared(rock: Node)

var stage := "big"
## Blows taken on the current stage.
var hits := 0
var shake := 0.0
var sprite: Sprite2D
var shape: CollisionShape2D


func _ready() -> void:
	add_to_group("rocks")
	collision_layer = 1
	collision_mask = 0
	shape = CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	add_child(shape)
	sprite = Sprite2D.new()
	add_child(sprite)
	set_stage(stage)


func set_stage(new_stage: String) -> void:
	stage = new_stage
	hits = 0
	refresh_look()
	# Its footprint doesn't change with the season's art.
	var base: Texture2D = load("res://assets/sprites/rock_%s.png" % stage)
	var w := base.get_width() - 6.0
	(shape.shape as RectangleShape2D).size = Vector2(w, 10)
	shape.position = Vector2(0, -5)


## The stage's sprite in this season's art.
func refresh_look() -> void:
	var tex: Texture2D = Game.season_texture("rock_" + stage)
	sprite.texture = tex
	sprite.offset = Vector2(0, -tex.get_height() / 2.0 + 1)


## One mallet blow, worth `power` blows (upgraded mallets hit harder).
## Returns the stone it gave (0 until the stage breaks).
func smash(power := 1) -> int:
	var info: Dictionary = Game.ROCK_STAGES[stage]
	hits += power
	shake = 0.15
	if hits < info["hits"]:
		return 0
	if info["next"] == "":
		cleared.emit(self)
		collision_layer = 0
		queue_free()
	else:
		set_stage(info["next"])
	return info["stone"]


func _process(delta: float) -> void:
	shake = maxf(shake - delta, 0.0)
	sprite.position.x = sin(shake * 80.0) * 1.5 if shake > 0.0 else 0.0
