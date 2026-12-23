extends CharacterBody2D
## The farmer. Moves in four directions, uses the selected tool on the tile ahead.

signal interact_requested(cell: Vector2i)
signal died
## F pressed: get on a horse nearby, or off the one you're riding.
signal ride_requested

enum Tool { HOE, WATER, SEEDS, SWORD, AXE, BUILD, MALLET, SCYTHE, ROD }
const TOOL_NAMES := ["Hoe", "Watering Can", "Seeds", "Weapon", "Axe", "Build", "Mallet", "Scythe", "Fishing Rod"]
const TOOL_COUNT := 9
## How far ahead the line can land (pixels from his feet), nearest first.
const CAST_REACH := [34.0, 90.0]
## Seconds the catch takes to pull out (the fish shown over his head).
const REEL_TIME := 0.7

const SPEED := 140.0
## Movement speed multiplier while holding a shield up.
const BLOCK_SPEED := 0.5
## Movement speed multiplier on horseback.
const RIDE_SPEED := 2.0
## Movement speed multiplier while running (hold C).
const RUN_SPEED := 1.6
## Dodge roll (V): how long, how fast, and how soon you can roll again.
const ROLL_TIME := 0.35
const ROLL_SPEED := 2.4
const ROLL_COOLDOWN := 0.7
## A melee swing within this long of the last one carries the combo on.
const COMBO_WINDOW := 0.45
const HURT_TIME := 0.3
const ArrowScript := preload("res://scripts/arrow.gd")
## Every animation frame cut from the character sheet, and where his feet are
## in each (see tools/slice_player.py).
const Frames := preload("res://scripts/player_frames.gd")
## Where his feet are, from the body's position (the collision circle's bottom).
const FEET := Vector2(0, 13)
## Tool and weapon actions: which animation each plays.
const SWING_ANIMS := {"hoe": "hoe", "water": "water", "axe": "axe", "mallet": "hammer",
	"scythe": "scythe", "hammer": "hammer", "thrust": "thrust", "bow": "bow"}

var farm: Node2D
## Set by main: the fence manager and the choppable-tree manager.
var fences: Node
var woodland: Node
## Set by main: the breakable rocks.
var quarry: Node
## ENV-002 R2 destructible rocks and mineral deposits (deposit_field.gd).
## Only the ENV-002 test scene sets this so far; the farm leaves it null.
var deposits: Node
## A deposit struck by the current mallet swing, waiting for the impact frame.
var pending_strike: Node
var strike_in := 0.0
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
## The animation the current swing plays.
var swing_anim := ""
## Melee combo: 0, 1, 2 (the third swing is a spin that hits all round).
var combo := 0
var combo_clock := 0.0
var invulnerable := 0.0
var walk_time := 0.0
## Running (hold C) and the dodge roll (V).
var running := false
var roll_time := 0.0
var roll_dir := Vector2.DOWN
var roll_cooldown := 0.0
## Flinching from a hit.
var hurt_time := 0.0
## A short action played by the game (using something, opening a chest...).
var one_shot := ""
var one_shot_time := 0.0
var one_shot_total := 0.0
## Getting down off the horse.
var dismount_time := 0.0
## The animation and frame showing now.
var anim := "idle_down"
var anim_frame := ""
var anim_clock := 0.0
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
## Which way he last moved sideways (1 right, -1 left): the sheet's frames all
## face sideways or three-quarter, so this picks which way they're mirrored.
var ride_side := 1.0
var shield_sprite: Sprite2D
## The equipped weapon, drawn in his hand while he swings it.
var weapon_sprite: Sprite2D
## Weapon angle now (radians, 0 = pointing up, clockwise, facing right).
var weapon_angle := 0.0
## Where the shield is held (local), while blocking.
var shield_pos := Vector2.ZERO
var hand_pos := Vector2(0, -12)
## Where the watering can pours (local), for the droplets.
var pour_target := Vector2.ZERO
var tex_cache := {}
## Fishing: "" (not fishing), "wait" (line out), "bite" (a fish is on: press
## Space now!), "reel" (pulling a catch out).
var fish_state := ""
var fish_timer := 0.0
## Where the bobber floats (world position), and the spot it's in.
var bobber := Vector2.ZERO
var fish_spot := ""
## The fish on the line (set when it bites).
var fish_on := ""
## The fish just caught, held up over his head for a moment.
var catch_shown := ""
var catch_time := 0.0
## Finds the fishing spot at a world position ("" if not fishable water); set by main.
var water_check: Callable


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
	sprite.centered = false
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
	running = not frozen and dir != Vector2.ZERO and not blocking and not riding() \
		and Input.is_action_pressed("run")
	var speed_mult := RIDE_SPEED if riding() else (BLOCK_SPEED if blocking else (RUN_SPEED if running else 1.0))
	velocity = dir * SPEED * speed_mult + knockback
	if roll_time > 0.0:
		velocity = roll_dir * SPEED * ROLL_SPEED + knockback
	knockback = knockback.move_toward(Vector2.ZERO, 900 * delta)
	move_and_slide()
	if fish_state != "":
		_update_fishing(delta, dir)

	action_cooldown = maxf(action_cooldown - delta, 0.0)
	swing_time = maxf(swing_time - delta, 0.0)
	if pending_strike != null:
		strike_in -= delta
		if strike_in <= 0.0:
			var target := pending_strike
			pending_strike = null
			if is_instance_valid(target) and target.is_in_group("rocks"):
				_strike_rock(target)
			elif is_instance_valid(target) and deposits:
				deposits.strike(target, Game.tool_level("mallet"))
	invulnerable = maxf(invulnerable - delta, 0.0)
	block_flash = maxf(block_flash - delta, 0.0)
	roll_time = maxf(roll_time - delta, 0.0)
	roll_cooldown = maxf(roll_cooldown - delta, 0.0)
	hurt_time = maxf(hurt_time - delta, 0.0)
	one_shot_time = maxf(one_shot_time - delta, 0.0)
	dismount_time = maxf(dismount_time - delta, 0.0)
	combo_clock = maxf(combo_clock - delta, 0.0)
	catch_time = maxf(catch_time - delta, 0.0)
	anim_clock += delta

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
	_update_shield()
	queue_redraw()


func _handle_actions() -> void:
	for i in TOOL_COUNT:
		if Input.is_action_just_pressed("tool_%d" % (i + 1)):
			tool = i as Tool
	if Input.is_action_just_pressed("tool_next"):
		tool = ((tool + 1) % TOOL_COUNT) as Tool
	if Input.is_action_just_pressed("tool_prev"):
		tool = posmod(tool - 1, TOOL_COUNT) as Tool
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
	if Input.is_action_just_pressed("roll"):
		roll(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
	if Input.is_action_just_pressed("use") and action_cooldown <= 0.0 and not blocking:
		if riding():
			Game.notify("Get off the horse (%s) to use your tools." % Game.btn("ride"))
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
	roll_time = 0.0
	_update_sprite(false)


## Gets off; returns the horse you were riding ({} if none).
func get_off() -> Dictionary:
	var horse := mount
	mount = {}
	if not horse.is_empty():
		dismount_time = 0.3
	_update_sprite(false)
	return horse


## Dodge roll along `dir` (or the way you're facing): quick, and nothing can
## hit you while rolling. Returns false if you can't roll right now.
func roll(dir: Vector2) -> bool:
	if riding() or blocking or swing_time > 0.0 or roll_cooldown > 0.0 or roll_time > 0.0:
		return false
	roll_dir = dir.normalized() if dir != Vector2.ZERO else facing
	if roll_dir.x != 0.0:
		ride_side = signf(roll_dir.x)
	stop_fishing()
	roll_time = ROLL_TIME
	roll_cooldown = ROLL_COOLDOWN
	return true


## Plays a short action animation (see player_frames.gd ANIMS) for `duration`.
func play_action(name: String, duration: float) -> void:
	one_shot = name
	one_shot_time = duration
	one_shot_total = duration
	anim_clock = 0.0


## "down", "up" or "side": which of the sheet's views he's seen from.
func view() -> String:
	if facing.x != 0.0:
		return "side"
	return "up" if facing == Vector2.UP else "down"


## The animation he should be showing now.
func current_anim(moving: bool) -> String:
	if riding():
		return "ride" if moving else "ride_still"
	if fish_state != "":
		return "fish_" + fish_state
	if dismount_time > 0.0:
		return "dismount"
	if roll_time > 0.0:
		return "roll"
	if swing_time > 0.0:
		return swing_anim
	if hurt_time > 0.0:
		return "hurt"
	if one_shot_time > 0.0:
		return one_shot
	if blocking and view() == "side":
		return "block_side"
	if blocking and view() == "down":
		return "block_front"
	if moving and not blocking:
		return ("run_" if running else "walk_") + view()
	return "idle_" + view()


## How far through the current action (0..1), for animations spread over it.
func _action_progress(name: String) -> float:
	if name == "roll":
		return 1.0 - roll_time / ROLL_TIME
	if name == "dismount":
		return 1.0 - dismount_time / 0.3
	if name == swing_anim and swing_time > 0.0:
		return 1.0 - swing_time / swing_total
	if name == "fish_reel":
		return 1.0 - fish_timer / REEL_TIME
	if name == one_shot and one_shot_total > 0.0:
		return 1.0 - one_shot_time / one_shot_total
	return 0.0


func _update_sprite(moving: bool) -> void:
	var name := current_anim(moving)
	if name != anim:
		anim = name
		anim_clock = 0.0
	var data: Dictionary = Frames.ANIMS[anim]
	var frames: Array = data["frames"]
	var i := 0
	if data["fps"] > 0.0:
		i = int(anim_clock * data["fps"])
		i = i % frames.size() if data["loop"] else mini(i, frames.size() - 1)
	else:
		i = mini(int(_action_progress(anim) * frames.size()), frames.size() - 1)
	anim_frame = frames[i]
	var tex := frame_texture(_upgraded_frame(anim_frame))
	sprite.texture = tex
	# Every frame faces right. Side views turn with you; the rest follow the
	# way you last moved sideways. The front view faces you and is never mirrored.
	var left := facing.x < 0.0 if (view() == "side" and not riding()) else ride_side < 0.0
	if anim_frame.begins_with("front_") or _faces_you_or_away(anim_frame):
		left = false
	sprite.flip_h = left
	var feet: Vector2 = Frames.FRAMES[anim_frame]
	if left:
		feet.x = tex.get_width() - feet.x
	sprite.position = FEET - feet
	sprite.visible = not (invulnerable > 0.0 and roll_time <= 0.0 and int(invulnerable * 20) % 2 == 0)
	var side := -1.0 if left else 1.0
	hand_pos = FEET + Vector2(10.0 * side, -24.0)
	if Frames.HANDS.has(anim_frame):
		var h: Vector2 = Frames.HANDS[anim_frame]
		if left:
			h.x = tex.get_width() - h.x
		hand_pos = sprite.position + h
	_update_weapon()


## Which upgradable tool each farm-tool swing uses (Game.tool_levels key).
## Whether an upgraded copy of a frame exists (looked up once each).
var _has_frame := {}
const SWING_TOOLS := {"hoe": "hoe", "water": "can", "axe": "axe", "mallet": "mallet", "scythe": "scythe"}


## The frame to show for this frame name: while swinging an upgraded tool,
## its iron or gold copy (made by tools/tool_frames.py), if there is one.
func _upgraded_frame(name: String) -> String:
	# The front-view shield frames draw the Blue Buckler: other shields have
	# repainted copies.
	if name.begins_with("front_shield_") and Game.shield not in ["", "buckler"]:
		return _variant(name + "_" + Game.shield, name)
	if swing_time <= 0.0 or not SWING_TOOLS.has(swing_kind):
		return name
	var level := Game.tool_level(SWING_TOOLS[swing_kind])
	if level == 0:
		return name
	return _variant(name + ["", "_iron", "_gold"][level], name)


## `wanted` if there's a frame by that name, else `fallback`.
func _variant(wanted: String, fallback: String) -> String:
	if not _has_frame.has(wanted):
		_has_frame[wanted] = ResourceLoader.exists("res://assets/sprites/player/%s.png" % wanted)
	return wanted if _has_frame[wanted] else fallback


## The new-style walk's down and up frames (walk4_0..15) face you or away
## from you: mirroring them would only swap his headband tail's side.
func _faces_you_or_away(frame: String) -> bool:
	return frame.begins_with("walk4_") and int(frame.substr(6)) < 16


func frame_texture(name: String) -> Texture2D:
	if not tex_cache.has(name):
		tex_cache[name] = load("res://assets/sprites/player/%s.png" % name)
	return tex_cache[name]


func target_cell() -> Vector2i:
	return farm.world_to_cell(global_position + Vector2(0, 4) + facing * 22)


func use_tool() -> void:
	action_cooldown = 0.25
	var cell := target_cell()
	if fish_state != "":
		_tug_line()
		return
	match tool:
		Tool.HOE:
			_start_swing("hoe", 0.3)
			action_cooldown = 0.35
			for c in tool_cells(cell, Game.tool_level("hoe")):
				if fences and fences.has_fence(c):
					continue
				var problem: String = farm.till_problem(c)
				if problem == "":
					farm.till(c)
				elif c == cell:
					Game.notify(problem)
		Tool.WATER:
			_start_swing("water", 0.4)
			action_cooldown = 0.4
			pour_target = farm.cell_center(cell) - global_position
			for c in tool_cells(cell, Game.tool_level("can")):
				farm.water(c)
		Tool.SEEDS:
			var crop := Game.selected_crop
			if Game.seeds[crop] <= 0:
				Game.notify("Out of %s seeds. Buy more at the shop (%s switches seed type)." % [Game.crop_name(crop), Game.btn("cycle_seed")])
			elif not Game.in_season(crop):
				if farm.tiles.has(cell) and farm.tiles[cell]["tilled"] and not farm.has_crop(cell):
					Game.notify("%s won't grow in %s. Plant them in %s." % [Game.crop_name(crop), Game.season(), Game.crop_seasons_text(crop)])
			elif farm.plant(cell, crop):
				Game.seeds[crop] -= 1
				play_action("kneel", 0.3)
		Tool.SWORD:
			attack()
		Tool.ROD:
			cast()
		Tool.AXE:
			chop()
		Tool.MALLET:
			smash()
		Tool.SCYTHE:
			reap()
		Tool.BUILD:
			build()


## The tiles an upgraded hoe, can or scythe works: level 0 the tile ahead,
## level 1 three across (the tile ahead and its neighbours either side),
## level 2 three across and three deep. The tile ahead comes first.
func tool_cells(cell: Vector2i, level: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = [cell]
	if level == 0:
		return out
	var ahead := Vector2i(roundi(facing.x), roundi(facing.y))
	var side := Vector2i(-ahead.y, ahead.x)
	for depth in (3 if level >= 2 else 1):
		for across in [-1, 0, 1]:
			var c: Vector2i = cell + ahead * depth + side * across
			if c != cell:
				out.append(c)
	return out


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
		_start_swing("hammer", 0.3)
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
			_start_swing("hammer", 0.3)
			action_cooldown = 0.35
			Game.notify(construction.start_house_upgrade())
		else:
			Game.notify("Face your house and press %s to expand it." % Game.btn("use"))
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
		_start_swing("hammer", 0.3)
		action_cooldown = 0.35


## Swings the axe: takes down your own fence piece ahead (refunding its wood),
## or chops the tree in front of you.
func chop() -> void:
	_start_swing("axe", 0.3)
	action_cooldown = 0.4
	var cell := target_cell()
	if fences and fences.has_fence(cell):
		var kind: String = fences.fences[cell].kind
		if Game.BUILDABLES[kind]["tool"] != "axe":
			Game.notify("The axe won't cut stone. Use the mallet%s to take down a wall." % Game.slot_hint(7))
			return
		fences.dismantle(cell)
		Game.notify("Took down the %s. +%d wood (%d)" % [kind, Game.BUILDABLES[kind]["wood"], Game.wood])
		return
	var tree: Node = woodland.tree_in_reach(global_position, facing) if woodland else null
	if tree == null:
		return
	var was: String = tree.stage
	var gained: int = tree.chop(Game.TOOL_POWER[Game.tool_level("axe")])
	if gained > 0:
		Game.wood += gained
		var what := "Timber! Felled a tree." if was == "tree" else "Dug out the stump."
		Game.notify("%s +%d wood (%d)" % [what, gained, Game.wood])
	elif was == "sapling":
		Game.notify("Cleared a sapling.")


## Swings the mallet: takes down your own stone wall ahead (refunding its
## stone), flattens tilled soil back to grass, or breaks the rock in front of you.
func smash() -> void:
	_start_swing("mallet", 0.3)
	action_cooldown = 0.45
	# A destructible deposit in reach takes the blow when the mallet lands
	# (the swing's last frame), once per swing.
	if deposits:
		var target: Node = deposits.target_in_reach(global_position, facing)
		if target:
			pending_strike = target
			strike_in = impact_delay()
			return
	if farm == null:
		return
	var cell := target_cell()
	if fences and fences.has_fence(cell):
		var kind: String = fences.fences[cell].kind
		if Game.BUILDABLES[kind]["tool"] != "mallet":
			Game.notify("Use the axe%s to take down wooden fences and gates." % Game.slot_hint(5))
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
	# The blow lands on the swing's impact frame, once per swing.
	pending_strike = rock
	strike_in = impact_delay()


## The mallet lands on a farm rock: its blow, and any stone it gives.
func _strike_rock(rock: Node) -> void:
	var was: String = rock.stage
	var gained: int = rock.smash(Game.TOOL_POWER[Game.tool_level("mallet")])
	if gained > 0:
		Game.stone += gained
		var what: String = {"big": "The boulder cracks apart!", "mid": "The rock splits!", "small": "Cleared the rubble."}[was]
		Game.notify("%s +%d stone (%d)" % [what, gained, Game.stone])


## Swings the scythe at the crop ahead: a ripe crop goes into the basket,
## a growing one is cut down and lost. The soil stays tilled for replanting.
func reap() -> void:
	_start_swing("scythe", 0.3)
	action_cooldown = 0.35
	var cell := target_cell()
	if farm == null:
		return
	# A wide swing gathers every ripe crop it reaches, but only cuts down a
	# young crop on the tile straight ahead, so you don't lose a row by accident.
	var picked := 0
	var last := ""
	for c in tool_cells(cell, Game.tool_level("scythe")):
		if farm.has_crop(c) and farm.is_ripe(c):
			last = farm.harvest(c)
			Game.produce[last] += 1
			picked += 1
	if picked == 1:
		Game.notify("Harvested a %s! Put it in the shipping bin." % Game.crop_name(last))
	elif picked > 1:
		Game.notify("Harvested %d crops! Put them in the shipping bin." % picked)
	elif farm.has_crop(cell):
		var crop: String = farm.tiles[cell]["crop"]
		farm.destroy_crop(cell)
		Game.notify("Cut down the young %s. The soil is ready to replant." % Game.crop_name(crop))


## Attacks with the equipped weapon in the facing direction. Swords, daggers
## and axes slash: keep swinging and the third swing in a row is a spin that
## hits everything around you.
func attack() -> void:
	var w := Game.weapon_data()
	action_cooldown = w["cooldown"]
	swing_arc = w["arc"]
	var kind: String = w["kind"]
	var arc: float = w["arc"]
	if kind == "slash":
		combo = (combo + 1) % 3 if combo_clock > 0.0 else 0
	_start_swing(kind, clampf(w["cooldown"] * 0.7, 0.1, 0.35))
	if kind == "slash":
		combo_clock = swing_total + COMBO_WINDOW
		if combo == 2:
			swing_anim = "spin"
			arc = PI
		elif facing == Vector2.UP:
			swing_anim = "slash_up"
		elif facing == Vector2.DOWN:
			# The front-view slash has a sword drawn in: only for swords.
			swing_anim = "sword_front" if Game.weapon in FRONT_SWORDS else "slash_down"
		else:
			swing_anim = "slash_b" if combo == 1 else "slash"
	if kind == "bow":
		var arrow := ArrowScript.new()
		arrow.direction = facing
		arrow.max_distance = w["reach"]
		arrow.damage = w["damage"]
		arrow.knockback = w["knockback"]
		arrow.position = position + facing * 14
		get_parent().add_child(arrow)
		return
	for enemy in get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("foes"):
		var to: Vector2 = enemy.global_position - global_position
		if to.length() > w["reach"] + 8.0:
			continue
		# Anything right on top of you always gets hit; otherwise it must be in the cone.
		if to.length() < 14.0 or absf(angle_difference(facing.angle(), to.angle())) <= arc + 0.25:
			enemy.hit(w["damage"], facing if to.length() < 1.0 else to.normalized(), w["knockback"])


## Seconds from the start of the current swing to its impact frame (the last
## frame of its animation, which the swing spreads evenly over its length).
func impact_delay() -> float:
	var n: int = Frames.ANIMS[swing_anim]["frames"].size() if Frames.ANIMS.has(swing_anim) else 1
	return swing_total * float(n - 1) / n


## Starts an action: `kind` is the tool or weapon kind (see SWING_ANIMS).
func _start_swing(kind: String, duration: float) -> void:
	swing_kind = kind
	swing_total = duration
	swing_time = duration
	swing_anim = SWING_ANIMS.get(kind, "slash")
	# Facing down, use the front-view version where there is one.
	if facing == Vector2.DOWN and Frames.ANIMS.has(swing_anim + "_front"):
		swing_anim += "_front"
	anim_clock = 0.0


## Casts the line into the water ahead. Returns false (with a hint) if there's
## no water to fish in there.
func cast() -> bool:
	if not water_check.is_valid():
		return false
	var feet := global_position + Vector2(0, 4)
	var d: float = CAST_REACH[0]
	while d <= CAST_REACH[1]:
		var p := feet + facing * d
		var spot: String = water_check.call(p)
		if spot != "" and water_check.call(p + facing * 6.0) == spot:
			bobber = p + facing * 6.0
			fish_spot = spot
			fish_state = "wait"
			fish_timer = rng.randf_range(Game.FISH_WAIT[0], Game.FISH_WAIT[1])
			fish_on = ""
			if facing.x != 0.0:
				ride_side = facing.x
			return true
		d += 4.0
	Game.notify("Face the water to cast your line.")
	return false


## Space while fishing: hooks the fish if one's biting, else reels in empty.
func _tug_line() -> void:
	match fish_state:
		"bite":
			fish_state = "reel"
			fish_timer = REEL_TIME
		"wait":
			Game.notify("Too soon! You reeled in an empty line.")
			stop_fishing()


## Puts the rod away (walking off, getting hit, ...).
func stop_fishing() -> void:
	fish_state = ""
	fish_on = ""
	fish_timer = 0.0


func _update_fishing(delta: float, dir: Vector2) -> void:
	if dir != Vector2.ZERO or frozen or riding() or tool != Tool.ROD:
		stop_fishing()
		return
	fish_timer -= delta
	if fish_timer > 0.0:
		return
	match fish_state:
		"wait":
			fish_on = Game.pick_fish(fish_spot, rng)
			if fish_on == "":
				# Nothing biting here now: keep waiting.
				fish_timer = rng.randf_range(Game.FISH_WAIT[0], Game.FISH_WAIT[1])
				return
			fish_state = "bite"
			fish_timer = Game.FISH[fish_on]["window"]
			fish_texture(fish_on)
		"bite":
			Game.notify("It got away...")
			stop_fishing()
		"reel":
			Game.add_fish(fish_on)
			Game.notify("You caught a %s! (sells for %dG)" % [Game.item_name(fish_on), Game.sell_price(fish_on)])
			catch_shown = fish_on
			catch_time = 0.9
			stop_fishing()
			play_action("cheer", 0.9)


## Where the line leaves the rod tip now (local position), or the hand if the
## frame has no rod.
func rod_tip() -> Vector2:
	if not Frames.TIPS.has(anim_frame):
		return hand_pos
	var t: Vector2 = Frames.TIPS[anim_frame]
	if sprite.flip_h:
		t.x = sprite.texture.get_width() - t.x
	return sprite.position + t


## Where along each weapon's sprite (from the top, 0..1) his hand grips it.
const GRIPS := {"rusty_sword": 0.8, "dagger": 0.78, "steel_sword": 0.8, "spear": 0.72,
	"axe": 0.82, "greatsword": 0.84}

## How the weapon turns over a swing: start and end angles in degrees
## (0 = pointing up, 90 = pointing the way he faces, 180 = down).
## Weapons the front-view slash frames suit (they draw a sword in his hands).
const FRONT_SWORDS := ["rusty_sword", "steel_sword"]

const SWING_ARCS := {
	"slash": [-40.0, 150.0], "slash_b": [150.0, -20.0],
	"slash_up": [150.0, -30.0], "slash_down": [-40.0, 170.0],
	"thrust": [90.0, 90.0], "spin": [90.0, 450.0],
}


## Puts the equipped weapon in his hand while he swings it, turning it
## through the swing. The sheet's spin frames face back and front, so in
## the spin the blade sweeps all the way round him.
func _update_weapon() -> void:
	var melee := swing_time > 0.0 and SWING_ARCS.has(swing_anim) and GRIPS.has(Game.weapon)
	weapon_sprite.visible = melee and sprite.visible
	if not weapon_sprite.visible:
		return
	var tex: Texture2D = load("res://assets/sprites/weapon_%s.png" % Game.weapon)
	weapon_sprite.texture = tex
	var grip: float = GRIPS[Game.weapon]
	weapon_sprite.offset = Vector2(0, -(tex.get_height() * (grip - 0.5)))
	var arc: Array = SWING_ARCS[swing_anim]
	var t := _action_progress(swing_anim)
	# Ease out: the blade whips through, then slows at the end.
	var e := 1.0 - pow(1.0 - t, 2.0)
	weapon_angle = deg_to_rad(lerpf(arc[0], arc[1], e))
	var left := sprite.flip_h
	weapon_sprite.rotation = -weapon_angle if left else weapon_angle
	weapon_sprite.flip_h = left
	var pos := hand_pos
	if swing_anim == "thrust":
		pos += Vector2(-1.0 if left else 1.0, 0) * 8.0 * sin(t * PI)
	weapon_sprite.position = pos
	# Behind him while the blade is raised over his back, in front otherwise.
	var behind := swing_anim == "spin" and anim_frame == "idle_3"
	move_child(weapon_sprite, 0 if behind else get_child_count() - 1)
	queue_redraw()


## Puts the shield on the farmer's arm while blocking: in front of him from the
## side and the front, on his back arm (behind him) seen from behind.
func _update_shield() -> void:
	# The front-view block frames have the shield drawn in.
	shield_sprite.visible = blocking and sprite.visible and anim != "block_front"
	if not shield_sprite.visible:
		return
	shield_sprite.texture = load("res://assets/sprites/shield_%s.png" % Game.shield)
	var side := -1.0 if sprite.flip_h else 1.0
	match view():
		"side":
			# Braced pose: the shield on his forward arm.
			shield_pos = hand_pos + Vector2(1.0 * side, 2.0)
		"down":
			shield_pos = FEET + Vector2(3.0 * side, -21.0)
		_:
			shield_pos = FEET + Vector2(-2.0 * side, -26.0)
	shield_sprite.position = shield_pos
	shield_sprite.flip_h = sprite.flip_h
	shield_sprite.scale = Vector2.ONE * (0.75 if facing == Vector2.UP else 0.9)
	shield_sprite.modulate = Color(2.2, 2.2, 1.8) if block_flash > 0.0 else Color.WHITE
	move_child(shield_sprite, 0 if facing == Vector2.UP else get_child_count() - 1)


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
	if invulnerable > 0.0 or roll_time > 0.0 or Game.health <= 0:
		return false
	if blocks_hit_from(from):
		block_flash = 0.25
		invulnerable = 0.4
		knockback = (global_position - from).normalized() * 90
		if attacker and attacker.has_method("shoved"):
			attacker.shoved((attacker.global_position - global_position).normalized() * Game.shield_data()["bash"])
		return false
	Game.health = maxi(Game.health - amount, 0)
	stop_fishing()
	invulnerable = 1.0
	hurt_time = HURT_TIME
	swing_time = 0.0
	knockback = (global_position - from).normalized() * 320
	if Game.health <= 0:
		died.emit()
	return true


func _draw() -> void:
	# Soft shadow under the feet (sprite is drawn on top as a child).
	draw_set_transform(Vector2(0, 12), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if swing_time > 0.0 and swing_kind == "water":
		# Droplets falling onto the watered tile.
		var t := 1.0 - swing_time / swing_total
		for i in 5:
			var phase := fmod(t * 2.0 + i * 0.2, 1.0)
			var d := pour_target + Vector2((i - 2) * 4.0, -16.0 + phase * 18.0)
			draw_line(d, d + Vector2(0, 4), Color(0.55, 0.8, 1.0, 1.0 - phase * 0.5), 2.0)
	if fish_state != "":
		_draw_fishing()
	elif catch_time > 0.0:
		var bounce := absf(sin(catch_time * 9.0)) * 2.0
		_draw_fish(catch_shown, FEET + Vector2(0, -52 - bounce), 0.0)
	if weapon_sprite and weapon_sprite.visible and swing_anim != "thrust":
		# A light swoosh following the tip of the blade.
		var arc: Array = SWING_ARCS[swing_anim]
		var reach: float = weapon_sprite.texture.get_height() * GRIPS[Game.weapon]
		var a0 := deg_to_rad(arc[0])
		var side := -1.0 if sprite.flip_h else 1.0
		var pts := PackedVector2Array()
		for i in 9:
			var ang := lerpf(a0, weapon_angle, i / 8.0)
			pts.append(hand_pos + Vector2(sin(ang) * side, -cos(ang)) * reach)
		var cols := PackedColorArray()
		for i in 9:
			cols.append(Color(1, 1, 1, 0.05 + 0.5 * i / 8.0))
		draw_polyline_colors(pts, cols, 3.0)
	if block_flash > 0.0:
		# Spark where the blow landed on the shield.
		var c := (shield_pos if blocking else hand_pos) + facing * 8
		var k := block_flash / 0.25
		for i in 6:
			var d := Vector2.RIGHT.rotated(i * TAU / 6.0 + facing.angle())
			draw_line(c + d * 3.0, c + d * (6.0 + 8.0 * k), Color(1, 1, 0.7, k), 2.0)


## The line, the bobber (dipping when a fish bites), the "!" when it bites,
## and the catch coming out of the water.
func _draw_fishing() -> void:
	var tip := rod_tip()
	var b := bobber - global_position
	var t := Time.get_ticks_msec() / 1000.0
	if fish_state == "reel":
		# The fish comes up out of the water to his hands.
		# The fish flies up out of the water, over his head.
		var k := 1.0 - fish_timer / REEL_TIME
		var over_head := FEET + Vector2(0, -52)
		var fish_pos := b.lerp(over_head, clampf(k * 1.3, 0.0, 1.0)) + Vector2(0, -sin(clampf(k * 1.3, 0.0, 1.0) * PI) * 22.0)
		draw_line(tip, fish_pos, Color(0.95, 0.95, 0.95, 0.8), 1.0)
		_draw_fish(fish_on, fish_pos, sin(t * 30.0) * 0.4)
		if k < 0.2:
			_draw_splash(b, k / 0.2)
		return
	var bob := b + Vector2(0, sin(t * 3.0) * 1.0)
	if fish_state == "bite":
		bob = b + Vector2(0, 3.0 + sin(t * 40.0) * 1.5)
	# A slack line sagging between the rod tip and the bobber.
	var pts := PackedVector2Array()
	for i in 13:
		var f := i / 12.0
		pts.append(tip.lerp(bob, f) + Vector2(0, sin(f * PI) * 6.0))
	draw_polyline(pts, Color(0.95, 0.95, 0.95, 0.85), 1.0)
	# Ripples, then the bobber: red over white.
	var ripple := fmod(t * 0.8, 1.0) if fish_state == "wait" else fmod(t * 3.0, 1.0)
	draw_arc(b + Vector2(0, 2), 3.0 + ripple * 8.0, 0, TAU, 20, Color(1, 1, 1, 0.6 * (1.0 - ripple)), 1.0)
	draw_circle(bob, 2.5, Color(0.95, 0.95, 0.95))
	draw_circle(bob + Vector2(0, -1.5), 2.0, Color(0.85, 0.15, 0.15))
	if fish_state == "bite":
		_draw_splash(b, fmod(t * 4.0, 1.0))
		# "!" over his head.
		var head := sprite.position + Vector2(sprite.texture.get_width() / 2.0, -10.0)
		head.x = FEET.x
		draw_circle(head + Vector2(0, -2), 7.0, Color(1, 1, 1, 0.95))
		draw_rect(Rect2(head + Vector2(-1.5, -7), Vector2(3, 6)), Color(0.85, 0.1, 0.1))
		draw_rect(Rect2(head + Vector2(-1.5, 1), Vector2(3, 2)), Color(0.85, 0.1, 0.1))


func _draw_splash(at: Vector2, k: float) -> void:
	for i in 5:
		var a := -PI / 2.0 + (i - 2) * 0.45
		var d := Vector2(cos(a), sin(a))
		draw_line(at + d * (2.0 + k * 4.0), at + d * (4.0 + k * 8.0), Color(0.8, 0.9, 1.0, 1.0 - k), 1.5)


## A fish's sprite (loaded ahead of drawing: a texture first loaded while
## drawing shows up blank for that frame).
func fish_texture(fish: String) -> Texture2D:
	var key := "fish_" + fish
	if not tex_cache.has(key):
		tex_cache[key] = load("res://assets/sprites/%s.png" % key)
	return tex_cache[key]


func _draw_fish(fish: String, at: Vector2, angle: float) -> void:
	var tex := fish_texture(fish)
	draw_set_transform(at, angle, Vector2.ONE * 1.3)
	draw_texture(tex, -tex.get_size() / 2.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
