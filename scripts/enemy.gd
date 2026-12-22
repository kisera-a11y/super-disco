extends CharacterBody2D
## A hooded thief. On the farm it sneaks to the nearest crop and steals it; in
## town ("town" mode) it hacks at the nearest standing building until it's
## wrecked. With nothing left to go after, it goes for the farmer instead.

const STEAL_TIME := 2.0
const WALK_FPS := 6.0
## Seconds per blow when hacking at a fence in the way.
const HACK_TIME := 0.9
## Where the body's collision circle sits, from the position.
const FEET := Vector2(0, 4)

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
## "farm" (steals crops) or "town" (wrecks buildings).
var mode := "farm"
## The building a town thief is hacking at.
var target_building: Node = null
## Town buildings (kinds) this thief goes for first; empty = the nearest any.
var targets: Array = []
## The town (for finding a way along its paths), and the way being followed.
var town: Node2D = null
## The farm's terrain (for finding a way around its cliffs and water).
var terrain: Node2D = null
var waypoints: Array[Vector2] = []
var path_goal := Vector2.INF
var repath := 0.0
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
var circle: CircleShape2D
## Town raids: the game (bandits start a turn-based battle when they meet you),
## which foe they are in battle (BattleData.FOES), and how long they stay
## dazed after you run from one.
var main: Node = null
var battle_id := "bandit"
var stun := 0.0


func _ready() -> void:
	hp = max_hp
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 8  # walls/fences and gates
	var shape := CollisionShape2D.new()
	circle = CircleShape2D.new()
	circle.radius = 9
	shape.shape = circle
	shape.position = FEET
	add_child(shape)
	sprite = Sprite2D.new()
	add_child(sprite)


func _physics_process(delta: float) -> void:
	flash = maxf(flash - delta, 0.0)
	knockback = knockback.move_toward(Vector2.ZERO, 900 * delta)
	anim_time += delta

	if mode == "town":
		if stun > 0.0:
			stun -= delta
			sprite.visible = int(stun * 10.0) % 2 == 0
			return
		sprite.visible = true
		_town_behaviour(delta)
		return
	if target_cell == null or not farm.has_crop(target_cell):
		target_cell = farm.nearest_crop(global_position)
		steal_timer = 0.0

	var goal: Vector2 = player.global_position if target_cell == null else farm.cell_center(target_cell)
	if target_cell == null and not _can_chase():
		goal = global_position  # Nothing to steal and nobody to chase: lurk.
	var to_goal := goal - global_position
	var steer := _waypoint(goal, delta) - global_position
	if steer.length() > 1.0:
		heading = steer.normalized()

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

	if _can_chase() and global_position.distance_to(player.global_position) < 20.0:
		player.hurt(1, global_position, self)
	_update_sprite(moving)
	queue_redraw()


func _can_chase() -> bool:
	return not player.indoors and player.area == mode


## Town mode: walk to the nearest standing town building's door and hack at it.
func _town_behaviour(delta: float) -> void:
	# The town's paths are laid out on 12-pixel cells: a slimmer body follows
	# them through the narrow spots without catching on corners.
	circle.radius = 5
	if target_building == null or not is_instance_valid(target_building) or target_building.state != "built":
		target_building = nearest_building(global_position)
		hack_timer = 0.0
	var goal := global_position
	if target_building:
		goal = target_building.door_spot() + Vector2(0, 10)
	elif _can_chase():
		goal = player.global_position
	var to_goal := goal - global_position
	var steer := _waypoint(goal, delta) - global_position
	if steer.length() > 1.0:
		heading = steer.normalized()
	var moving := to_goal.length() >= 14.0
	if moving:
		velocity = heading * speed + knockback
	else:
		velocity = knockback
		if target_building:
			heading = Vector2.UP
			hack_timer += delta
			if hack_timer >= HACK_TIME:
				hack_timer = 0.0
				target_building.damage(1)
	move_and_slide()
	if moving:
		_hack_fences(delta)
	if _can_chase() and global_position.distance_to(player.global_position) < 20.0:
		if main:
			main.encounter_bandits(self, false)
		else:
			player.hurt(1, global_position, self)
	_update_sprite(moving)
	queue_redraw()


## The next point to head for on the way to `goal`, along the town's paths
## (or around the farm's cliffs and water)
## (the way is worked out again every second, or when the goal moves).
func _waypoint(goal: Vector2, delta: float) -> Vector2:
	if town == null and terrain == null:
		return goal
	repath -= delta
	if repath <= 0.0 or goal.distance_to(path_goal) > 24.0:
		if town:
			waypoints = town.path(global_position, goal)
		else:
			# On the farm the route runs tile to tile; the last stop is the goal itself.
			waypoints.assign(terrain.route(global_position + FEET, goal + FEET))
			if not waypoints.is_empty():
				waypoints[waypoints.size() - 1] = goal + FEET
		path_goal = goal
		repath = 1.0
	# The body sits FEET below the position: put it, not the head, on the path.
	while waypoints.size() > 1 and global_position.distance_to(waypoints[0] - FEET) < 4.0:
		waypoints.pop_front()
	return waypoints[0] - FEET if not waypoints.is_empty() else goal


## The nearest town building still standing (one of `targets` if any of those
## are still up), or null.
func nearest_building(from: Vector2) -> Node:
	var standing: Array = get_tree().get_nodes_in_group("structures").filter(
		func(s): return s.is_town() and s.state == "built")
	var wanted: Array = standing.filter(func(s): return s.kind in targets)
	if not wanted.is_empty():
		standing = wanted
	var best: Node = null
	var best_d := INF
	for s in standing:
		var d: float = from.distance_to(s.base)
		if d < best_d:
			best = s
			best_d = d
	return best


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


## Dazed for `seconds` (after you run from a battle) and pushed away from `from`.
func daze(seconds: float, from: Vector2) -> void:
	stun = seconds
	global_position += (global_position - from).normalized() * 24.0


func hit(damage: int, direction: Vector2, knock := 380.0) -> void:
	# In town, striking a bandit starts a battle (with your free round).
	if mode == "town" and main:
		if stun <= 0.0:
			main.encounter_bandits(self, true)
		return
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
