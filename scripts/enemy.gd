extends CharacterBody2D
## A hooded crop thief: sneaks to the nearest crop and steals it. With no crops
## left, it goes after the farmer instead.

const STEAL_TIME := 2.0
const WALK_FPS := 6.0
## Seconds per blow when hacking at a fence in the way.
const HACK_TIME := 0.9

const TEX := {
	"down": preload("res://assets/sprites/raider_down.png"),
	"up": preload("res://assets/sprites/raider_up.png"),
	"side": preload("res://assets/sprites/raider_side.png"),
	"walk": [
		preload("res://assets/sprites/raider_walk1.png"),
		preload("res://assets/sprites/raider_walk2.png"),
	],
}

var farm: Node2D
var player: Node2D
var max_hp := 3
var hp := 3
var speed := 60.0
var target_cell: Variant = null
var steal_timer := 0.0
var hack_timer := 0.0
var knockback := Vector2.ZERO
var flash := 0.0
var heading := Vector2.DOWN
var anim_time := 0.0
var sprite: Sprite2D


func _ready() -> void:
	hp = max_hp
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 8  # walls/fences and gates
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 9
	shape.shape = circle
	shape.position = Vector2(0, 4)
	add_child(shape)
	sprite = Sprite2D.new()
	add_child(sprite)


func _physics_process(delta: float) -> void:
	flash = maxf(flash - delta, 0.0)
	knockback = knockback.move_toward(Vector2.ZERO, 900 * delta)
	anim_time += delta

	if target_cell == null or not farm.has_crop(target_cell):
		target_cell = farm.nearest_crop(global_position)
		steal_timer = 0.0

	var goal: Vector2 = player.global_position if target_cell == null else farm.cell_center(target_cell)
	if target_cell == null and player.indoors:
		goal = global_position  # Nothing to steal and nobody to chase: lurk.
	var to_goal := goal - global_position
	if to_goal.length() > 1.0:
		heading = to_goal.normalized()

	var moving := true
	if to_goal.length() < 10.0:
		moving = false
		velocity = knockback
		if target_cell != null:
			steal_timer += delta
		if target_cell != null and steal_timer >= STEAL_TIME:
			farm.destroy_crop(target_cell)
			Game.notify("A thief stole one of your crops!")
			target_cell = null
			steal_timer = 0.0
	else:
		steal_timer = 0.0
		velocity = heading * speed + knockback
	move_and_slide()
	_hack_fences(delta)

	if not player.indoors and global_position.distance_to(player.global_position) < 20.0:
		player.hurt(1, global_position, self)
	_update_sprite(moving)
	queue_redraw()


## If a fence or gate is in the way, chop at it until it breaks.
func _hack_fences(delta: float) -> void:
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider()
		if other and other.is_in_group("fences"):
			hack_timer += delta
			if hack_timer >= HACK_TIME:
				hack_timer = 0.0
				other.damage(1)
			return
	hack_timer = 0.0


func _update_sprite(moving: bool) -> void:
	var tex: Texture2D
	if absf(heading.x) > absf(heading.y):
		tex = TEX["walk"][int(anim_time * WALK_FPS) % 2] if moving else TEX["side"]
	elif heading.y < 0:
		tex = TEX["up"]
	else:
		tex = TEX["down"]
	sprite.texture = tex
	sprite.flip_h = heading.x < 0 and absf(heading.x) > absf(heading.y)
	var bob := -1.0 if moving and int(anim_time * WALK_FPS) % 2 == 1 else 0.0
	sprite.position = Vector2(0, 13 - tex.get_height() / 2.0 + bob)
	sprite.modulate = Color(2.0, 0.6, 0.6) if flash > 0.0 else Color.WHITE


## Pushed back by the farmer's shield.
func shoved(force: Vector2) -> void:
	knockback = force
	steal_timer = 0.0


func hit(damage: int, direction: Vector2, knock := 380.0) -> void:
	hp -= damage
	flash = 0.15
	knockback = direction * knock
	steal_timer = 0.0
	if hp <= 0:
		var bounty := 10 + 5 * max_hp
		Game.gold += bounty
		Game.notify("Drove off a thief! +%dG" % bounty)
		queue_free()


func _draw() -> void:
	draw_set_transform(Vector2(0, 12), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if steal_timer > 0.0:
		draw_arc(Vector2(0, -44), 6, -PI / 2, -PI / 2 + TAU * steal_timer / STEAL_TIME, 14, Color(1, 0.3, 0.3), 3.0)
	# Health bar.
	draw_rect(Rect2(-12, -40, 24, 4), Color(0.1, 0.05, 0.05, 0.8))
	draw_rect(Rect2(-12, -40, 24.0 * hp / max_hp, 4), Color(0.9, 0.2, 0.2))
