extends CharacterBody2D
## The farmer. Moves in four directions, uses the selected tool on the tile ahead.

signal interact_requested(cell: Vector2i)
signal died
## F pressed: get on a horse nearby, or off the one you're riding.
signal ride_requested

enum Tool { HOE, WATER, SEEDS, SWORD, AXE, BUILD, MALLET, SCYTHE }
const TOOL_NAMES := ["Hoe", "Watering Can", "Seeds", "Weapon", "Axe", "Build", "Mallet", "Scythe"]
const TOOL_COUNT := 8

const SPEED := 140.0
## Movement speed multiplier while holding a shield up.
const BLOCK_SPEED := 0.5
## Movement speed multiplier on horseback.
const RIDE_SPEED := 2.0
const HORSE_TEX := preload("res://assets/sprites/animal_horse.png")
const WALK_FPS := 8.0
const ArrowScript := preload("res://scripts/arrow.gd")
const PoseData := preload("res://scripts/pose_data.gd")
const HOE_TEX := preload("res://assets/sprites/tool_hoe.png")
const CAN_TEX := preload("res://assets/sprites/tool_can.png")
const AXE_TEX := preload("res://assets/sprites/tool_axe.png")
const HAMMER_TEX := preload("res://assets/sprites/tool_mallet.png")
## Placeholder art (drawn by tools/slice_sprites.py) until the real mallet arrives.
const MALLET_TEX := preload("res://assets/sprites/tool_mallet.png")
const SCYTHE_TEX := preload("res://assets/sprites/tool_scythe.png")
## Action poses (from the weapon mockups); see tools/slice_sprites.py.
const POSE_TEX := {
	"pose_side_attack": preload("res://assets/sprites/pose_side_attack.png"),
	"pose_down_attack": preload("res://assets/sprites/pose_down_attack.png"),
	"pose_up": preload("res://assets/sprites/pose_up.png"),
	"pose_block": preload("res://assets/sprites/pose_block.png"),
	"pose_bow_side": preload("res://assets/sprites/pose_bow_side.png"),
}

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
}

var farm: Node2D
## Set by main: the fence manager and the choppable-tree manager.
var fences: Node
var woodland: Node
## Set by main: the breakable rocks.
var quarry: Node
## Set by main: barns, stables and the farmhouse.
var construction: Node
var tool := Tool.HOE
var facing := Vector2.DOWN
var knockback := Vector2.ZERO
var action_cooldown := 0.0
var swing_time := 0.0
var swing_total := 0.2
var swing_kind := "slash"
var swing_arc := 1.0
var invulnerable := 0.0
var walk_time := 0.0
## True while inside a building (raiders can't reach you there).
var indoors := false
## Which outdoor area the farmer is in: "farm" or "town".
var area := "farm"
## While true (e.g. a shop menu is open) the farmer ignores input.
var frozen := false
## True while the Block key is held with a shield equipped.
var blocking := false
var block_flash := 0.0
var rng := RandomNumberGenerator.new()
var sprite: Sprite2D
## The horse you're riding (one of Game.animals), or {} on foot.
var mount: Dictionary = {}
var mount_sprite: Sprite2D
## Last horizontal direction (1 right, -1 left): the horse art is side-on only.
var ride_side := 1.0
var weapon_sprite: Sprite2D
var shield_sprite: Sprite2D
## Current action pose ("" while walking/standing) and the hand's local position.
var pose := ""
var hand_pos := Vector2(0, -12)
## Where the watering can is pouring, relative to the farmer.
var pour_target := Vector2.ZERO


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
	mount_sprite = Sprite2D.new()
	mount_sprite.texture = HORSE_TEX
	mount_sprite.visible = false
	add_child(mount_sprite)
	sprite = Sprite2D.new()
	add_child(sprite)
	weapon_sprite = Sprite2D.new()
	weapon_sprite.visible = false
	add_child(weapon_sprite)
	shield_sprite = Sprite2D.new()
	shield_sprite.visible = false
	add_child(shield_sprite)
	rng.randomize()
	_update_sprite(false)


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if not frozen:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	blocking = not frozen and riding() == false and Game.shield != "" and swing_time <= 0.0 \
		and Input.is_action_pressed("block")
	# Facing is locked while the shield is up, so you can back away behind it.
	if dir != Vector2.ZERO and not blocking:
		if absf(dir.x) > absf(dir.y):
			facing = Vector2(signf(dir.x), 0)
		else:
			facing = Vector2(0, signf(dir.y))
	if dir.x != 0.0:
		ride_side = signf(dir.x)
	var speed_mult := RIDE_SPEED if riding() else (BLOCK_SPEED if blocking else 1.0)
	velocity = dir * SPEED * speed_mult + knockback
	knockback = knockback.move_toward(Vector2.ZERO, 900 * delta)
	move_and_slide()

	action_cooldown = maxf(action_cooldown - delta, 0.0)
	swing_time = maxf(swing_time - delta, 0.0)
	invulnerable = maxf(invulnerable - delta, 0.0)
	block_flash = maxf(block_flash - delta, 0.0)

	if not frozen:
		_handle_actions()

	if farm:
		farm.set_cursor(target_cell())
	if fences:
		var item := Game.build_item
		var building := tool == Tool.BUILD and not indoors and not frozen
		if building and Game.BUILDABLES.has(item):
			fences.show_ghost(target_cell(), item)
		else:
			fences.hide_ghost()
		if building and Game.STRUCTURES.has(item) and construction and not _work_target():
			construction.show_ghost(item, target_cell(), facing)
		elif construction:
			construction.hide_ghost()
	walk_time = walk_time + delta if dir != Vector2.ZERO else 0.0
	_update_sprite(dir != Vector2.ZERO)
	_update_weapon()
	_update_shield()
	queue_redraw()


func _handle_actions() -> void:
	for i in TOOL_COUNT:
		if Input.is_action_just_pressed("tool_%d" % (i + 1)):
			tool = i as Tool
	if Input.is_action_just_pressed("tool_next"):
		tool = ((tool + 1) % TOOL_COUNT) as Tool
	if Input.is_action_just_pressed("cycle_seed"):
		if tool == Tool.BUILD:
			Game.cycle_build_item()
		else:
			Game.cycle_crop()
	if Input.is_action_just_pressed("cycle_weapon"):
		Game.cycle_weapon()
		tool = Tool.SWORD
		Game.notify("Equipped: %s" % Game.weapon_data()["name"])
	if Input.is_action_just_pressed("block") and Game.shield == "":
		Game.notify("You don't have a shield yet. Ronan sells them at the forge.")
	if Input.is_action_just_pressed("ride"):
		ride_requested.emit()
	if Input.is_action_just_pressed("use") and action_cooldown <= 0.0 and not blocking:
		if riding():
			Game.notify("Get off the horse (F) to use your tools.")
		else:
			use_tool()
	if Input.is_action_just_pressed("interact"):
		interact_requested.emit(target_cell())


func riding() -> bool:
	return not mount.is_empty()


## Gets on `horse` (one of Game.animals). A ride counts as the day's attention.
func get_on(horse: Dictionary) -> void:
	mount = horse
	horse["petted"] = true
	blocking = false
	swing_time = 0.0
	_update_sprite(false)


## Gets off; returns the horse you were riding ({} if none).
func get_off() -> Dictionary:
	var horse := mount
	mount = {}
	mount_sprite.visible = false
	_update_sprite(false)
	return horse


## The action pose for what the farmer is doing right now, or "".
func current_pose() -> String:
	if blocking:
		return "pose_up" if facing == Vector2.UP else "pose_block"
	if swing_time > 0.0:
		if facing == Vector2.UP:
			return "pose_up"
		if facing == Vector2.DOWN:
			return "pose_down_attack"
		return "pose_bow_side" if swing_kind == "bow" else "pose_side_attack"
	return ""


func _update_sprite(moving: bool) -> void:
	if riding():
		_update_riding(moving)
		return
	var frame := int(walk_time * WALK_FPS)
	var tex: Texture2D
	var bob := 0.0
	pose = current_pose()
	if pose != "":
		tex = POSE_TEX[pose]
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
	if pose != "":
		hand_pos = anchor("hand")


## Local position of a pose attachment point ("hand", "shield"), honouring flips.
func anchor(key: String) -> Vector2:
	var data: Dictionary = PoseData.POSES[pose]
	var size: Vector2 = data["size"]
	var p: Vector2 = data[key]
	if sprite.flip_h:
		p.x = size.x - p.x
	return sprite.position - size / 2.0 + p


func target_cell() -> Vector2i:
	return farm.world_to_cell(global_position + Vector2(0, 4) + facing * 22)


func use_tool() -> void:
	action_cooldown = 0.25
	var cell := target_cell()
	match tool:
		Tool.HOE:
			_start_swing("hoe", 0.3, HOE_TEX)
			action_cooldown = 0.35
			if not (fences and fences.has_fence(cell)):
				var problem: String = farm.till_problem(cell)
				if problem != "":
					Game.notify(problem)
				else:
					farm.till(cell)
		Tool.WATER:
			_start_swing("water", 0.4, CAN_TEX)
			action_cooldown = 0.4
			pour_target = farm.cell_center(cell) - global_position
			farm.water(cell)
		Tool.SEEDS:
			var crop := Game.selected_crop
			if Game.seeds[crop] <= 0:
				Game.notify("Out of %s seeds. Buy more at the shop (Q switches seed type)." % Game.crop_name(crop))
			elif not Game.in_season(crop):
				if farm.tiles.has(cell) and farm.tiles[cell]["tilled"] and not farm.has_crop(cell):
					Game.notify("%s won't grow in %s. Plant them in %s." % [Game.crop_name(crop), Game.season(), Game.crop_seasons_text(crop)])
			elif farm.plant(cell, crop):
				Game.seeds[crop] -= 1
		Tool.SWORD:
			attack()
		Tool.AXE:
			chop()
		Tool.MALLET:
			smash()
		Tool.SCYTHE:
			reap()
		Tool.BUILD:
			build()


## The building just ahead that needs hammering (site, expansion or ruin), or null.
func _work_target() -> Node:
	if construction == null:
		return null
	var s: Node = construction.structure_at(global_position + Vector2(0, 4) + facing * 22)
	return s if s and s.needs_work() else null


## Build tool: hammer the building ahead if it needs work, otherwise build the
## selected piece (fence, gate, barn, stable) or expand the house.
func build() -> void:
	var cell := target_cell()
	var site := _work_target()
	if site:
		_start_swing("chop", 0.3, HAMMER_TEX)
		action_cooldown = 0.35
		var said: String = site.hammer()
		if said != "":
			Game.notify(said)
		return
	var item := Game.build_item
	var problem := ""
	if item == "house":
		var ahead: Node = construction.structure_at(global_position + Vector2(0, 4) + facing * 22)
		if ahead == construction.house:
			_start_swing("chop", 0.3, HAMMER_TEX)
			action_cooldown = 0.35
			Game.notify(construction.start_house_upgrade())
		else:
			Game.notify("Face your house and press Space to expand it.")
		return
	if Game.STRUCTURES.has(item):
		problem = construction.place(item, construction.footprint(item, cell, facing))
		if problem == "":
			Game.notify("Construction site laid out! Hammer it %d times with the Build tool."
				% Game.STRUCTURES[item]["work"])
	else:
		problem = fences.place(cell, item)
	if problem != "":
		Game.notify(problem)
	else:
		_start_swing("chop", 0.3, HAMMER_TEX)
		action_cooldown = 0.35


## Swings the axe: takes down your own fence piece ahead (refunding its wood),
## or chops the tree in front of you.
func chop() -> void:
	_start_swing("chop", 0.3, AXE_TEX)
	action_cooldown = 0.4
	var cell := target_cell()
	if fences and fences.has_fence(cell):
		var kind: String = fences.fences[cell].kind
		if Game.BUILDABLES[kind]["tool"] != "axe":
			Game.notify("The axe won't cut stone. Use the mallet (7) to take down a wall.")
			return
		fences.dismantle(cell)
		Game.notify("Took down the %s. +%d wood (%d)" % [kind, Game.BUILDABLES[kind]["wood"], Game.wood])
		return
	var tree: Node = woodland.tree_in_reach(global_position, facing) if woodland else null
	if tree == null:
		return
	var was: String = tree.stage
	var gained: int = tree.chop()
	if gained > 0:
		Game.wood += gained
		var what := "Timber! Felled a tree." if was == "tree" else "Dug out the stump."
		Game.notify("%s +%d wood (%d)" % [what, gained, Game.wood])
	elif was == "sapling":
		Game.notify("Cleared a sapling.")


## Swings the mallet: takes down your own stone wall ahead (refunding its
## stone), flattens tilled soil back to grass, or breaks the rock in front of you.
func smash() -> void:
	_start_swing("chop", 0.3, MALLET_TEX)
	action_cooldown = 0.45
	var cell := target_cell()
	if fences and fences.has_fence(cell):
		var kind: String = fences.fences[cell].kind
		if Game.BUILDABLES[kind]["tool"] != "mallet":
			Game.notify("Use the axe (5) to take down wooden fences and gates.")
			return
		fences.dismantle(cell)
		Game.notify("Took down the stone wall. +%d stone (%d)" % [Game.BUILDABLES[kind]["stone"], Game.stone])
		return
	if farm and farm.tiles.has(cell) and farm.tiles[cell]["tilled"]:
		if farm.has_crop(cell):
			Game.notify("Something's growing there. Harvest it before flattening the soil.")
		else:
			farm.flatten(cell)
		return
	var rock: Node = quarry.rock_in_reach(global_position, facing) if quarry else null
	if rock == null:
		return
	var was: String = rock.stage
	var gained: int = rock.smash()
	if gained > 0:
		Game.stone += gained
		var what: String = {"big": "The boulder cracks apart!", "mid": "The rock splits!", "small": "Cleared the rubble."}[was]
		Game.notify("%s +%d stone (%d)" % [what, gained, Game.stone])


## Swings the scythe at the crop ahead: a ripe crop goes into the basket,
## a growing one is cut down and lost. The soil stays tilled for replanting.
func reap() -> void:
	_start_swing("chop", 0.3, SCYTHE_TEX)
	action_cooldown = 0.35
	var cell := target_cell()
	if farm == null or not farm.has_crop(cell):
		return
	var crop: String = farm.tiles[cell]["crop"]
	if farm.is_ripe(cell):
		farm.harvest(cell)
		Game.produce[crop] += 1
		Game.notify("Harvested a %s! Put it in the shipping bin." % Game.crop_name(crop))
	else:
		farm.destroy_crop(cell)
		Game.notify("Cut down the young %s. The soil is ready to replant." % Game.crop_name(crop))


## Attacks with the equipped weapon in the facing direction.
func attack() -> void:
	var w := Game.weapon_data()
	action_cooldown = w["cooldown"]
	swing_arc = w["arc"]
	_start_swing(w["kind"], clampf(w["cooldown"] * 0.7, 0.1, 0.35),
		load("res://assets/sprites/weapon_%s.png" % Game.weapon))
	if swing_kind == "bow":
		var arrow := ArrowScript.new()
		arrow.direction = facing
		arrow.max_distance = w["reach"]
		arrow.damage = w["damage"]
		arrow.knockback = w["knockback"]
		arrow.position = position + facing * 14
		get_parent().add_child(arrow)
		return
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = enemy.global_position - global_position
		if to.length() > w["reach"] + 8.0:
			continue
		# Anything right on top of you always gets hit; otherwise it must be in the cone.
		if to.length() < 14.0 or absf(angle_difference(facing.angle(), to.angle())) <= w["arc"] + 0.25:
			enemy.hit(w["damage"], facing, w["knockback"])


## Starts an action animation: the farmer takes a pose with `tex` in hand.
func _start_swing(kind: String, duration: float, tex: Texture2D) -> void:
	swing_kind = kind
	swing_total = duration
	swing_time = duration
	weapon_sprite.texture = tex


## Puts the weapon or tool in the farmer's hand for the current action.
func _update_weapon() -> void:
	# The bow pose already has the bow drawn into it when shooting sideways.
	weapon_sprite.visible = swing_time > 0.0 and sprite.visible and pose != "pose_bow_side"
	if not weapon_sprite.visible:
		return
	var t := 1.0 - swing_time / swing_total  # 0 -> 1 over the swing
	var aim := facing.angle()
	var h := weapon_sprite.texture.get_height()
	# Weapon sprites point up; rotate so the tip points along `aim`, pivoting at the grip.
	var w := weapon_sprite.texture.get_width()
	var side := -1.0 if facing.x < 0 else 1.0
	weapon_sprite.offset = Vector2(0, -h / 2.0 + 5)
	weapon_sprite.flip_h = false
	weapon_sprite.position = hand_pos
	match swing_kind:
		"hoe", "chop":
			# Drawn diagonally (head up-right): grip at its bottom-left corner.
			# Raised overhead, then chopped down into the soil ahead.
			# Facing left it's mirrored: head up-left, grip at the bottom-right.
			var swing := lerpf(-1.6, 0.35, ease(t, 0.4))
			weapon_sprite.flip_h = side < 0
			weapon_sprite.offset = Vector2((w / 2.0 - 3) * side, -h / 2.0 + 3)
			var tip_angle := -PI / 4 if side > 0 else -3 * PI / 4
			weapon_sprite.rotation = aim + swing * side - tip_angle
		"water":
			# Held by the handle and tipped so the spout pours ahead.
			weapon_sprite.offset = Vector2(w * 0.25, -h * 0.25)
			weapon_sprite.flip_h = side < 0
			weapon_sprite.rotation = lerpf(0.0, 0.6, minf(t * 2.5, 1.0)) * side
		"slash":
			# Raised behind, then swept through to the other side.
			weapon_sprite.rotation = aim + PI / 2 + lerpf(-swing_arc - 0.4, swing_arc, ease(t, 0.5)) * side
		"thrust":
			weapon_sprite.rotation = aim + PI / 2
			weapon_sprite.position = hand_pos + facing * (sin(t * PI) * 14.0 - 4.0)
		"bow":
			# The sprite's curve faces left; flip so it bows away from the farmer.
			weapon_sprite.offset = Vector2.ZERO
			weapon_sprite.flip_h = true
			weapon_sprite.rotation = aim
	# Seen from behind, the weapon is in front of him (away from the camera).
	move_child(weapon_sprite, 0 if facing == Vector2.UP and swing_kind in ["thrust", "bow"] else get_child_count() - 1)


## Puts the shield on the farmer's arm while blocking.
func _update_shield() -> void:
	shield_sprite.visible = blocking and sprite.visible
	if not shield_sprite.visible:
		return
	shield_sprite.texture = load("res://assets/sprites/shield_%s.png" % Game.shield)
	shield_sprite.position = anchor("shield")
	shield_sprite.flip_h = sprite.flip_h
	# Matches the size of the shield drawn in the mockup pose; smaller on the back view.
	shield_sprite.scale = Vector2.ONE * (0.75 if facing == Vector2.UP else 0.9)
	shield_sprite.modulate = Color(2.2, 2.2, 1.8) if block_flash > 0.0 else Color.WHITE
	move_child(shield_sprite, get_child_count() - 1)


## True if the equipped shield stops a hit coming from `from`.
func blocks_hit_from(from: Vector2) -> bool:
	var s := Game.shield_data()
	if s.is_empty():
		return false
	var to := from - global_position
	if to.length() < 0.01:
		to = facing
	if rad_to_deg(absf(angle_difference(facing.angle(), to.angle()))) > s["guard"]:
		return false
	return blocking or rng.randf() < s["passive"]


## Takes a hit from `from`. Returns true if it hurt, false if blocked or ignored.
func hurt(amount: int, from: Vector2, attacker: Node = null) -> bool:
	if invulnerable > 0.0 or Game.health <= 0:
		return false
	if blocks_hit_from(from):
		block_flash = 0.25
		invulnerable = 0.4
		knockback = (global_position - from).normalized() * 90
		if attacker and attacker.has_method("shoved"):
			attacker.shoved((attacker.global_position - global_position).normalized() * Game.shield_data()["bash"])
		return false
	Game.health = maxi(Game.health - amount, 0)
	invulnerable = 1.0
	knockback = (global_position - from).normalized() * 320
	if Game.health <= 0:
		died.emit()
	return true


func _draw() -> void:
	# Soft shadow under the feet (sprite is drawn on top as a child).
	draw_set_transform(Vector2(0, 12), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if swing_time > 0.0 and swing_kind == "slash":
		# Swoosh trail that follows the blade.
		var t := 1.0 - swing_time / swing_total
		var a := facing.angle()
		var side := -1.0 if facing.x < 0 else 1.0
		var from := a - swing_arc * side
		var to := a + lerpf(-swing_arc, swing_arc, t) * side
		var r: float = Game.weapon_data()["reach"] - 6.0
		draw_arc(hand_pos, r, minf(from, to), maxf(from, to), 16, Color(0.75, 0.9, 1.0, 0.7), 4.0)
	if swing_time > 0.0 and swing_kind == "water":
		# Droplets falling onto the watered tile.
		var t := 1.0 - swing_time / swing_total
		for i in 5:
			var phase := fmod(t * 2.0 + i * 0.2, 1.0)
			var d := pour_target + Vector2((i - 2) * 4.0, -16.0 + phase * 18.0)
			draw_line(d, d + Vector2(0, 4), Color(0.55, 0.8, 1.0, 1.0 - phase * 0.5), 2.0)
	if block_flash > 0.0:
		# Spark where the blow landed on the shield.
		var c := (anchor("shield") if pose in ["pose_block", "pose_up"] else hand_pos) + facing * 8
		var k := block_flash / 0.25
		for i in 6:
			var d := Vector2.RIGHT.rotated(i * TAU / 6.0 + facing.angle())
			draw_line(c + d * 3.0, c + d * (6.0 + 8.0 * k), Color(1, 1, 0.7, k), 2.0)


## On horseback: the side-on horse with the farmer sitting on its back.
## (Placeholder: the walking sprites in a riding position, until rider art exists.)
func _update_riding(moving: bool) -> void:
	pose = ""
	var gallop := absf(sin(walk_time * 14.0)) * 2.0 if moving else 0.0
	mount_sprite.visible = true
	mount_sprite.flip_h = ride_side > 0.0  # the horse art faces left
	mount_sprite.position = Vector2(0, 13 - HORSE_TEX.get_height() / 2.0 - gallop)
	var tex: Texture2D = TEX["side"]
	sprite.texture = tex
	sprite.flip_h = ride_side < 0.0
	# Seated on the saddle: feet hang over the horse's side.
	sprite.position = Vector2(-ride_side * 4.0, 13 - HORSE_TEX.get_height() * 0.55 - tex.get_height() / 2.0 - gallop)
	sprite.visible = not (invulnerable > 0.0 and int(invulnerable * 20) % 2 == 0)
	mount_sprite.visible = sprite.visible
