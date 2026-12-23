extends StaticBody2D
## A rock on the farm to break with the mallet for stone (ENV-002 R3-A3 art).
##
## Each rock is one of the 17 approved R1 natural rocks (`variant`), drawn
## with its R3-A3 destruction frames at the R1 origin, over the R1 contact
## shadow, with the R1 collision footprint. Mining is unchanged from before:
## big -> mid -> small -> broken, taking the same blows and giving the same
## stone at each step (Game.ROCK_STAGES). The art follows the mining stage:
##   big = intact, mid = cracked, small = heavily cracked,
##   broken = the breaking frame for BREAKING_TIME, then rubble.
## Rubble can be walked over but not mined, tilled or built on; it lies there
## until the next morning (quarry.gd clears it).

signal cleared(rock: Node)

const R3A := preload("res://scripts/r3a_library.gd")
const Rocks := preload("res://scripts/rock_library.gd")
## The approved destruction art the farm uses.
const ART_SET := "r3a3"
## Ground clutter: debris and rubble. Nothing walks into this layer, but the
## hoe, fences and buildings check it, so you can't till or build on them.
const CLUTTER_LAYER := 16
## How long the breaking frame shows before the rubble (as for R2 deposits).
const BREAKING_TIME := 0.18
## The R3-A3 frame for each mining stage.
const LOOK := {"big": 0, "mid": 1, "small": 2}
const BREAKING := 3
## A box under debris (which has no R1 footprint) for the hoe and builders.
const DEBRIS_BOX := Rect2(-12, -8, 24, 8)

## Which of the 17 rocks it is.
var variant := "medium_01"
var stage := "big"
## Blows taken on the current stage.
var hits := 0
## Broken: only rubble is left (no collision, no more stone).
var broken := false
## The frame shown (0 intact .. 4 rubble).
var state := 0
var breaking_time := 0.0
var shake := 0.0
var sprite: Sprite2D
var shape: CollisionShape2D
## Set by the quarry before it's added: where its contact shadow goes (a
## layer under the Y-sorted world).
var shadow_layer: Node
var shadow: Sprite2D


func _ready() -> void:
	add_to_group("rocks")
	collision_mask = 0
	collision_layer = Rocks.SOLID_LAYER if blocks() else 0
	if blocks():
		# The R1 footprint: a capsule lying along the rock's base.
		var fp := Rocks.footprint(variant)
		var cap := CapsuleShape2D.new()
		cap.radius = fp.size.y / 2.0
		cap.height = maxf(fp.size.x, fp.size.y)
		shape = CollisionShape2D.new()
		shape.shape = cap
		shape.rotation = PI / 2.0
		shape.position = fp.get_center()
		add_child(shape)
	var clutter := StaticBody2D.new()
	clutter.collision_layer = CLUTTER_LAYER
	clutter.collision_mask = 0
	var box := CollisionShape2D.new()
	box.shape = RectangleShape2D.new()
	var area := base_rect()
	(box.shape as RectangleShape2D).size = area.size
	box.position = area.get_center()
	clutter.add_child(box)
	add_child(clutter)
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	tree_exiting.connect(func():
		if is_instance_valid(shadow):
			shadow.queue_free())
	_show(LOOK[stage])


## Whether it stops you walking (debris never does).
func blocks() -> bool:
	return Rocks.blocks(variant)


## The ground it covers, relative to its base: the R1 footprint, or a small
## box for debris.
func base_rect() -> Rect2:
	return Rocks.footprint(variant) if blocks() else DEBRIS_BOX


## The ground it covers, in world coordinates.
func world_rect() -> Rect2:
	var r := base_rect()
	r.position += global_position
	return r


func set_stage(new_stage: String) -> void:
	stage = new_stage
	hits = 0
	if sprite:
		_show(LOOK[stage])


## Kept for the seasons: the approved R1 rocks look the same all year.
func refresh_look() -> void:
	pass


## One mallet blow, worth `power` blows (upgraded mallets hit harder).
## Returns the stone it gave (0 until the stage breaks, and always 0 once
## it's rubble, so it never gives stone twice).
func smash(power := 1) -> int:
	if broken:
		return 0
	var info: Dictionary = Game.ROCK_STAGES[stage]
	hits += power
	shake = 0.15
	if hits < info["hits"]:
		return 0
	if info["next"] == "":
		_break()
	else:
		set_stage(info["next"])
	return info["stone"]


## The last stage breaks: it stops blocking at once, shows the breaking frame
## briefly, then the rubble.
func _break() -> void:
	broken = true
	_solid(false)
	breaking_time = BREAKING_TIME
	_show(BREAKING)
	cleared.emit(self)


## Puts it straight into rubble (loading a save).
func make_rubble() -> void:
	broken = true
	_solid(false)
	breaking_time = 0.0
	_show(R3A.RUBBLE)


func _solid(on: bool) -> void:
	collision_layer = Rocks.SOLID_LAYER if on and blocks() else 0
	if shape:
		shape.set_deferred("disabled", not on)


func _show(new_state: int) -> void:
	var shadow_changes := (new_state >= R3A.RUBBLE) != (state >= R3A.RUBBLE) or shadow == null
	state = new_state
	sprite.texture = R3A.frame(variant, state, ART_SET)
	sprite.offset = -R3A.origin(variant, ART_SET)
	if shadow_changes and shadow_layer:
		if is_instance_valid(shadow):
			shadow.queue_free()
		shadow = R3A.make_shadow(variant, global_position, state)
		shadow_layer.add_child(shadow)


func _process(delta: float) -> void:
	if breaking_time > 0.0:
		breaking_time -= delta
		if breaking_time <= 0.0:
			_show(R3A.RUBBLE)
	shake = maxf(shake - delta, 0.0)
	sprite.position.x = sin(shake * 80.0) * 1.5 if shake > 0.0 else 0.0
