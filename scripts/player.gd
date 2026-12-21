extends CharacterBody2D
## The farmer. Moves in four directions, uses the selected tool on the tile ahead.

signal interact_requested(cell: Vector2i)
signal died

enum Tool { HOE, WATER, SEEDS, SWORD }
const TOOL_NAMES := ["Hoe", "Watering Can", "Seeds", "Sword"]

const SPEED := 140.0
const SWORD_RANGE := 32.0
const WALK_FPS := 8.0

const TEX := {
	"down": preload("res://assets/sprites/player_down.png"),
	"up": preload("res://assets/sprites/player_up.png"),
	"side": preload("res://assets/sprites/player_side.png"),
	"walk_down": preload("res://assets/sprites/player_walk_down.png"),
	"walk_side": [
		preload("res://assets/sprites/player_walk_side1.png"),
		preload("res://assets/sprites/player_walk_side2.png"),
		preload("res://assets/sprites/player_walk_side3.png"),
	],
	"attack": preload("res://assets/sprites/player_attack.png"),
}

var farm: Node2D
var tool := Tool.HOE
var facing := Vector2.DOWN
var knockback := Vector2.ZERO
var action_cooldown := 0.0
var swing_time := 0.0
var invulnerable := 0.0
var walk_time := 0.0
## True while inside a building (raiders can't reach you there).
var indoors := false
var sprite: Sprite2D


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8
	shape.shape = circle
	shape.position = Vector2(0, 4)
	add_child(shape)
	sprite = Sprite2D.new()
	add_child(sprite)
	_update_sprite(false)


func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		if absf(dir.x) > absf(dir.y):
			facing = Vector2(signf(dir.x), 0)
		else:
			facing = Vector2(0, signf(dir.y))
	velocity = dir * SPEED + knockback
	knockback = knockback.move_toward(Vector2.ZERO, 900 * delta)
	move_and_slide()

	action_cooldown = maxf(action_cooldown - delta, 0.0)
	swing_time = maxf(swing_time - delta, 0.0)
	invulnerable = maxf(invulnerable - delta, 0.0)

	for i in 4:
		if Input.is_action_just_pressed("tool_%d" % (i + 1)):
			tool = i as Tool
	if Input.is_action_just_pressed("tool_next"):
		tool = ((tool + 1) % 4) as Tool
	if Input.is_action_just_pressed("cycle_seed"):
		Game.cycle_crop()
	if Input.is_action_just_pressed("use") and action_cooldown <= 0.0:
		use_tool()
	if Input.is_action_just_pressed("interact"):
		interact_requested.emit(target_cell())

	if farm:
		farm.set_cursor(target_cell())
	walk_time = walk_time + delta if dir != Vector2.ZERO else 0.0
	_update_sprite(dir != Vector2.ZERO)
	queue_redraw()


func _update_sprite(moving: bool) -> void:
	var frame := int(walk_time * WALK_FPS)
	var tex: Texture2D
	var bob := 0.0
	if swing_time > 0.0:
		tex = TEX["attack"]
	elif facing.x != 0:
		tex = TEX["walk_side"][frame % 3] if moving else TEX["side"]
	elif facing == Vector2.UP:
		tex = TEX["up"]
		bob = -1.5 if moving and frame % 2 == 1 else 0.0
	else:
		tex = TEX["walk_down"] if moving and frame % 2 == 1 else TEX["down"]
	sprite.texture = tex
	sprite.flip_h = facing.x < 0
	# Anchor the sprite's feet at the collision circle.
	sprite.position = Vector2(0, 13 - tex.get_height() / 2.0 + bob)
	sprite.visible = not (invulnerable > 0.0 and int(invulnerable * 20) % 2 == 0)


func target_cell() -> Vector2i:
	return farm.world_to_cell(global_position + Vector2(0, 4) + facing * 22)


func use_tool() -> void:
	action_cooldown = 0.25
	var cell := target_cell()
	match tool:
		Tool.HOE:
			farm.till(cell)
		Tool.WATER:
			farm.water(cell)
		Tool.SEEDS:
			var crop := Game.selected_crop
			if Game.seeds[crop] <= 0:
				Game.notify("Out of %s seeds. Buy more at the shop (Q switches seed type)." % Game.crop_name(crop))
			elif farm.plant(cell, crop):
				Game.seeds[crop] -= 1
		Tool.SWORD:
			swing_time = 0.2
			var hit_point := global_position + facing * 20
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy.global_position.distance_to(hit_point) < SWORD_RANGE:
					enemy.hit(1, facing)


func hurt(amount: int, from: Vector2) -> void:
	if invulnerable > 0.0 or Game.health <= 0:
		return
	Game.health = maxi(Game.health - amount, 0)
	invulnerable = 1.0
	knockback = (global_position - from).normalized() * 320
	if Game.health <= 0:
		died.emit()


func _draw() -> void:
	# Soft shadow under the feet (sprite is drawn on top as a child).
	draw_set_transform(Vector2(0, 12), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if swing_time > 0.0:
		var a := facing.angle()
		var c := Vector2(0, -6) + facing * 6
		draw_arc(c, 26, a - 1.2, a + 1.2, 16, Color(0.75, 0.9, 1.0, 0.9), 5.0)
		draw_arc(c, 21, a - 0.9, a + 0.9, 12, Color(1, 1, 1, 0.8), 2.0)
