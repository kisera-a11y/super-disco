extends CharacterBody2D
## A foe walking about in the wilds. It wanders near its home spot and comes
## for you when it sees you. Touch it (or let it touch you) and a turn-based
## battle starts against its whole group; hit it with your weapon first and
## you get a free round. If it reaches you from behind, it gets one instead.

const BattleData := preload("res://scripts/battle_data.gd")
const WALK_SPEED := 36.0
const CHASE_SPEED := 74.0
const SIGHT := 140.0
const TOUCH := 18.0

## The foe you see, and the group you fight (keys of BattleData.FOES).
var kind := "thornling"
var group: Array = []
## Which spawn spot it came from (beaten ones stay away until tomorrow).
var spawn_index := -1
var home := Vector2.ZERO
var main: Node
var player: Node2D
## Seconds it stays dazed (after you run away from it).
var stun := 0.0
var wander := Vector2.ZERO
var wander_time := 0.0
var anim := 0.0
var sprite: Sprite2D


func _ready() -> void:
	add_to_group("foes")
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8
	shape.shape = circle
	shape.position = Vector2(0, 6)
	add_child(shape)
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/sprites/%s.png" % BattleData.FOES[kind]["sprite"])
	sprite.modulate = BattleData.FOES[kind].get("tint", Color.WHITE)
	sprite.position = Vector2(0, 12 - sprite.texture.get_height() / 2.0)
	add_child(sprite)
	wander = home


func _physics_process(delta: float) -> void:
	anim += delta
	if stun > 0.0:
		stun -= delta
		sprite.visible = int(stun * 10.0) % 2 == 0
		velocity = Vector2.ZERO
		return
	sprite.visible = true
	var to_player: Vector2 = player.global_position - global_position
	var sees: bool = player.area == "wilds" and not player.indoors and to_player.length() < SIGHT
	if sees:
		velocity = to_player.normalized() * CHASE_SPEED
	else:
		wander_time -= delta
		if wander_time <= 0.0:
			wander_time = randf_range(1.5, 3.5)
			wander = home + Vector2(randf_range(-80, 80), randf_range(-60, 60))
		var to_spot := wander - global_position
		velocity = to_spot.normalized() * WALK_SPEED if to_spot.length() > 6.0 else Vector2.ZERO
	move_and_slide()
	if absf(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0.0
	sprite.position.y = 12 - sprite.texture.get_height() / 2.0 - (absf(sin(anim * 8.0)) * 2.0 if velocity.length() > 1.0 else 0.0)
	if sees and to_player.length() < TOUCH and main:
		# Behind you: it's coming from the opposite way to where you face.
		var behind: bool = player.facing.dot(-to_player.normalized()) < -0.3
		main.encounter_foe(self, false, behind)
	queue_redraw()


## Hit by your weapon (or an arrow): the battle starts with your free round.
func hit(_damage: int = 0, _direction := Vector2.ZERO, _knock := 0.0) -> void:
	if main and stun <= 0.0:
		main.encounter_foe(self, true, false)


func shoved(_force: Vector2) -> void:
	pass


## Dazed for `seconds` and pushed away from `from`.
func daze(seconds: float, from: Vector2) -> void:
	stun = seconds
	var away := (global_position - from).normalized()
	global_position += away * 24.0


func _draw() -> void:
	draw_set_transform(Vector2(0, 12), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.3))
