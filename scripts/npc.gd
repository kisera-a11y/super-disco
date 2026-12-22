extends Node2D
## A townsperson. The townsfolk manager tells it where to go; it walks a
## route of waypoints through town, and steps through doors into buildings
## (appearing at its spot inside).

const SPEED := 70.0
const WALK_FPS := 5.0

var id := ""
var display_name := ""
## Where it is now: "town" or an interior key ("shop", "inn", ...).
var area := "town"
## The place it's at or heading to (a key of PLACES).
var place := ""
## Waypoints still to walk (world positions), then, if `enter` is set, it
## goes through that building's door to `inside_at`.
var route: Array[Vector2] = []
var enter := ""
var inside_at := Vector2.ZERO
var heading := Vector2.DOWN
var anim_time := 0.0
var textures := {}
var sprite: Sprite2D


func _ready() -> void:
	add_to_group("townsfolk")
	for pose in ["down", "up", "side", "walk"]:
		textures[pose] = load("res://assets/sprites/npc_%s_%s.png" % [id, pose])
	sprite = Sprite2D.new()
	add_child(sprite)
	_update_sprite(false)


func walking() -> bool:
	return not route.is_empty()


## Puts it straight at a spot (no walking).
func snap(to: Vector2, to_area: String) -> void:
	global_position = to
	area = to_area
	route.clear()
	enter = ""
	heading = Vector2.DOWN
	_update_sprite(false)


func _physics_process(delta: float) -> void:
	anim_time += delta
	if route.is_empty():
		_update_sprite(false)
		return
	var target: Vector2 = route[0]
	var to := target - global_position
	var step := SPEED * delta
	if to.length() <= step:
		global_position = target
		route.pop_front()
		if route.is_empty() and enter != "":
			snap(inside_at, enter)
			return
	else:
		heading = to.normalized()
		global_position += heading * step
	_update_sprite(true)


## Turns to look at a point (when someone talks to it).
func face(point: Vector2) -> void:
	if not walking():
		heading = (point - global_position).normalized()
		_update_sprite(false)


func _update_sprite(moving: bool) -> void:
	var tex: Texture2D
	var flip := false
	if absf(heading.x) > absf(heading.y):
		tex = textures["walk"] if moving and int(anim_time * WALK_FPS) % 2 == 1 else textures["side"]
		flip = heading.x > 0  # the side sprites face left
	elif heading.y < 0:
		tex = textures["up"]
	else:
		tex = textures["down"]
	sprite.texture = tex
	sprite.flip_h = flip
	var bob := -1.0 if moving and int(anim_time * WALK_FPS) % 2 == 1 else 0.0
	sprite.offset = Vector2(0, -tex.get_height() / 2.0 + bob)


func _draw() -> void:
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 10, Color(0, 0, 0, 0.25))
