extends Node
## Headless smoke test: drives the game logic through a few days, the building
## interiors and a raid.
## Run: godot --headless --path . res://tests/smoke_test.tscn

var failures := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("PASS ", what)
	else:
		failures += 1
		printerr("FAIL ", what)


func _ready() -> void:
	var main: Node2D = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.set_process(false)  # freeze the clock
	# Story scenes would pop up all through these tests; the story section
	# near the end clears this and plays them on purpose.
	for b in main.StoryData.BEATS:
		Game.story_done[b["id"]] = 1
	var farm = main.farm
	var player = main.player
	var cell := Vector2i(18, 15)

	# The day starts in the house; walk out through the door gap.
	check(main.location == "house", "day starts at home")
	player.global_position = main.interiors["house"].entry_point() + Vector2(0, 30)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(main.location == "outside" and not player.indoors, "walking through the door leaves the house")

	check(farm.till(cell), "till field tile")
	check(not farm.till(Vector2i(0, 0)), "cannot till the tree line")
	check(farm.till(Vector2i(36, 15)), "you can till open grass anywhere on the farm")
	check(not farm.till(Vector2i(45, 5)), "but not the wild ground of the orchard terrace")
	check(not farm.till(Vector2i(20, 12)), "the hoe won't break up the road")
	check(not farm.till(Vector2i(31, 18)), "or the cobblestones")
	check(not farm.till(Vector2i(15, 32)), "or the pond")
	check(not farm.till(Vector2i(20, 26)), "or a cliff")
	var tree_cell: Vector2i = farm.world_to_cell(main.woodland.trees[0].position - Vector2(0, 4))
	check(not farm.till(tree_cell), "can't till under a tree")
	check(not farm.till(farm.world_to_cell(main.HOUSE_BASE - Vector2(0, 60))), "can't till inside the house")
	check(main._tree_spot_blocked(farm.cell_center(Vector2i(36, 15)) + Vector2(0, 10)), "trees and rocks don't sprout on tilled soil")
	farm.plant(Vector2i(36, 15), "turnip")
	player.global_position = farm.cell_center(Vector2i(36, 15)) + Vector2(-26, -4)
	player.facing = Vector2.RIGHT
	player.smash()
	check(farm.has_crop(Vector2i(36, 15)), "the mallet won't flatten soil with a crop on it")
	farm.destroy_crop(Vector2i(36, 15))
	player.smash()
	check(not farm.tiles.has(Vector2i(36, 15)), "the mallet flattens empty tilled soil back to grass")
	check(not main._tree_spot_blocked(farm.cell_center(Vector2i(36, 15)) + Vector2(0, 10)), "grass again: trees can sprout there")
	check(farm.till(Vector2i(36, 15)), "and it can be tilled again")
	player.global_position = Vector2(700, 560)
	check(farm.plant(cell, "turnip"), "plant turnip")
	for d in 3:
		farm.water(cell)
		main._end_day("test")
	check(farm.is_ripe(cell), "turnip ripe after 3 watered days")
	check(Game.crop_stage("turnip", 0) == 0 and Game.crop_stage("turnip", 3) == 4, "turnip seed and ripe sprites")
	var stages_seen := {}
	for age in Game.CROPS["cabbage"]["days"] + 1:
		stages_seen[Game.crop_stage("cabbage", age)] = true
	check(stages_seen.size() == Game.CROPS["cabbage"]["stages"], "cabbage shows every growth stage")
	for crop in Game.CROP_ORDER:
		for i in Game.CROPS[crop]["stages"]:
			if not ResourceLoader.exists("res://assets/sprites/crop_%s_%d.png" % [crop, i]):
				check(false, "missing sprite crop_%s_%d" % [crop, i])
	check(main.location == "house", "wake up at home")

	main._exit_building()
	player.global_position = farm.cell_center(cell) - Vector2(0, 26)
	player.facing = Vector2.DOWN
	main._on_interact(player.target_cell())
	check(Game.produce["turnip"] == 1, "harvest adds produce")

	main._ship_produce()
	var gold_before: int = Game.gold
	main._end_day("test")
	check(Game.gold == gold_before + 60, "shipping pays out next morning")
	main._exit_building()

	# The clock runs outside but pauses indoors.
	main.set_process(true)
	var t0: int = Game.minutes
	main._process(main.SECONDS_PER_TICK)
	check(Game.minutes == t0 + 10, "clock runs outdoors")
	main._enter("barn")
	t0 = Game.minutes
	main._process(main.SECONDS_PER_TICK * 5)
	check(Game.minutes == t0, "clock paused indoors")
	main._exit_building()
	main.set_process(false)

	# Pressing E at an outdoor door enters the building.
	player.global_position = main.doors["shop"]
	main._on_interact(Vector2i.ZERO)
	check(main.location == "shop" and player.indoors, "enter shop at its door")

	# Shop: buy seeds at the counter.
	player.global_position = main.interiors["shop"].spot("counter")
	main._on_interact(Vector2i.ZERO)
	var seed_menu = main.hud.seed_menu
	check(main.hud.dialogue.visible and main.hud.dialogue.name_label.text == "Tessa", "the shop counter starts a chat with Tessa")
	_pick_option(main, "Buy seeds")
	check(seed_menu.visible and player.frozen and not main.hud.dialogue.visible, "choosing Buy seeds opens the seed menu")
	Game.gold = 200
	Game.day = 57  # Fall 1: carrots, cabbage and corn are all in season
	var carrots_before: int = Game.seeds["carrot"]
	check(seed_menu.buy("carrot", 1) == 1 and Game.seeds["carrot"] == carrots_before + 1 and Game.gold == 170,
		"buy one carrot seed")
	check(Game.selected_crop == "carrot", "buying a crop selects it for planting")
	check(seed_menu.buy("cabbage", 5) == 2 and Game.gold == 10, "buy 5 only buys what you can afford")
	check(seed_menu.buy("corn", 1) == 0 and Game.seeds["corn"] == 0, "can't buy seeds without gold")
	Game.selected_crop = "turnip"
	Game.cycle_crop()
	check(Game.selected_crop == "carrot", "Q skips to the next seed type you own")
	Game.cycle_crop()
	check(Game.selected_crop == "cabbage", "Q skips seed types you have none of")
	seed_menu.close()
	check(not player.frozen, "closing the seed menu unfreezes the farmer")
	Game.gold = 200
	Game.day = 1
	main._exit_building()
	check(main.location == "town" and player.area == "town" and not player.indoors, "leaving the shop puts you in town")
	main.go_to_farm()
	check(main.location == "outside" and player.area == "farm", "the west road leads back to the farm")

	# Barn: resting in the hay restores health once a day.
	Game.health = 3
	main._enter("barn")
	player.global_position = main.interiors["barn"].spot("hay")
	main._on_interact(Vector2i.ZERO)
	check(Game.health == Game.max_health, "hay restores health")
	main._exit_building()

	# House: sleeping in bed ends the day.
	var day_before: int = Game.day
	main._enter("house")
	player.global_position = main.interiors["house"].spot("bed")
	main._on_interact(Vector2i.ZERO)
	check(Game.day == day_before + 1 and main.location == "house", "sleep in bed, wake at home")
	main._exit_building()

	# Raid: thieves steal a crop.
	farm.till(Vector2i(20, 15))
	farm.plant(Vector2i(20, 15), "turnip")
	main.rng.seed = 7  # fixed spawn spots, so the timing below is reliable
	main._start_raid()
	check(get_tree().get_nodes_in_group("enemies").size() >= 2, "raid spawns thieves")
	player.global_position = Vector2(1500, 700)
	# They find their way in around the cliffs and trees (some come a long way).
	for i in 60 * 30:
		await get_tree().physics_frame
		if not farm.has_crop(Vector2i(20, 15)):
			break
	check(not farm.has_crop(Vector2i(20, 15)), "thieves steal crops")

	# Indoors you are safe: thieves don't hurt you.
	Game.health = Game.max_health
	main._enter("house")
	for i in 60 * 3:
		await get_tree().physics_frame
	check(Game.health == Game.max_health, "safe from thieves indoors")
	player.global_position = main.interiors["house"].spot("bed")
	var day_now: int = Game.day
	main._on_interact(Vector2i.ZERO)
	check(Game.day == day_now, "can't sleep during a raid")
	main._exit_building()

	# --- Weapons -------------------------------------------------------------
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	player.invulnerable = 1000.0  # keep the farmer standing during weapon tests
	player.tool = player.Tool.SWORD
	player.facing = Vector2.RIGHT
	player.global_position = Vector2(700, 560)

	# Forge: enter, can't afford, then buy and equip.
	main._enter("smithy")
	check(main.location == "smithy", "enter Ronan's forge")
	player.global_position = main.interiors["smithy"].spot("anvil")
	main._on_interact(Vector2i.ZERO)
	var menu = main.hud.weapon_menu
	_pick_option(main, "Weapons, shields and tools")
	check(menu.visible and player.frozen, "the anvil, then See weapons, opens Ronan's menu and freezes the farmer")
	Game.gold = 100
	menu.choose("greatsword")
	check("greatsword" not in Game.owned_weapons and Game.gold == 100, "can't buy without enough gold")
	Game.gold = 5000
	for id in ["dagger", "steel_sword", "spear", "bow", "axe", "greatsword"]:
		menu.choose(id)
	check(Game.owned_weapons.size() == 7 and Game.gold == 5000 - 3550, "buy every weapon")
	menu.choose("rusty_sword")
	check(Game.weapon == "rusty_sword", "equip an owned weapon")
	menu.close()
	check(not menu.visible and not player.frozen, "closing the menu unfreezes the farmer")
	main._exit_building()
	main.go_to_farm()
	player.facing = Vector2.RIGHT
	player.global_position = Vector2(700, 560)
	Game.cycle_weapon()
	check(Game.weapon == "dagger", "R cycles to the next owned weapon")

	# Each weapon deals its damage to a thief within reach.
	for id in Game.WEAPON_ORDER:
		if id == "bow":
			continue
		Game.weapon = id
		var w: Dictionary = Game.WEAPONS[id]
		var thief = _spawn_thief(main, player.global_position + Vector2(w["reach"] - 6.0, 0), 20)
		player.attack()
		check(thief.hp == 20 - w["damage"], "%s hits for %d" % [w["name"], w["damage"]])
		thief.free()

	# Reach matters: the spear hits a thief the rusty sword can't.
	var far = _spawn_thief(main, player.global_position + Vector2(56, 0), 20)
	Game.weapon = "rusty_sword"
	player.attack()
	check(far.hp == 20, "rusty sword can't reach 56px")
	Game.weapon = "spear"
	player.attack()
	check(far.hp == 18, "spear reaches 56px")
	far.free()

	# Swords don't hit behind you.
	var behind = _spawn_thief(main, player.global_position - Vector2(30, 0), 20)
	Game.weapon = "steel_sword"
	player.attack()
	check(behind.hp == 20, "sword doesn't hit behind")
	behind.free()

	# Bow: the arrow flies and hits a distant thief.
	Game.weapon = "bow"
	var target = _spawn_thief(main, player.global_position + Vector2(200, 0), 20)
	target.speed = 0.0
	player.attack()
	for i in 40:
		await get_tree().physics_frame
	check(target.hp == 19, "arrow hits a thief 200px away")
	target.free()

	# A thief knocked to 0 HP is driven off with a bounty.
	Game.weapon = "greatsword"
	var weak = _spawn_thief(main, player.global_position + Vector2(30, 0), 4)
	var gold_now: int = Game.gold
	player.attack()
	await get_tree().process_frame
	check(not is_instance_valid(weak) and Game.gold > gold_now, "greatsword drives off a thief for a bounty")

	# --- Shields -------------------------------------------------------------
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	player.invulnerable = 0.0
	player.facing = Vector2.RIGHT
	player.global_position = Vector2(700, 560)

	# No shield: a frontal hit hurts.
	Game.health = 10
	check(player.hurt(1, player.global_position + Vector2(20, 0)) and Game.health == 9, "no shield: hit hurts")
	player.invulnerable = 0.0

	# Buy shields at the forge.
	main._enter("smithy")
	player.global_position = main.interiors["smithy"].spot("anvil")
	main.open_weapon_menu()
	menu.show_tab(1)
	Game.gold = 100
	menu.choose_shield("buckler")
	check(Game.owned_shields.is_empty() and Game.shield == "", "can't buy a shield without gold")
	Game.gold = 1000
	menu.choose_shield("buckler")
	check(Game.shield == "buckler" and Game.gold == 750, "buy and equip the buckler")
	menu.choose_shield("buckler")
	check(Game.shield == "", "choosing the equipped shield puts it away")
	menu.choose_shield("buckler")
	menu.close()
	main._exit_building()
	main.go_to_farm()
	player.facing = Vector2.RIGHT
	player.global_position = Vector2(700, 560)

	# Holding Block raises the shield, locks facing and slows you down.
	player.swing_time = 0.0  # can't raise a shield mid-swing
	Input.action_press("block")
	Input.action_press("move_left")
	var x0: float = player.global_position.x
	for i in 30:
		await get_tree().physics_frame
	var blocked_speed: float = (x0 - player.global_position.x) / 0.5
	check(player.blocking, "holding Block raises the shield")
	check(player.facing == Vector2.RIGHT, "facing stays locked while blocking")
	check(blocked_speed < player.SPEED * 0.6, "blocking slows you down (%.0f px/s)" % blocked_speed)
	Input.action_release("move_left")

	# Raised shield stops frontal hits and shoves the attacker back.
	var attacker = _spawn_thief(main, player.global_position + Vector2(18, 0), 5)
	Game.health = 10
	player.invulnerable = 0.0
	var hurt_front: bool = player.hurt(1, attacker.global_position, attacker)
	check(not hurt_front and Game.health == 10, "raised shield blocks a frontal hit")
	check(attacker.knockback.x > 200.0, "blocked thief is shoved back")
	player.invulnerable = 0.0
	check(player.hurt(1, player.global_position + Vector2(-20, 0)) and Game.health == 9,
		"raised shield doesn't cover your back")
	player.invulnerable = 0.0
	Game.health = 10
	check(player.hurt(1, player.global_position + Vector2(4, 20)), "buckler doesn't cover hits from below (60° guard)")
	attacker.free()

	# Can't attack while blocking.
	player.tool = player.Tool.SWORD
	Input.action_press("use")
	await get_tree().physics_frame
	check(player.swing_time == 0.0, "can't swing while blocking")
	Input.action_release("use")
	Input.action_release("block")
	await get_tree().physics_frame
	check(not player.blocking, "releasing Block lowers the shield")

	# Lowered shields: the buckler never auto-blocks; the warden's often does.
	Game.health = 10
	var blocked := 0
	for i in 100:
		player.invulnerable = 0.0
		Game.health = 10
		if not player.hurt(1, player.global_position + Vector2(20, 0)):
			blocked += 1
	check(blocked == 0, "lowered buckler never auto-blocks")
	Game.owned_shields.append("warden")
	Game.shield = "warden"
	player.rng.seed = 42
	blocked = 0
	for i in 400:
		player.invulnerable = 0.0
		Game.health = 10
		if not player.hurt(1, player.global_position + Vector2(20, 0)):
			blocked += 1
	check(blocked > 100 and blocked < 180, "lowered warden's shield auto-blocks ~35%% (%d/400)" % blocked)
	Game.health = 10

	# --- Character animations (from the character sheet) ------------------------
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	player.invulnerable = 0.0
	player.swing_time = 0.0
	player.global_position = Vector2(700, 560)
	player.facing = Vector2.DOWN
	player.hurt_time = 0.0
	await get_tree().physics_frame
	check(player.anim == "idle_down", "standing still plays the idle animation")
	check(player.anim_frame == "walk4_0" and not player.sprite.flip_h, "facing down shows his front view")
	player.ride_side = -1.0
	Input.action_press("move_down")
	for i in 8:
		await get_tree().physics_frame
	Input.action_release("move_down")
	check(player.anim == "walk_down" and player.anim_frame.begins_with("walk4_") and not player.sprite.flip_h,
		"walking down uses the front-view walk, never mirrored")
	player.global_position = Vector2(700, 560)
	Input.action_press("move_up")
	for i in 8:
		await get_tree().physics_frame
	Input.action_release("move_up")
	check(player.anim == "walk_up" and int(player.anim_frame.substr(6)) in range(8, 16) and not player.sprite.flip_h,
		"walking up uses the back-view walk from the same sheet, never mirrored")
	player.ride_side = 1.0
	player.global_position = Vector2(700, 560)
	player.facing = Vector2.DOWN
	await get_tree().physics_frame
	var anims_ok := true
	for anim_name in player.Frames.ANIMS:
		for fr in player.Frames.ANIMS[anim_name]["frames"]:
			if not player.Frames.FRAMES.has(fr) or player.frame_texture(fr) == null:
				anims_ok = false
				print("  missing frame ", fr, " in ", anim_name)
	check(anims_ok, "every animation's frames were cut from the sheet")
	player.facing = Vector2.LEFT
	Input.action_press("move_left")
	for i in 3:
		await get_tree().physics_frame
	check(player.anim == "walk_side" and player.sprite.flip_h, "walking left plays the side walk, mirrored")
	var shown: Texture2D = player.sprite.texture
	var feet_px: Vector2 = player.Frames.FRAMES[player.anim_frame]
	feet_px.x = shown.get_width() - feet_px.x
	check((player.sprite.position + feet_px).distance_to(player.FEET) < 0.01, "each frame is placed by his feet")
	Input.action_press("run")
	for i in 3:
		await get_tree().physics_frame
	var run_x: float = player.global_position.x
	for i in 10:
		await get_tree().physics_frame
	check(player.anim == "run_side" and run_x - player.global_position.x > 10 * player.SPEED / 60.0 * 1.4,
		"holding C runs (faster, with the running frames)")
	Input.action_release("run")
	Input.action_release("move_left")
	await get_tree().physics_frame
	player.global_position = Vector2(700, 560)
	var expected := {Vector2.RIGHT: "slash", Vector2.LEFT: "slash", Vector2.DOWN: "sword_front", Vector2.UP: "slash_up"}
	Game.weapon = "steel_sword"
	for f in expected:
		player.facing = f
		player.action_cooldown = 0.0
		player.combo_clock = 0.0
		player.attack()
		await get_tree().physics_frame
		check(player.anim == expected[f], "%s attack plays %s" % [f, expected[f]])
		if f == Vector2.DOWN:
			check(player.anim_frame.begins_with("front_sword_") and not player.weapon_sprite.visible,
				"facing down he slashes with the front-view frames (sword drawn in, none floating)")
			continue
		check(player.weapon_sprite.visible and player.weapon_sprite.texture.resource_path.ends_with("weapon_steel_sword.png")
			and player.weapon_sprite.position.distance_to(player.hand_pos) < 9.0,
			"%s attack swings the steel sword in his hand" % f)
	# Weapons other than swords keep the old down-slash with the weapon in hand.
	Game.weapon = "dagger"
	player.facing = Vector2.DOWN
	player.action_cooldown = 0.0
	player.combo_clock = 0.0
	player.attack()
	await get_tree().physics_frame
	check(player.anim == "slash_down" and player.weapon_sprite.visible, "facing down, a dagger swings in his hand")
	Game.weapon = "steel_sword"
	player.swing_time = 0.0
	# Front-view hoe, showing the upgraded head.
	player.facing = Vector2.DOWN
	Game.tool_levels["hoe"] = 1
	player._start_swing("hoe", 0.3)
	await get_tree().physics_frame
	check(player.anim == "hoe_front" and player.anim_frame.begins_with("front_hoe_") and player.sprite.texture.resource_path.ends_with("_iron.png"),
		"facing down he hoes with the front-view frames, iron head and all")
	Game.tool_levels["hoe"] = 0
	player.swing_time = 0.0
	player.facing = Vector2.RIGHT
	await get_tree().physics_frame
	# Keep swinging: slash, slash back, then a spin that hits all round.
	player.facing = Vector2.RIGHT
	player.swing_time = 0.0
	player.combo_clock = 0.0
	var spun = _spawn_thief(main, player.global_position + Vector2(-26, 0), 9)
	var combo_seen: Array[String] = []
	for k in 3:
		player.swing_time = 0.0
		player.action_cooldown = 0.0
		player.attack()
		combo_seen.append(player.swing_anim)
	check(combo_seen == (["slash", "slash_b", "spin"] as Array[String]), "three swings in a row: slash, back-slash, spin (%s)" % [combo_seen])
	check(spun.hp < 9, "the spin hits a thief behind you")
	spun.remove_from_group("enemies")
	spun.free()
	player.swing_time = 0.0
	player.combo_clock = 0.0
	Game.weapon = "spear"
	player.action_cooldown = 0.0
	player.attack()
	await get_tree().physics_frame
	check(player.anim == "thrust" and player.weapon_sprite.visible
		and player.weapon_sprite.texture.resource_path.ends_with("weapon_spear.png"), "the spear thrusts, spear in hand")
	var angle_a: float = player.weapon_angle
	for i in 4:
		await get_tree().physics_frame
	check(is_equal_approx(player.weapon_angle, angle_a), "the spear stays pointed forward as it thrusts")
	player.swing_time = 0.0
	Game.weapon = "axe"
	player.action_cooldown = 0.0
	player.combo_clock = 0.0
	player.attack()
	await get_tree().physics_frame
	var axe_a: float = player.weapon_angle
	for i in 6:
		await get_tree().physics_frame
	check(player.weapon_sprite.texture.resource_path.ends_with("weapon_axe.png") and player.weapon_angle > axe_a + 0.3,
		"the battle axe is swung through an arc")
	player.swing_time = 0.0
	await get_tree().physics_frame
	check(not player.weapon_sprite.visible, "the weapon is put away after the swing")
	player.swing_time = 0.0
	Game.weapon = "bow"
	player.action_cooldown = 0.0
	player.attack()
	await get_tree().physics_frame
	check(player.anim == "bow", "the bow draws and shoots")
	player.swing_time = 0.0
	Game.weapon = "rusty_sword"
	await get_tree().physics_frame
	Input.action_press("block")
	await get_tree().physics_frame
	check(player.blocking and player.shield_sprite.visible and player.shield_sprite.position == player.shield_pos,
		"blocking holds the shield up in front of him")
	check(player.anim == "block_side" and player.shield_sprite.position.distance_to(player.hand_pos) < 4.0,
		"from the side he braces behind the shield, held in his forward hand")
	player.facing = Vector2.DOWN
	await get_tree().physics_frame
	check(player.anim == "block_front" and player.anim_frame.begins_with("front_shield_") and not player.shield_sprite.visible,
		"facing down he holds the shield in front of him (drawn in the front-view frames)")
	var bt_shield := Game.shield
	Game.shield = "kite"
	await get_tree().physics_frame
	check(player.sprite.texture.resource_path.ends_with("_kite.png"), "the front-view shield shows the one he has (kite shield colours)")
	Game.shield = bt_shield
	player.facing = Vector2.RIGHT
	Input.action_release("block")
	await get_tree().physics_frame
	check(not player.shield_sprite.visible, "lowering the shield puts it away")
	# Dodge roll: quick, and nothing can hit you mid-roll.
	player.roll_cooldown = 0.0
	var roll_x: float = player.global_position.x
	check(player.roll(Vector2.RIGHT), "V rolls")
	await get_tree().physics_frame
	check(player.anim == "roll" and player.global_position.x > roll_x, "rolling plays the roll and moves you")
	var hp_roll := Game.health
	player.invulnerable = 0.0
	check(not player.hurt(1, player.global_position + Vector2(20, 0)) and Game.health == hp_roll, "you can't be hit mid-roll")
	check(not player.roll(Vector2.LEFT), "you can't roll again straight away")
	for i in 30:
		await get_tree().physics_frame
	check(player.hurt(1, player.global_position + Vector2(20, 0)), "after the roll you can be hit again")
	await get_tree().physics_frame
	check(player.anim == "hurt", "getting hit plays the hurt flinch")
	player.invulnerable = 0.0
	player.hurt_time = 0.0
	Game.health = 10

	# --- Farm tool animations ------------------------------------------------
	player.swing_time = 0.0
	player.facing = Vector2.RIGHT
	player.global_position = farm.cell_center(Vector2i(24, 17)) - Vector2(24, 4)
	player.tool = player.Tool.HOE
	player.use_tool()
	await get_tree().physics_frame
	check(player.swing_kind == "hoe" and player.anim == "hoe", "the hoe plays the hoeing animation")
	player.swing_time = 0.0
	player.action_cooldown = 0.0
	player.tool = player.Tool.WATER
	player.use_tool()
	await get_tree().physics_frame
	check(player.anim == "water" and farm.tiles[player.target_cell()]["watered"], "the watering can pours and waters the tile")
	player.swing_time = 0.0
	player.action_cooldown = 0.0
	player.tool = player.Tool.SEEDS
	var seeds_before: int = Game.seeds[Game.selected_crop]
	if Game.in_season(Game.selected_crop) and seeds_before > 0:
		player.use_tool()
		await get_tree().physics_frame
		check(player.anim == "kneel", "planting kneels down")
	player.one_shot_time = 0.0

	# --- Inventory (pause_scr screen) and controller -----------------------------------
	var pause_scr: Control = main.hud.pause_menu
	var inv: Control = pause_scr.inventory
	var tool_keep: int = player.tool
	var weapon_keep: String = Game.weapon
	var crop_keep: String = Game.selected_crop
	player.tool = player.Tool.AXE
	pause_scr.open_inventory()
	check(get_tree().paused and inv.visible and inv.page == 0 and not pause_scr.menu.visible,
		"the inventory opens on the pause screen (game paused), on the Tools page")
	check(inv.entries.size() == 7 and inv.entries[inv.selected]["tool"] == player.tool,
		"Tools lists all 7 tools, starting on the one in hand")
	inv.selected = 0
	inv.pick()
	check(player.tool == player.Tool.HOE, "picking the hoe puts it in hand")
	inv.move(1, 0)
	inv.move(1, 0)
	check(inv.selected == 2, "moving right walks along the slots")
	inv.move(0, 1)
	check(inv.selected == 2, "moving down off the last row stays put")
	inv.show_page(inv.page + 1)
	check(inv.page == 1 and inv.entries.size() == Game.WEAPON_ORDER.size(), "next page: Weapons, every weapon shown")
	var unowned: Array = inv.entries.filter(func(e): return not e["owned"])
	if not unowned.is_empty():
		inv.selected = inv.entries.find(unowned[0])
		inv.pick()
		check(Game.weapon == weapon_keep and inv.feedback.contains("forge"), "an unowned weapon can't be equipped: it says where to buy it")
	inv.selected = inv.entries.find(inv.entries.filter(func(e): return e["owned"])[0])
	inv.pick()
	check(Game.weapon == inv.entries[inv.selected]["id"] and player.tool == player.Tool.SWORD, "picking an owned weapon equips it and takes it in hand")
	inv.show_page(3)
	var with_seeds: Array = inv.entries.filter(func(e): return Game.seeds[e["id"]] > 0)
	inv.selected = inv.entries.find(with_seeds[0])
	inv.pick()
	check(Game.selected_crop == with_seeds[0]["id"] and player.tool == player.Tool.SEEDS, "picking seeds readies them for planting")
	Game.produce["egg"] += 2
	inv.show_page(4)
	check(inv.entries.any(func(e): return e["id"] == "egg" and e["count"] == "x%d" % Game.produce["egg"]),
		"Items shows the basket, with counts")
	Game.produce["egg"] -= 2
	inv.show_page(5)
	check(inv.page == 0, "pages wrap round")
	inv.back_requested.emit()
	check(pause_scr.menu.visible and not inv.visible and get_tree().paused, "back goes to the pause menu")
	check(pause_scr.menu.choose_label("Inventory") and inv.visible, "the pause_scr menu has an Inventory option")
	inv.close_requested.emit()
	check(not get_tree().paused and not pause_scr.visible, "closing returns to the game")
	var pad_ok := true
	for act in ["use", "interact", "menu", "inventory", "move_left", "block", "tool_next", "tool_prev", "page_next"]:
		if not InputMap.action_get_events(act).any(func(ev): return ev is InputEventJoypadButton or ev is InputEventJoypadMotion):
			pad_ok = false
	check(pad_ok, "every main action has a controller button")
	player.tool = player.Tool.HOE
	var prev_ev := InputEventAction.new()
	prev_ev.action = "tool_prev"
	prev_ev.pressed = true
	Input.parse_input_event(prev_ev)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(player.tool == player.TOOL_COUNT - 1, "previous tool (LB) wraps from the hoe to the last tool")
	var prev_up := InputEventAction.new()
	prev_up.action = "tool_prev"
	prev_up.pressed = false
	Input.parse_input_event(prev_up)
	player.tool = tool_keep
	Game.weapon = weapon_keep
	Game.selected_crop = crop_keep
	# Mouse: hover shows a slot, click picks it, tabs and the wheel change page.
	player.tool = player.Tool.AXE
	pause_scr.open_inventory()
	await get_tree().process_frame
	var vp := get_viewport()
	var slot_at := func(i: int) -> Vector2:
		return (inv.slots[i]["root"] as Control).get_global_rect().get_center()
	var mouse_to := func(p: Vector2) -> void:
		var mv := InputEventMouseMotion.new()
		mv.position = p
		mv.global_position = p
		vp.push_input(mv, true)
	var click := func(p: Vector2, button: int) -> void:
		for down in [true, false]:
			var mb := InputEventMouseButton.new()
			mb.position = p
			mb.global_position = p
			mb.button_index = button
			mb.pressed = down
			vp.push_input(mb, true)
	mouse_to.call(slot_at.call(1))
	await get_tree().process_frame
	check(inv.selected == 1 and inv.detail_name.text.begins_with(Game.tool_name("can")), "pointing at a slot shows it")
	click.call(slot_at.call(0), MOUSE_BUTTON_LEFT)
	await get_tree().process_frame
	check(inv.selected == 0 and player.tool == player.Tool.HOE, "clicking a slot picks it (the hoe goes in hand)")
	click.call((inv.tab_labels[3] as Control).get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	await get_tree().process_frame
	check(inv.page == 3, "clicking a page's name opens it (Seeds)")
	click.call(slot_at.call(0), MOUSE_BUTTON_WHEEL_DOWN)
	await get_tree().process_frame
	check(inv.page == 4, "the wheel turns the page")
	click.call(slot_at.call(0), MOUSE_BUTTON_RIGHT)
	await get_tree().process_frame
	check(not inv.visible and pause_scr.menu.visible, "right-click goes back to the pause menu")
	pause_scr.menu.choose_label("Inventory")
	await get_tree().process_frame
	click.call((inv.close_button as Control).get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	await get_tree().process_frame
	check(not pause_scr.visible and not get_tree().paused, "the Close button returns to the game")
	Game.set_using_pad(false)
	player.tool = tool_keep

	# Hints follow the device: a controller button switches them to controller names.
	check(not Game.using_pad and main.hud.hint_label.text.begins_with("Space use"), "keyboard hints to start with")
	var pad_press := InputEventJoypadButton.new()
	pad_press.button_index = JOY_BUTTON_RIGHT_STICK
	pad_press.pressed = true
	Game._input(pad_press)
	check(Game.using_pad, "pressing a controller button switches to controller hints")
	check(main.hud.hint_label.text.begins_with("X use  A act") and main.hud.hint_label.text.contains("LT block")
		and main.hud.slots[9]["key"].text == "LT" and main.hud.slots[0]["key"].text == "",
		"the hint line and hotbar name controller buttons (%s)" % main.hud.hint_label.text)
	main.hud.pause_menu.open_inventory()
	check(main.hud.pause_menu.inventory.detail_hint.text.contains("LB / RB") and main.hud.pause_menu.inventory.detail_hint.text.contains("Close: Back"),
		"the inventory's hint names LB / RB, A and B")
	main.hud.pause_menu.close()
	player.tool = player.Tool.SEEDS
	main.hud._update_hotbar()
	check(main.hud.bottom_label.text.contains("RS left/right"), "the seed hint says how to change seeds on a controller")
	# PlayStation and Switch names.
	check(Game.pad_style_for("PS5 Controller") == "playstation" and Game.pad_style_for("Sony DualShock 4") == "playstation"
		and Game.pad_style_for("Nintendo Switch Pro Controller") == "switch" and Game.pad_style_for("Xbox Series Controller") == "xbox"
		and Game.pad_style_for("Generic USB Gamepad") == "xbox", "controllers are recognised by name")
	var style_keep: String = Game.pad_style_setting
	Game.pad_style_setting = "auto"
	Game.detected_pad = "playstation"
	main.hud._update_hints()
	check(main.hud.hint_label.text.begins_with("Square use  Cross act  L2 block  R2 run  Circle roll  Triangle ride  Share items")
		and main.hud.slots[9]["key"].text == "L2", "PlayStation names: %s" % main.hud.hint_label.text)
	check(main.hud.hint_label.position.x + main.hud.hint_label.get_minimum_size().x <= 960,
		"the longer PlayStation hint line still fits on screen")
	check(Game.btn("page") == "L1 / R1" and Game.btn("menu") == "Options" and Game.btn("cycle_seed") == "R-stick left/right",
		"PlayStation shoulders, Options and the right stick")
	Game.detected_pad = "switch"
	main.hud._update_hints()
	check(main.hud.hint_label.text.begins_with("Y use  A act  ZL block  ZR run  B roll  X ride  (-) items")
		and Game.btn("pick") == "A" and Game.btn("leave") == "B" and Game.btn("back") == "B" and Game.btn("menu") == "(+)",
		"Switch names, with A to confirm and B to go back: %s" % main.hud.hint_label.text)
	Game.apply_face_buttons()
	check(Game.face_button("interact") == JOY_BUTTON_B and Game.face_button("ui_accept") == JOY_BUTTON_B
		and Game.face_button("roll") == JOY_BUTTON_A and Game.face_button("ui_cancel") == JOY_BUTTON_A,
		"on Switch, the right button (A) confirms and the bottom one (B) goes back")
	Game.detected_pad = "xbox"
	Game.apply_face_buttons()
	check(Game.face_button("interact") == JOY_BUTTON_A and Game.face_button("ui_accept") == JOY_BUTTON_A
		and Game.face_button("roll") == JOY_BUTTON_B and Game.face_button("ui_cancel") == JOY_BUTTON_B
		and InputMap.action_get_events("interact").filter(func(ev): return ev is InputEventJoypadButton).size() == 1,
		"on Xbox the bottom button (A) confirms again, with no doubled-up buttons")
	Game.set_pad_style("switch")
	check(Game.face_button("ui_accept") == JOY_BUTTON_B, "choosing Switch in the pause menu swaps them too")
	Game.detected_pad = "xbox"
	Game.set_pad_style("playstation")
	check(Game.btn("interact") == "Cross", "the pause menu setting can force PlayStation names on any controller")
	var cfg_check := ConfigFile.new()
	cfg_check.load(Game.SETTINGS_PATH)
	check(cfg_check.get_value("controls", "button_names", "") == "playstation", "and the choice is remembered")
	main.hud.pause_menu.open()
	check(main.hud.pause_menu.menu.choose_label("Controller buttons") and Game.pad_style_setting == "switch",
		"Controller buttons on the pause menu steps to the next style")
	main.hud.pause_menu.close()
	Game.set_pad_style(style_keep)
	check(InputMap.action_get_events("buy_more").any(func(ev): return ev is InputEventJoypadButton)
		and InputMap.action_get_events("cycle_seed").any(func(ev): return ev is InputEventJoypadMotion),
		"buy-more and seed / build-piece switching have controller buttons")
	var key_press := InputEventKey.new()
	key_press.physical_keycode = KEY_SHIFT
	key_press.pressed = true
	Game._input(key_press)
	check(not Game.using_pad and main.hud.hint_label.text.begins_with("Space use") and main.hud.slots[0]["key"].text == "1",
		"pressing a key switches back to keyboard hints")
	player.tool = tool_keep

	# --- Tool upgrades at Ronan's forge ------------------------------------------
	var gold_keep: int = Game.gold
	var stone_keep: int = Game.stone
	Game.gold = 100
	Game.stone = 0
	check(not Game.upgrade_tool("hoe") and Game.tool_level("hoe") == 0, "no upgrade without the gold and stone")
	Game.gold = 5000
	Game.stone = 100
	check(Game.upgrade_tool("hoe") and Game.tool_level("hoe") == 1 and Game.gold == 4700 and Game.stone == 90,
		"an iron hoe costs 300G and 10 stone")
	check(Game.tool_name("hoe") == "Iron Hoe" and Game.tool_icon("hoe").resource_path.ends_with("tool_hoe_iron.png"),
		"it's called the Iron Hoe and has its own icon")
	main.hud.weapon_menu.open()
	main.hud.weapon_menu.show_tab(2)
	main.hud.weapon_menu.selected = 0
	main.hud.weapon_menu.upgrade("hoe")
	check(Game.tool_level("hoe") == 2 and main.hud.weapon_menu.rows[0]["status"].text == "MAX",
		"the forge's Tools tab upgrades it to gold, and then it's maxed out")
	check(not Game.upgrade_tool("hoe"), "nothing past gold")
	main.hud.weapon_menu.close()
	player.facing = Vector2.DOWN
	var up_cell := Vector2i(29, 18)
	check(player.tool_cells(up_cell, 0).size() == 1 and player.tool_cells(up_cell, 1).size() == 3
		and player.tool_cells(up_cell, 2).size() == 9 and player.tool_cells(up_cell, 2)[0] == up_cell
		and Vector2i(30, 20) in player.tool_cells(up_cell, 2) and not Vector2i(29, 17) in player.tool_cells(up_cell, 2),
		"basic tools work 1 tile, iron 3 across, gold 3 by 3 ahead of you")
	var area: Array[Vector2i] = player.tool_cells(up_cell, 2)
	var tillable: Array = area.filter(func(c): return farm.till_problem(c) == "" and not (farm.tiles.has(c) and farm.tiles[c]["tilled"]))
	player.global_position = farm.cell_center(up_cell) - Vector2(0, 28)
	player.swing_time = 0.0
	player.action_cooldown = 0.0
	player.tool = player.Tool.HOE
	await get_tree().physics_frame
	var aimed: Vector2i = player.target_cell()
	player.use_tool()
	var area_now: Array[Vector2i] = player.tool_cells(aimed, 2)
	check(tillable.size() >= 5 and aimed == up_cell
		and tillable.all(func(c): return farm.tiles.has(c) and farm.tiles[c]["tilled"]),
		"one swing of the gold hoe tills the whole 3 x 3 patch (%d tiles)" % tillable.size())
	Game.upgrade_tool("can")
	player.swing_time = 0.0
	player.action_cooldown = 0.0
	player.tool = player.Tool.WATER
	player.use_tool()
	var tilled_row: Array = area_now.slice(0, 3).filter(func(c): return farm.tiles.has(c) and farm.tiles[c]["tilled"])
	check(not tilled_row.is_empty() and tilled_row.all(func(c): return farm.tiles[c]["watered"])
		and not area_now.slice(3).any(func(c): return farm.tiles.has(c) and farm.tiles[c]["watered"]),
		"the iron can waters 3 tiles across, no further")
	# Gold scythe: gathers every ripe crop in reach, but only cuts the young crop straight ahead.
	Game.upgrade_tool("scythe")
	Game.upgrade_tool("scythe")
	var planted: Array = []
	for c in tillable:
		if farm.plant(c, "turnip"):
			planted.append(c)
	for c in planted:
		farm.tiles[c]["age"] = Game.CROPS["turnip"]["days"] if c != up_cell else 0
	var turnips_before: int = Game.produce["turnip"]
	player.swing_time = 0.0
	player.action_cooldown = 0.0
	player.tool = player.Tool.SCYTHE
	player.use_tool()
	var ripe_count: int = planted.filter(func(c): return c != up_cell).size()
	check(planted.size() >= 2 and Game.produce["turnip"] == turnips_before + ripe_count
		and (not up_cell in planted or farm.has_crop(up_cell)),
		"the gold scythe gathers %d ripe turnips in one swing and spares the young one ahead" % ripe_count)
	player.use_tool()
	player.action_cooldown = 0.0
	player.swing_time = 0.0
	player.use_tool()
	check(not farm.has_crop(up_cell), "swinging again with nothing ripe cuts the young crop ahead")
	for c in area_now:
		if farm.tiles.has(c):
			farm.flatten(c)
	# Gold axe fells a tree in one blow; gold mallet breaks each rock stage in one.
	Game.gold = 5000
	Game.stone = 100
	Game.upgrade_tool("axe")
	Game.upgrade_tool("axe")
	Game.upgrade_tool("mallet")
	Game.upgrade_tool("mallet")
	var a_tree: Node = get_tree().get_nodes_in_group("trees").filter(func(t): return t.stage == "tree")[0]
	check(a_tree.chop(Game.TOOL_POWER[Game.tool_level("axe")]) == Game.TREE_WOOD and a_tree.stage == "stump",
		"the gold axe fells a tree in one blow")
	var a_boulder: Node = get_tree().get_nodes_in_group("rocks").filter(func(r): return r.stage == "big")[0]
	check(a_boulder.smash(Game.TOOL_POWER[Game.tool_level("mallet")]) > 0 and a_boulder.stage == "mid",
		"the gold mallet cracks a boulder in one blow")
	a_tree.set_stage("tree")
	a_boulder.set_stage("big")
	Game.produce["turnip"] = turnips_before
	player.swing_time = 0.0
	player.action_cooldown = 0.0
	player.tool = player.Tool.AXE
	player.use_tool()
	player.anim_clock = 0.0
	player._update_sprite(false)
	check(player.sprite.texture.resource_path.ends_with("_gold.png") and player.anim == "axe",
		"he swings the gold axe in his hands (%s)" % player.sprite.texture.resource_path.get_file())
	Game.tool_levels["axe"] = 1
	player._update_sprite(false)
	check(player.sprite.texture.resource_path.ends_with("_iron.png"), "and the iron one when it's iron")
	Game.tool_levels["axe"] = 0
	player._update_sprite(false)
	check(not player.sprite.texture.resource_path.contains("_iron") and not player.sprite.texture.resource_path.contains("_gold"),
		"the basic axe looks as before")
	Game.tool_levels["axe"] = 2
	player.tool = player.Tool.BUILD
	player.swing_time = 0.0
	player.action_cooldown = 0.0
	player._start_swing("hammer", 0.3)
	player._update_sprite(false)
	check(player.anim == "hammer" and not player.sprite.texture.resource_path.contains("_gold"),
		"the build hammer isn't changed by mallet upgrades")
	player.swing_time = 0.0
	var saved_levels: Dictionary = Game.export_state()["tool_levels"]
	check(saved_levels["axe"] == 2 and saved_levels["can"] == 1, "tool levels are saved")
	main.hud._update_hotbar()
	check(main.hud.slots[4]["icon"].texture.resource_path.ends_with("tool_axe_gold.png"), "the hotbar shows the gold axe")
	Game.tool_levels = {"hoe": 0, "can": 0, "axe": 0, "mallet": 0, "scythe": 0}
	Game.gold = gold_keep
	Game.stone = stone_keep
	player.swing_time = 0.0
	player.action_cooldown = 0.0

	# --- Fishing --------------------------------------------------------------
	player.swing_time = 0.0
	player.one_shot_time = 0.0
	player.action_cooldown = 0.0
	player.tool = player.Tool.ROD
	player.global_position = Vector2(700, 560)
	player.facing = Vector2.DOWN
	await get_tree().physics_frame
	check(not player.cast() and player.fish_state == "", "no casting onto dry land")
	check(main.water_spot(Vector2(496, 1040)) == "pond" and main.water_spot(Vector2(850, 1000)) == "",
		"the farm pond's water is fishable, the grass beside it isn't")
	# Stand east of the pond, facing it.
	player.global_position = Vector2(840, 1040)
	player.facing = Vector2.LEFT
	await get_tree().physics_frame
	check(player.cast() and player.fish_state == "wait" and player.fish_spot == "pond"
		and main.water_spot(player.bobber) == "pond", "casting into the pond floats the bobber on the water")
	await get_tree().physics_frame
	check(player.anim == "fish_wait", "he holds the rod out while waiting")
	player.use_tool()
	check(player.fish_state == "", "pressing too soon reels in an empty line")
	var basket_before: int = Game.produce_count()
	player.cast()
	player.fish_timer = 0.0
	await get_tree().physics_frame
	check(player.fish_state == "bite" and player.fish_on in Game.fish_here("pond"), "a fish bites (%s)" % player.fish_on)
	await get_tree().physics_frame
	check(player.anim == "fish_bite", "the rod bends when a fish bites")
	var caught: String = player.fish_on
	player.use_tool()
	check(player.fish_state == "reel", "Space on a bite hooks it")
	for i in int(player.REEL_TIME * 60) + 4:
		await get_tree().physics_frame
	check(player.fish_state == "" and Game.produce.get(caught, 0) >= 1 and Game.produce_count() == basket_before + 1
		and Game.fish_caught.get(caught, 0) >= 1, "the %s goes in your basket" % caught)
	player.cast()
	player.fish_timer = 0.0
	await get_tree().physics_frame
	player.fish_timer = 0.0
	await get_tree().physics_frame
	check(player.fish_state == "" and Game.produce_count() == basket_before + 1, "too slow: it gets away")
	player.cast()
	Input.action_press("move_right")
	await get_tree().physics_frame
	Input.action_release("move_right")
	check(player.fish_state == "", "walking away puts the rod down")
	# Fish depend on the spot, season and time of day.
	var minutes_was: int = Game.minutes
	Game.minutes = 20 * 60
	check("catfish" in Game.fish_here("pond") or Game.season() in ["spring", "winter"], "catfish bite in the evening")
	Game.minutes = 8 * 60
	check(not "catfish" in Game.fish_here("pond"), "catfish don't bite in the morning")
	check(Game.fish_here("sea").has("sardine") and not Game.fish_here("sea").has("bluegill"), "sea fish are different")
	Game.minutes = minutes_was
	var rng_f := RandomNumberGenerator.new()
	var koi := 0
	for i in 2000:
		if Game.pick_fish("pond", rng_f) == "golden_koi":
			koi += 1
	check(koi > 0 and koi < 200, "the golden koi is rare (%d in 2000)" % koi)
	# Town: the sea off the docks.
	var sea_spot := Vector2.ZERO
	var stand_spot := Vector2.ZERO
	var r: Rect2 = main.TownLayout.FISHING["sea"]
	for x in range(int(r.position.x), int(r.end.x), 12):
		for y in range(int(r.position.y), int(r.end.y), 6):
			var p: Vector2 = main.TOWN_ORIGIN + Vector2(x, y)
			if sea_spot == Vector2.ZERO and main.town.water_at(p) == "sea" and main.town.is_walkable(p + Vector2(0, -50)) \
					and main.town.water_at(p + Vector2(0, 6)) == "sea":
				sea_spot = p
				stand_spot = p + Vector2(0, -50)
	check(sea_spot != Vector2.ZERO, "there's sea you can reach from the docks")
	main.location = "town"
	player.area = "town"
	player.global_position = stand_spot
	player.facing = Vector2.DOWN
	await get_tree().physics_frame
	check(player.cast() and player.fish_spot == "sea", "casting into the sea from the town")
	player.stop_fishing()
	main.location = "outside"
	player.area = "farm"
	main.location = "town"
	check(main.water_spot(main.TOWN_ORIGIN + main.TownLayout.DOORS["shop"]) == "", "streets aren't water")
	main.location = "outside"
	var gold_f: int = Game.gold
	var fish_value: int = Game.sell_price(caught)
	Game.produce[caught] -= 1
	Game.produce[caught] += 1
	check(fish_value == Game.FISH[caught]["sell"] and Game.item_name(caught) == Game.FISH[caught]["name"],
		"fish have a price and a name for the shipping bin")
	Game.produce[caught] = 0
	Game.gold = gold_f
	player.tool = player.Tool.HOE
	player.global_position = Vector2(700, 560)
	await get_tree().physics_frame

	# --- Wood, chopping and fences -----------------------------------------
	var woods = main.woodland
	var fences = main.fences
	player.swing_time = 0.0
	player.tool = player.Tool.AXE
	var tree: Node = woods.trees[0]
	player.global_position = tree.global_position + Vector2(0, 20)
	player.facing = Vector2.UP
	Game.wood = 0
	for i in 4:
		player.chop()
	check(Game.wood == Game.TREE_WOOD and tree.stage == "stump", "four axe blows fell a tree for 4 wood, leaving a stump")
	player.chop()
	player.chop()
	check(Game.wood == Game.TREE_WOOD + Game.STUMP_WOOD and not woods.trees.has(0), "digging out the stump gives 1 more wood")
	var sprouted := false
	for i in 40:
		woods.new_day(func(_p): return false)
		if woods.trees.has(0):
			sprouted = true
			break
	check(sprouted and woods.trees[0].stage == "sapling", "a sapling sprouts in a cleared spot")
	woods.new_day(func(_p): return false)
	woods.new_day(func(_p): return false)
	check(woods.trees[0].stage == "tree", "the sapling grows into a tree after 2 days")

	Game.wood = 5
	var a := Vector2i(16, 20)
	var b := Vector2i(17, 20)
	player.global_position = Vector2(1300, 640)
	check(fences.place(a, "fence") == "" and Game.wood == 3, "a fence piece costs 2 wood")
	check(fences.place(b, "gate").begins_with("You need"), "can't build a gate without 4 wood")
	Game.wood = 10
	check(fences.place(b, "gate") == "" and Game.wood == 6, "a gate costs 4 wood")
	check(fences.fences[a].link_right and fences.fences[b].link_left, "neighbouring pieces join up")
	check(fences.place(a, "fence") != "", "can't build on top of another piece")
	var soil := Vector2i(19, 20)
	farm.till(soil)
	farm.plant(soil, "turnip")
	check(fences.place(soil, "fence").begins_with("Something's growing"), "can't build over a crop")
	farm.destroy_crop(soil)
	check(fences.place(soil, "fence") == "" and not farm.tiles.has(soil), "building on empty tilled soil packs it down")
	fences.dismantle(soil)
	check(not fences.has_fence(soil) and not farm.tiles.has(soil), "taking the fence down leaves grass, not tilled soil")
	player.global_position = farm.cell_center(Vector2i(20, 20))
	await get_tree().physics_frame
	check(fences.place(Vector2i(20, 20), "fence") == "Something's in the way.", "can't build on top of the farmer")
	player.global_position = farm.cell_center(a) + Vector2(0, -26)
	player.facing = Vector2.DOWN
	player.tool = player.Tool.HOE
	player.action_cooldown = 0.0
	if player.target_cell() == a:
		player.use_tool()
		check(not farm.tiles.has(a) or not farm.tiles[a]["tilled"], "the hoe doesn't till under a fence")
		player.chop()
		check(not fences.has_fence(a) and Game.wood == 8, "the axe takes a fence down for a full refund")
	else:
		check(false, "farmer can aim at the fence tile (aimed at %s)" % player.target_cell())
	player.tool = player.Tool.BUILD
	Game.build_item = "fence"
	player.action_cooldown = 0.0
	player.use_tool()
	check(fences.has_fence(a) and Game.wood == 6, "the build tool places the selected piece where you face")

	# A wall with a gate: the farmer walks through it, a thief has to smash it.
	farm.tiles.clear()
	farm.queue_redraw()
	Game.wood = 50
	for x in range(21, 26):
		fences.place(Vector2i(x, 22), "gate" if x == 23 else "fence")
	var gate: Node = fences.fences[Vector2i(23, 22)]
	player.global_position = farm.cell_center(Vector2i(23, 21))
	await get_tree().physics_frame
	check(not player.test_move(player.global_transform, Vector2(0, 50)), "the farmer can walk through a gate")
	check(player.test_move(player.global_transform.translated(Vector2(32, 0)), Vector2(0, 50)), "a fence blocks the farmer")
	player.global_position = farm.cell_center(Vector2i(23, 23)) + Vector2(0, 4)
	player.invulnerable = 999.0
	var thief := _spawn_thief(main, farm.cell_center(Vector2i(23, 20)), 3)
	thief.speed = 70.0
	for i in 60:
		await get_tree().physics_frame
	check(thief.global_position.y < gate.global_position.y - 8 and is_instance_valid(gate), "a closed gate stops a thief")
	var start_hp: int = gate.hp
	for i in 120:
		await get_tree().physics_frame
	check(is_instance_valid(gate) and gate.hp < start_hp, "the thief hacks at the gate")
	for i in 400:
		await get_tree().physics_frame
		if not fences.has_fence(Vector2i(23, 22)):
			break
	check(not fences.has_fence(Vector2i(23, 22)), "the thief smashes through the gate eventually")
	thief.queue_free()

	# --- Buildings: barn site, hammering, ruin and rebuild, house expansions ---
	var con = main.construction
	player.tool = player.Tool.BUILD
	check(not main.doors.has("barn"), "the farm starts without a barn")
	var fp: Rect2i = con.footprint("barn", Vector2i(18, 15), Vector2.UP)
	check(fp.size == Vector2i(4, 5) and fp.has_point(Vector2i(18, 15)) and fp.end.y - 1 == 15,
		"a building is laid out in front of the farmer")
	var lot := Rect2i(41, 18, 4, 5)
	Game.wood = 10
	check(con.place("barn", lot).begins_with("A barn needs"), "a barn needs 40 wood")
	Game.wood = 100
	farm.till(Vector2i(17, 16))
	farm.plant(Vector2i(17, 16), "turnip")
	check(con.place("barn", Rect2i(16, 15, 4, 5)).begins_with("Crops are growing"), "can't build a barn over crops")
	check(con.place("barn", Rect2i(29, 16, 4, 5)) == "Keep the paths clear.", "or across the road")
	farm.till(Vector2i(42, 20))
	check(con.place("barn", Rect2i(20, 18, 4, 5)).begins_with("Take down the fences"), "can't build a barn over fences")
	check(con.place("barn", lot) == "" and Game.wood == 60, "placing a barn site costs 40 wood")
	check(not farm.tiles.has(Vector2i(42, 20)), "the barn site packs down tilled soil under it")
	var barn: Node = con.buildings["barn"]
	check(barn.state == "site" and not main.doors.has("barn"), "the barn starts as a construction site")
	check(con.place("barn", Rect2i(2, 13, 4, 5)).begins_with("You already"), "only one barn for now")
	player.global_position = barn.base + Vector2(0, 4)
	player.facing = Vector2.UP
	await get_tree().physics_frame
	check(player._work_target() == barn, "facing the site aims the hammer at it")
	for i in Game.STRUCTURES["barn"]["work"] - 1:
		player.build()
	check(barn.state == "site" and barn.work == Game.STRUCTURES["barn"]["work"] - 1, "each hammer blow adds work")
	player.build()
	check(barn.state == "built" and main.doors.has("barn")
		and main.doors["barn"].distance_to(barn.base + Vector2(0, -14)) < 1.0, "the last blow finishes the barn and opens its door")
	main._enter("barn")
	main._exit_building()
	check(player.global_position.distance_to(main.doors["barn"] + Vector2(0, 22)) < 1.0, "you leave the barn by its door")
	check(main._tree_spot_blocked(barn.base + Vector2(0, -40)), "trees don't sprout inside buildings")

	barn.damage(999)
	check(barn.state == "ruined" and not main.doors.has("barn"), "raiders can wreck the barn (no way in)")
	player.global_position = barn.base + Vector2(0, 4)
	player.facing = Vector2.UP
	Game.wood = 5
	player.build()
	check(barn.state == "ruined" and Game.wood == 5, "rebuilding needs wood")
	Game.wood = 50
	player.build()
	check(barn.state == "site" and Game.wood == 30, "rebuilding costs half the wood")
	for i in barn.work_needed:
		player.build()
	check(barn.state == "built" and main.doors.has("barn"), "hammering rebuilds the barn")

	Game.wood = 100
	player.global_position = main.HOUSE_BASE + Vector2(46, -26)
	player.facing = Vector2.UP
	Game.build_item = "house"
	await get_tree().physics_frame
	check(Game.house_level == 0 and con.structure_at(player.global_position + Vector2(0, 4) + player.facing * 22) == con.house,
		"the farmer can face the house")
	player.build()
	check(con.house.upgrading and Game.wood == 70, "expanding to a Farmhouse costs 30 wood")
	for i in Game.HOUSE_LEVELS[1]["work"]:
		player.build()
	check(Game.house_level == 1 and Game.max_health == 12 and con.house.wing.visible and not con.house.upgrading,
		"hammering finishes the Farmhouse (+2 max health, new wing)")
	Game.wood = 60
	player.build()
	for i in Game.HOUSE_LEVELS[2]["work"]:
		player.build()
	check(Game.house_level == 2 and Game.max_health == 14, "the house expands again to a Manor")
	Game.wood = 100
	player.build()
	check(Game.wood == 100 and not con.house.upgrading, "a fully expanded house can't grow further")

	# --- Livestock ------------------------------------------------------------
	var shop = main.hud.livestock_menu
	shop.homes = {"barn": main.doors.has("barn"), "stable": main.doors.has("stable")}
	Game.gold = 3000
	check(shop.buy_animal("horse").begins_with("You need a stable"), "a horse needs a stable")
	check(Game.animals.is_empty(), "no animals until you buy them")
	shop.buy_animal("chicken")
	var hen: Dictionary = Game.animals[0]
	check(Game.animals.size() == 1 and Game.gold == 2850 and hen["kind"] == "chicken", "buying a chicken costs 150G")
	var barn_room = main.interiors["barn"]
	var animal_nodes: Array = barn_room.get_children().filter(func(c): return c.is_in_group("animals"))
	check(animal_nodes.size() == 1 and barn_room.pen_px.grow(1).has_point(animal_nodes[0].position),
		"the chicken wanders in the barn")
	main.feed_animals("barn")
	check(not hen["fed"], "can't feed without fodder")
	shop.buy_fodder(10)
	check(Game.fodder == 10 and Game.gold == 2750, "fodder costs 10G a bale")
	main.feed_animals("barn")
	check(hen["fed"] and Game.fodder == 9, "the trough feeds each hungry animal one fodder")
	main._end_day("test")
	check(hen["ready"] == "egg" and not hen["fed"], "a fed chicken lays an egg overnight")
	main._end_day("test")
	check(hen["ready"] == "egg", "an uncollected egg waits (no second egg)")
	Game.produce["egg"] = 0
	main.tend_animal(hen)
	check(Game.produce["egg"] == 1 and hen["ready"] == "" and hen["petted"], "E by the chicken collects the egg and pets it")
	main.tend_animal(hen)
	check(Game.produce["egg"] == 1, "nothing more to collect")

	# Moods: hungry days hurt, fed and petted days help; the best mood gives better goods.
	hen["mood"] = 50
	hen["petted"] = false
	main._end_day("test")
	check(hen["mood"] == 50 + Game.MOOD_HUNGRY + Game.MOOD_IGNORED, "a hungry, ignored day lowers the mood")
	hen["ready"] = ""
	hen["mood"] = Game.MOOD_SULK - 5
	main.feed_animals("barn")
	main._end_day("test")
	check(hen["ready"] == "" and hen["mood"] < Game.MOOD_SULK, "a miserable chicken lays nothing, even when fed")
	hen["mood"] = 75
	main.feed_animals("barn")
	main.tend_animal(hen)
	main._end_day("test")
	check(hen["mood"] == 75 + Game.MOOD_FED + Game.MOOD_PETTED and hen["ready"] == "egg_large",
		"a fed, petted, overjoyed chicken lays a large egg")
	main.tend_animal(hen)
	check(Game.produce["egg_large"] == 1 and Game.sell_price("egg_large") > Game.sell_price("egg"), "large eggs sell for more")
	main.raid_started = true
	var mood_before: int = hen["mood"]
	main._end_day("test")
	check(hen["mood"] == mood_before + Game.MOOD_HUNGRY + Game.MOOD_PETTED + Game.MOOD_RAID or
		hen["mood"] == mood_before + Game.MOOD_HUNGRY + Game.MOOD_IGNORED + Game.MOOD_RAID, "a raid frightens the animals")
	hen["mood"] = 60

	Game.produce["egg_large"] = 0
	main.incubate_egg()
	check(Game.produce["egg"] == 0 and Game.incubating == [Game.EGG_HATCH_DAYS], "an egg goes into the nest box")
	for d in Game.EGG_HATCH_DAYS:
		main._end_day("test")
	check(Game.animals.size() == 2 and not Game.animals[1]["adult"] and Game.incubating.is_empty(),
		"the egg hatches into a chick after 3 nights")
	var chick: Dictionary = Game.animals[1]
	main._end_day("test")
	check(chick["days"] == 0, "an unfed chick doesn't grow")
	Game.fodder = 20
	for d in Game.CHICK_GROW_DAYS:
		main.feed_animals("barn")
		main._end_day("test")
	check(chick["adult"], "a chick fed for 4 days grows into a chicken")
	var chick_node: Node = barn_room.get_children().filter(func(c): return c.is_in_group("animals") and c.data == chick)[0]
	check(chick_node.sprite.texture != chick_node.SPRITES["chick"][0], "the grown chicken uses the adult sprite")

	var gold_pre_sale := Game.gold
	shop.sell_chicken()
	check(Game.animals.size() == 1 and Game.gold == gold_pre_sale + 90, "a grown chicken sells whole for 90G")

	Game.gold = 1000
	shop.buy_animal("cow")
	var cow: Dictionary = Game.animals[-1]
	check(cow["kind"] == "cow" and Game.gold == 400 and Game.animals_in("barn").size() == 2, "cows (600G) live in the barn")
	Game.fodder = 5
	main.feed_animals("barn")
	main._end_day("test")
	Game.produce["milk"] = 0
	main.tend_animal(cow)
	check(Game.produce["milk"] == 1, "a fed cow gives milk")

	while Game.has_room("barn"):
		Game.add_animal("chicken")
	check(shop.buy_animal("cow").begins_with("Your barn is full"), "the barn holds 8 animals")

	Game.wood = 100
	check(con.place("stable", Rect2i(46, 18, 4, 5)) == "", "lay out a stable")
	for i in Game.STRUCTURES["stable"]["work"]:
		con.buildings["stable"].hammer()
	shop.homes = {"barn": true, "stable": main.doors.has("stable")}
	Game.gold = 1500
	shop.buy_animal("horse")
	var horse: Dictionary = Game.animals_in("stable")[0] if not Game.animals_in("stable").is_empty() else {}
	check(not horse.is_empty() and Game.gold == 300, "buying a horse costs 1200G (once the stable is built)")
	Game.fodder = 1
	main.feed_animals("stable")
	main._end_day("test")
	check(horse["ready"] == "", "horses don't give milk (they're for riding)")
	Game.produce["egg"] = 2
	Game.shipped_value = 0
	main._ship_produce()
	check(Game.shipped_value == 2 * 30 + 110 and Game.produce_count() == 0, "eggs and milk ship from the bin")

	main._enter("stable")
	player.global_position = main.interiors["stable"].spot("board") + Vector2(0, 14)
	main._interact_livestock("stable", player.global_position)
	check(shop.visible, "the catalog board opens the livestock catalog")
	shop.close()

	# --- Stone: rocks, the mallet and stone walls ------------------------------
	main._exit_building()
	var quarry = main.quarry
	var rock: Node = quarry.rocks[0]
	player.tool = player.Tool.MALLET
	player.global_position = rock.global_position + Vector2(0, 20)
	player.facing = Vector2.UP
	Game.stone = 0
	for i in 2:
		await _mallet_blow(player)
	check(Game.stone == 0 and rock.stage == "big", "a big rock takes 3 blows")
	await _mallet_blow(player)
	check(Game.stone == 2 and rock.stage == "mid", "breaking the big rock gives 2 stone and leaves a medium one")
	for i in 3:
		await _mallet_blow(player)
	check(Game.stone == 5 and not quarry.rocks.has(0) and quarry.rubble.has(0), "medium and small stages give 3 more stone, then only rubble is left")
	quarry.new_day(func(_p): return false)
	check(not quarry.rubble.has(0), "the rubble is cleared away overnight")
	var surfaced: bool = quarry.rocks.has(0)
	for i in 60:
		if surfaced:
			break
		quarry.new_day(func(_p): return false)
		surfaced = quarry.rocks.has(0)
	check(surfaced and quarry.rocks[0].stage == "big" and quarry.rocks[0].variant == quarry.variant_at(0),
		"a new rock (the same one) surfaces in a cleared spot")
	await _farm_rock_checks(main)

	var wcell := Vector2i(36, 16)
	Game.stone = 2
	check(fences.place(wcell, "wall").begins_with("You need 3 stone"), "a stone wall needs 3 stone")
	Game.stone = 6
	Game.wood = 0
	check(fences.place(wcell, "wall") == "" and Game.stone == 3, "a stone wall costs 3 stone (no wood)")
	fences.place(wcell + Vector2i.RIGHT, "wall")
	var wall: Node = fences.fences[wcell]
	check(wall.max_hp == 3 * Game.BUILDABLES["fence"]["hp"] and wall.sprite.texture == Game.season_texture("wall_rail"),
		"walls are three times as tough as fences and join up")
	player.global_position = farm.cell_center(wcell) + Vector2(0, -26)
	player.facing = Vector2.DOWN
	await get_tree().physics_frame
	player.chop()
	check(fences.has_fence(wcell), "the axe can't take down a stone wall")
	player.smash()
	check(not fences.has_fence(wcell) and Game.stone == 3, "the mallet takes a wall down for its stone back")
	wall = fences.fences[wcell + Vector2i.RIGHT]
	for i in wall.max_hp - 1:
		wall.damage(1)
	check(fences.has_fence(wcell + Vector2i.RIGHT), "a wall survives 11 thief blows")
	wall.damage(1)
	check(not fences.has_fence(wcell + Vector2i.RIGHT), "and breaks on the 12th")

	# --- Riding the horse -----------------------------------------------------
	var steed: Dictionary = Game.animals_in("stable")[0]
	steed["mood"] = 60
	steed["petted"] = false
	main._enter("stable")
	var stable_room = main.interiors["stable"]
	var steed_node: Node = stable_room.get_children().filter(func(c): return c.is_in_group("animals") and c.data == steed)[0]
	player.global_position = steed_node.global_position + Vector2(10, 0)
	main.toggle_ride()
	check(player.riding() and player.mount == steed and steed["petted"], "F next to a horse gets you on (and counts as brushing it)")
	check(stable_room.get_children().filter(func(c): return c.is_in_group("animals") and c.data == steed).is_empty(),
		"the horse you ride isn't also standing in its stall")
	main._exit_building()
	await get_tree().physics_frame
	check(player.riding() and main.location == "outside" and player.anim.begins_with("ride"), "you ride out of the stable")
	player.global_position = Vector2(700, 416)
	await get_tree().physics_frame
	Input.action_press("move_right")
	var rx0: float = player.global_position.x
	for i in 10:
		await get_tree().physics_frame
	var ride_dist: float = player.global_position.x - rx0
	Input.action_release("move_right")
	await get_tree().physics_frame
	main.toggle_ride()
	check(not player.riding() and steed.has("outside")
		and not main.world.get_children().filter(func(c): return c.is_in_group("animals") and c.data == steed).is_empty(),
		"getting off outside leaves the horse grazing there")
	Input.action_press("move_right")
	rx0 = player.global_position.x
	for i in 10:
		await get_tree().physics_frame
	var walk_dist: float = player.global_position.x - rx0
	Input.action_release("move_right")
	check(ride_dist > walk_dist * 1.8, "riding is twice as fast as walking (%.0f vs %.0f px)" % [ride_dist, walk_dist])
	await get_tree().physics_frame
	player.global_position = steed["outside"] + Vector2(-20, 0)
	main.toggle_ride()
	check(player.riding() and not steed.has("outside"), "F next to the grazing horse gets you back on")
	player.tool = player.Tool.HOE
	player.action_cooldown = 0.0
	Input.action_press("use")
	await get_tree().physics_frame
	Input.action_release("use")
	check(player.action_cooldown == 0.0, "no tools on horseback")
	main._enter("house")
	check(not player.riding() and steed.has("outside") and steed["outside"].distance_to(main.DOOR) < 60.0,
		"going indoors leaves the horse tied up by the door")
	main._exit_building()
	steed["mood"] = 5
	player.global_position = steed["outside"] + Vector2(-20, 0)
	main.toggle_ride()
	check(not player.riding(), "a miserable horse won't be ridden")
	steed["mood"] = 60
	main.toggle_ride()
	main._end_day("test")
	check(not player.riding() and not steed.has("outside")
		and not stable_room.get_children().filter(func(c): return c.is_in_group("animals") and c.data == steed).is_empty(),
		"overnight the horse goes back to its stall")

	# --- The bigger farm -------------------------------------------------------
	main._exit_building()
	check(Game.MAP_SIZE == Vector2i(60, 40), "the farm is 60 x 40 tiles")
	player.global_position = Vector2(1800, 1200)
	main._follow_player(true)
	check(main.camera.position == Vector2(960, 1280 - 640 + main.HUD_BOTTOM), "the camera follows to the far corner and stops at the edge")
	player.global_position = Vector2(100, 100)
	main._follow_player(true)
	check(main.camera.position == Vector2(0, -main.HUD_TOP), "and back at the homestead")
	player.global_position = Vector2(1300, 600)
	for i in 60:
		await get_tree().physics_frame
	check(main.camera.position.distance_to(player.global_position - main.VIEW / 2.0) < 30.0, "the camera glides after the farmer")
	check(woods.spots.size() > 50 and quarry.spots.size() > 18, "the farm has plenty of trees to chop and rocks to break (%d tree spots, %d rock spots)"
		% [woods.spots.size(), quarry.spots.size()])
	var far_trees: Array = woods.trees.values().filter(func(t): return t.position.x > 1080 and t.position.y > 880)
	check(far_trees.size() >= 25, "the overgrown south-east is thick with young woods")
	Game.wood = 10
	check(fences.place(Vector2i(45, 22), "fence") == "", "you can build out in the new land")
	check(fences.place(Vector2i(59, 22), "fence") != "", "but not in the tree line at the edge")

	# --- The redesigned farm: terrain, cliffs, water, stairs, bridges ---------
	var lay = main.FarmLayout
	var ter = main.terrain
	check(lay.MAP.size() == lay.SIZE.y and lay.MAP.all(func(r): return r.length() == lay.SIZE.x),
		"the layout is 60 x 40 tiles")
	ter.set_obstacles([])  # just the land itself (the raid earlier marked trees)
	var open_cells := 0
	var reached := 0
	var home_cell := Vector2i(19, 12)
	for y in lay.SIZE.y:
		for x in lay.SIZE.x:
			if not lay.blocked(Vector2i(x, y)):
				open_cells += 1
				if not ter.astar.get_id_path(home_cell, Vector2i(x, y)).is_empty():
					reached += 1
	check(open_cells > 1200 and reached == open_cells, "every open tile can be walked to from the house (%d)" % open_cells)
	check(ter.layers["cliff"].get_cell_source_id(Vector2i(20, 26)) != -1
		and ter.layers["water"].get_cell_source_id(Vector2i(15, 33)) != -1
		and ter.layers["cobble"].get_cell_source_id(Vector2i(32, 19)) != -1, "the terrain is laid on tile map layers")
	check(ter.falls.size() == 2, "two waterfalls on the stream")
	# Cliffs and water stop you; stairs and bridges don't.
	player.global_position = Vector2(20 * 32 + 16, 25 * 32 + 6)
	Input.action_press("move_down")
	for i in 40:
		await get_tree().physics_frame
	Input.action_release("move_down")
	check(player.global_position.y < 26 * 32, "you can't walk off the cliff")
	player.global_position = Vector2(31 * 32 + 16, 25 * 32 + 6)
	Input.action_press("move_down")
	for i in 60:
		await get_tree().physics_frame
	Input.action_release("move_down")
	check(player.global_position.y > 28 * 32, "but you can walk down the stairs")
	player.global_position = Vector2(9 * 32, 12 * 32 + 16)
	Input.action_press("move_left")
	for i in 60:
		await get_tree().physics_frame
	Input.action_release("move_left")
	check(player.global_position.x < 5 * 32, "the footbridge crosses the stream")
	player.global_position = Vector2(9 * 32, 16 * 32 + 16)
	Input.action_press("move_left")
	for i in 60:
		await get_tree().physics_frame
	Input.action_release("move_left")
	check(player.global_position.x > 7 * 32 - 4, "but you can't wade across it")
	check(main.water_spot(Vector2(5 * 32 + 16, 18 * 32)) == "river" and main.water_spot(Vector2(15 * 32, 33 * 32)) == "pond",
		"the stream has river fish, the pond has pond fish")
	# Raiders find a way down from the town road to the fields.
	main._update_raid_paths()
	var raid_route: PackedVector2Array = ter.route(lay.RAID_ENTRIES[0], farm.cell_center(Vector2i(20, 18)))
	check(raid_route.size() > 10 and raid_route.size() < 60, "a raider from the town road has a way to the fields (%d steps)" % raid_route.size())
	var lay_tree: Vector2 = main.woodland.trees.values()[0].global_position
	check(ter.astar.is_point_solid(farm.world_to_cell(lay_tree - Vector2(0, 4))), "raiders walk around trees")
	var hb: Vector2 = main.HOUSE_BASE + Vector2(0, -60)
	check(ter.astar.is_point_solid(farm.world_to_cell(hb)), "and around the house")

	# Scythe: cut down unwanted young crops, harvest ripe ones
	var reap_cell := Vector2i(20, 19)
	farm.tiles.erase(reap_cell)
	check(farm.till(reap_cell) and farm.plant(reap_cell, "carrot"), "plant a carrot to scythe")
	player.global_position = farm.cell_center(reap_cell) - Vector2(0, 26)
	player.facing = Vector2.DOWN
	check(player.target_cell() == reap_cell, "facing the young carrot")
	var carrots_held: int = Game.produce["carrot"]
	player.tool = player.Tool.SCYTHE
	player.action_cooldown = 0.0
	player.use_tool()
	check(not farm.has_crop(reap_cell) and farm.tiles.has(reap_cell), "the scythe cuts down the young crop and leaves the soil tilled")
	check(Game.produce["carrot"] == carrots_held, "a young crop gives nothing")
	farm.plant(reap_cell, "carrot")
	farm.tiles[reap_cell]["age"] = Game.CROPS["carrot"]["days"]
	player.action_cooldown = 0.0
	player.use_tool()
	check(not farm.has_crop(reap_cell) and Game.produce["carrot"] == carrots_held + 1, "the scythe harvests a ripe crop into the basket")
	player.action_cooldown = 0.0
	player.use_tool()
	check(farm.tiles.has(reap_cell), "swinging at bare soil does nothing")

	# Placing a piece swings the hammer; a refused placement doesn't
	Game.wood = 10
	var hammer_cell := Vector2i(42, 25)
	farm.tiles.erase(hammer_cell)
	player.global_position = farm.cell_center(hammer_cell) - Vector2(0, 26)
	player.facing = Vector2.DOWN
	player.tool = player.Tool.BUILD
	Game.build_item = "fence"
	player.swing_time = 0.0
	player.action_cooldown = 0.0
	player.use_tool()
	check(fences.has_fence(hammer_cell) and player.swing_time > 0.0 and player.swing_anim == "hammer",
		"placing a fence swings the hammer")
	player.swing_time = 0.0
	player.action_cooldown = 0.0
	player.use_tool()
	check(player.swing_time == 0.0, "no swing when the spot is already taken")
	fences.dismantle(hammer_cell)

	# Town: walk east off the farm road, look around, and back.
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	if player.riding():
		player.get_off()
	player.invulnerable = 999.0
	main.go_to_farm()
	player.global_position = Vector2(1024, 22)
	Input.action_press("move_up")
	for i in 20:
		await get_tree().physics_frame
	Input.action_release("move_up")
	check(main.location == "town" and player.area == "town" and player.global_position.y > main.TOWN_ORIGIN.y,
		"walking east off the farm road leads to town")
	check(main.camera.position.y >= main.TOWN_ORIGIN.y - main.HUD_TOP - 1, "the camera moves to the town")
	for kind in main.TownLayout.BUILDINGS:
		check(con.buildings.has(kind) and con.buildings[kind].state == "built" and main.doors.has(kind),
			"the town has a standing %s" % kind)
	check(main.doors["shop"].y > main.TOWN_ORIGIN.y and main.doors["smithy"].y > main.TOWN_ORIGIN.y, "the seed shop and forge are in town")
	var t_town := Game.minutes
	main._advance_clock(10)
	check(Game.minutes == t_town + 10, "the clock runs in town")

	# The painted town: walls from its walk map, paths between all its parts.
	var tw = main.town
	var tl = main.TownLayout
	var town_o: Vector2 = main.TOWN_ORIGIN
	check(tw.is_walkable(town_o + tl.ENTRY), "the town's west road is walkable")
	check(not tw.is_walkable(town_o + Vector2(1240, 450)), "the chapel is solid")
	check(not tw.is_walkable(town_o + Vector2(1240, 1200)), "the river is solid")
	var reach_ok := true
	var spots := {"shrine": tl.SHRINE, "docks": Vector2(1522, 1140), "park": Vector2(300, 1225),
		"castle": tl.DOORS["castle"], "hill farm": tl.BUILDINGS["farmhouse_hill"]["door"],
		"east farm": tl.BUILDINGS["farmhouse_east"]["door"], "windmill": tl.BUILDINGS["windmill"]["door"],
		"bridge nook": tl.CHESTS["bridge"], "oak path": tl.CHESTS["oak"], "pine path": tl.CHESTS["pine"]}
	for key in spots:
		var way: Array = tw.path(town_o + tl.ENTRY, town_o + spots[key])
		if way.is_empty():
			reach_ok = false
			print("  no way to ", key)
	check(reach_ok, "the shrine, docks, park, castle, farms, windmill and hidden paths all join the town's roads")
	var stairs_way: Array = tw.path(town_o + Vector2(900, 700), town_o + Vector2(1522, 1140))
	check(stairs_way.size() > 2, "going from the square to the docks takes the steps, not a straight line")
	check(main.doors.has("castle") and main.doors.has("farmhouse_east") and main.doors.has("farmhouse_hill"),
		"the castle tower and both farmhouses have doors")
	player.global_position = main.doors["castle"]
	main._on_interact(Vector2i.ZERO)
	check(main.location == "castle", "walk into the castle tower")
	main._exit_building()
	player.global_position = main.doors["farmhouse_hill"]
	main._on_interact(Vector2i.ZERO)
	check(main.location == "farmhouse_hill", "walk into the hilltop farmhouse")
	main._exit_building()
	check(main.location == "town", "and back out into town")

	# Market stalls open on their days; hidden chests pay out once.
	var day_was := Game.day
	var mins_was := Game.minutes
	Game.day = 2  # a Tuesday: the builder's stall
	Game.minutes = 10 * 60
	tw.refresh()
	check(tw.stall_open("builder") and not tw.stall_open("market") and tw.sellers["builder"].visible,
		"Tuesday: the builder's stall is open, the market stall isn't")
	player.global_position = town_o + tl.STALLS["builder"]["center"] + Vector2(0, -50)
	Game.gold = 500
	var wood_was := Game.wood
	main._on_interact(Vector2i.ZERO)
	_pick_option(main, "10 wood - 60G")
	check(Game.wood == wood_was + 10 and Game.gold == 440, "buy 10 wood at the builder's stall")
	main.hud.dialogue.close()
	player.global_position = town_o + tl.STALLS["market"]["center"] + Vector2(0, -50)
	var heard: Array[String] = []
	var hear := func(t: String): heard.append(t)
	Game.message.connect(hear)
	main._on_interact(Vector2i.ZERO)
	Game.message.disconnect(hear)
	check(not main.hud.dialogue.visible and heard.size() == 1 and heard[0].contains("Wednesdays"),
		"a shut stall says when it opens")
	Game.minutes = 17 * 60
	tw.refresh()
	check(not tw.stall_open("builder") and not tw.sellers["builder"].visible, "the stalls pack up at 16:00")
	Game.day = day_was
	Game.minutes = mins_was
	var stone_was := Game.stone
	player.global_position = town_o + tl.CHESTS["bridge"] + Vector2(0, 20)
	main._on_interact(Vector2i.ZERO)
	check(Game.stone == stone_was + 15 and "chest_bridge" in Game.flags and not tw.chests.has("bridge"),
		"the chest in the nook past the wooden bridge holds wood and stone")
	main._on_interact(Vector2i.ZERO)
	check(Game.stone == stone_was + 15, "a chest only pays out once")

	# Bandits find their way along the paths to a building's door.
	var mill = con.buildings["windmill"]
	var climber = _spawn_thief(main, town_o + tl.ENTRY, 99)
	climber.mode = "town"
	climber.town = tw
	climber.targets = ["windmill"]
	climber.speed = 400.0
	player.global_position = town_o + Vector2(1500, 1140)
	for i in 900:
		await get_tree().physics_frame
		if mill.hp < mill.max_hp:
			break
	if mill.hp == mill.max_hp:
		print("  climber stuck at ", climber.global_position - town_o, " door ", mill.door_spot() - town_o)
		print("  target ", climber.target_building.kind if climber.target_building else "none", " wps ", climber.waypoints.slice(0, 4).map(func(w): return w - town_o), " vel ", climber.velocity)
	check(mill.hp < mill.max_hp, "a bandit climbs from the west road up to the windmill and hacks at it")
	climber.remove_from_group("enemies")
	climber.queue_free()
	mill.hp = mill.max_hp
	mill.refresh()

	# The inn: rest for gold.
	player.global_position = main.doors["inn"]
	main._on_interact(Vector2i.ZERO)
	check(main.location == "inn", "enter the inn at its door")
	player.global_position = main.interiors["inn"].spot("bed")
	Game.health = 3
	Game.gold = 100
	main._on_interact(Vector2i.ZERO)
	check(Game.health == Game.max_health and Game.gold == 100 - main.INN_PRICE, "resting at the inn restores health for gold")
	main._exit_building()
	check(main.location == "town" and player.global_position.distance_to(main.doors["inn"] + Vector2(0, 22)) < 1.0,
		"leaving the inn puts you back in town by its door")

	# Bandits hack at town buildings until they're wrecked.
	var cottage = con.buildings["cottage_west"]
	var bandit = _spawn_thief(main, cottage.door_spot() + Vector2(0, 14), 3)
	bandit.mode = "town"
	bandit.speed = 60.0
	player.global_position = main.TOWN_ORIGIN + Vector2(1500, 1140)
	for i in 90:
		await get_tree().physics_frame
	check(cottage.hp < cottage.max_hp, "a bandit hacks at the nearest town building")
	bandit.remove_from_group("enemies")
	bandit.queue_free()
	cottage.damage(cottage.hp)
	check(cottage.state == "ruined" and not main.doors.has("cottage_west"), "a wrecked cottage can't be entered")

	# Rebuild it with the hammer: pay half its wood, hammer it up, get a reward.
	Game.wood = 100
	Game.gold = 0
	cottage.hammer()
	check(cottage.state == "site" and Game.wood == 100 - cottage.rebuild_cost(), "the first blow pays the rebuild wood")
	for i in cottage.work_needed:
		cottage.hammer()
	check(cottage.state == "built" and main.doors.has("cottage_west"), "hammering rebuilds the cottage and reopens its door")
	check(Game.gold == Game.STRUCTURES["cottage_west"]["reward"], "the town pays you for rebuilding")

	# A town raid sends bandits into town; any left at night's end wreck a building.
	Game.minutes = main.RAID_START - 10
	main.town_raid = {}
	main.town_raid_started = false
	check(main.trigger_town_raid(Game.TOWN_RAIDS[0]) and main.town_raid_warned, "story code can set off a town raid event")
	main._advance_clock(10)
	var bandits: Array = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.mode == "town")
	check(main.town_raid_started and bandits.size() >= 2, "a town raid sends bandits into town")
	check(bandits.all(func(e): return e.global_position.y > main.TOWN_ORIGIN.y), "the bandits arrive in town")
	var standing: int = con.buildings.values().filter(func(b): return b.is_town() and b.state == "built").size()
	main._end_day("test")
	var still: int = con.buildings.values().filter(func(b): return b.is_town() and b.state == "built").size()
	check(still < standing, "bandits left in town overnight wreck buildings (%d -> %d)" % [standing, still])
	check(main.location == "house", "you still wake up at home")
	check(Game.TOWN_RAIDS[0]["id"] in Game.events_done and not main.trigger_town_raid(Game.TOWN_RAIDS[0]),
		"each town raid event only happens once")

	# Town raids only come from the story (events with day 0) or their event day.
	Game.events_done.clear()
	var event_days := Game.TOWN_RAIDS.map(func(e): return e["day"])
	var surprise := false
	var on_cue := 0
	Game.day = 1
	for i in 15:
		main._end_day("test")
		if not main.town_raid.is_empty():
			if Game.day in event_days:
				on_cue += 1
			else:
				surprise = true
			Game.events_done.append(main.town_raid["id"])
		main.raid_tonight = false
	var dated: int = event_days.filter(func(d): return d > 0 and d <= 16).size()
	check(not surprise and on_cue == dated, "town raids never come on their own, only on cue (%d of %d)" % [on_cue, dated])

	# A raid with targets goes for those buildings first.
	var gang: Dictionary = Game.TOWN_RAIDS[1]
	var picky = _spawn_thief(main, con.buildings["cottage_west"].base + Vector2(0, 10), 3)
	picky.mode = "town"
	picky.targets = gang["targets"]
	check(picky.nearest_building(picky.global_position).kind in gang["targets"], "targeted bandits go for their target, not the nearest house")
	picky.remove_from_group("enemies")
	picky.queue_free()

	# Seasons: 28 days each; crops only grow in their seasons.
	Game.day = 1
	check(Game.season() == "spring" and Game.day_of_season() == 1 and Game.date_text() == "Spring 1, Year 1", "the year starts on Spring 1")
	Game.day = 29
	check(Game.season() == "summer" and Game.day_of_season() == 1, "day 29 is Summer 1")
	Game.day = 85
	check(Game.season() == "winter", "day 85 is in winter")
	Game.day = 113
	check(Game.season() == "spring" and Game.year() == 2, "day 113 starts Year 2")
	Game.day = 30
	main.go_to_farm()
	var sc := Vector2i(16, 17)
	farm.tiles.erase(sc)
	farm.till(sc)
	player.global_position = farm.cell_center(sc) - Vector2(0, 26)
	player.facing = Vector2.DOWN
	player.tool = player.Tool.SEEDS
	Game.seeds["potato"] = 3
	Game.selected_crop = "potato"
	player.action_cooldown = 0.0
	player.use_tool()
	check(not farm.has_crop(sc) and Game.seeds["potato"] == 3, "potatoes can't be planted in summer")
	Game.seeds["tomato"] = 3
	Game.selected_crop = "tomato"
	player.action_cooldown = 0.0
	player.use_tool()
	check(farm.has_crop(sc) and Game.seeds["tomato"] == 2, "tomatoes can be planted in summer")
	var sc2 := Vector2i(17, 17)
	farm.tiles.erase(sc2)
	farm.till(sc2)
	farm.plant(sc2, "corn")
	Game.gold = 1000
	check(main.hud.seed_menu.buy("potato", 1) == 0 and Game.gold == 1000, "the shop won't sell out-of-season seeds")
	check(main.hud.seed_menu.buy("tomato", 1) == 1, "but sells in-season ones")
	main.hud.seed_menu.close()
	Game.day = 56  # last day of summer
	main._end_day("test")
	check(Game.season() == "fall" and Game.day_of_season() == 1, "sleeping on Summer 28 wakes you on Fall 1")
	check(not farm.has_crop(sc) and farm.tiles.has(sc), "summer-only tomatoes wither when fall comes (soil stays tilled)")
	check(farm.has_crop(sc2), "corn (summer and fall) keeps growing")
	var any_tree = get_tree().get_nodes_in_group("trees").filter(func(t): return t.stage == "tree")[0]
	var fall_tree: String = any_tree.tree_sprite
	check(any_tree.sprite.material == null and main.grass_tex.resource_path.ends_with("seasons/fall/grass.png")
		and (any_tree.sprite.texture.resource_path.contains("seasons/fall/")
			or not ResourceLoader.exists("res://assets/sprites/seasons/fall/%s.png" % fall_tree)),
		"the land changes to its fall art: autumn grass and trees")
	var a_rock = get_tree().get_nodes_in_group("rocks")[0]
	check(a_rock.sprite.texture.atlas.resource_path.contains("env002/r3a3/"), "rocks keep their approved R1 look in the fall (no seasonal rock art)")
	check(main.terrain.sources["water"].texture.resource_path.ends_with("seasons/fall/terrain_water.png")
		and main.terrain.sources["dirt"].texture.resource_path.ends_with("seasons/fall/terrain_dirt.png")
		and main.terrain.sources["cliff"].texture.resource_path.ends_with("seasons/fall/terrain_cliff.png"),
		"so do the pond, stream, paths and cliffs")
	Game.day = 3 * 28 + 1
	main._apply_season()
	check(Game.season() == "winter" and main.grass_tex.resource_path.ends_with("seasons/winter/grass.png")
		and main.terrain.sources["water"].texture.resource_path.ends_with("seasons/winter/terrain_water.png"),
		"winter: snow on the ground and an icy pond")
	await get_tree().process_frame
	check(main.dirt_tex.resource_path.ends_with("seasons/winter/dirt.png") and main.farm.soil_dry != null
		and main.farm.soil_dry.resource_path.ends_with("seasons/winter/soil_dry.png")
		and main.farm.soil_wet.resource_path.ends_with("seasons/winter/soil_wet.png"),
		"the roads and tilled soil change with the season too")
	var flutter: Array = get_tree().get_nodes_in_group("critters").filter(func(c): return c.kind == "butterfly")
	check(not flutter.is_empty() and flutter.all(func(b): return not b.visible), "no butterflies in winter")
	check(get_tree().get_nodes_in_group("seasonal_props").filter(func(p): return p is Sprite2D).all(func(p): return not p.visible),
		"mushrooms are gone in winter")
	Game.day = 1
	main._apply_season()
	check(flutter.all(func(b): return b.visible), "butterflies are back in spring")
	var prop_names: Array = get_tree().get_nodes_in_group("props").map(func(p): return p.get_meta("sprite", p.texture.resource_path.get_file()))
	check(get_tree().get_nodes_in_group("props").size() >= 20 and prop_names.has("prop_mailbox.png"), "the farm has its mailbox, pots, tools, hay and more")
	var cats: Array = get_tree().get_nodes_in_group("cats")
	check(cats.size() == 4, "a cat on the farm and three in town")
	var farm_cat: Node2D = cats.filter(func(c): return c.look == "cat_orange")[0]
	var pos_before: Vector2 = player.global_position
	var loc_before: String = main.location
	main.location = "outside"
	player.global_position = farm_cat.global_position + Vector2(14, 0)
	main._on_interact(player.target_cell())
	check(farm_cat.petted_time > 0.0, "E next to a cat pets it")
	player.global_position = pos_before
	main.location = loc_before
	var town_cats: Array = cats.filter(func(c): return c.walkable.is_valid())
	for i in 600:
		for c in town_cats:
			c._process(1.0 / 30.0)
	check(town_cats.all(func(c): return main.town.is_walkable(c.global_position) and c.global_position.distance_to(c.home) <= c.radius * 1.2),
		"town cats wander about but stay on the streets")
	Game.day = 57
	main._apply_season()
	Game.day = 1

	# Townsfolk: where they are through the day.
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	for tb in con.buildings.values():
		if tb.is_town() and tb.state != "built":
			tb.state = "built"
			tb.refresh()
			main.doors[tb.kind] = tb.door_position()
	var folk = main.townsfolk
	var lila = folk.people["lila"]
	var tessa = folk.people["tessa"]
	check(folk.people.size() == 4, "four townsfolk: Lila, Ardan, Tessa and Ronan")
	Game.minutes = 7 * 60
	folk.place_everyone()
	check(lila.area == "cottage_west" and tessa.area == "shop" and folk.people["ardan"].area == "church"
		and folk.people["ronan"].area == "smithy", "early morning: everyone's at home or at work")
	Game.minutes = 8 * 60
	for i in 60 * 8:
		await get_tree().physics_frame
	check(lila.area == "town" and lila.global_position.distance_to(folk.place_point("lila_garden")) < 2.0,
		"at 8:00 Lila walks out of her cottage to her garden")
	Game.minutes = 18 * 60
	for i in 60 * 10:
		await get_tree().physics_frame
	check(tessa.area == "inn", "at 18:00 Tessa walks from the shop to the inn")

	# The shop is shut while Tessa's away.
	main._enter("shop")
	player.global_position = main.interiors["shop"].spot("counter")
	main._on_interact(Vector2i.ZERO)
	check(not main.hud.dialogue.visible and not main.hud.seed_menu.visible, "the shop is closed in the evening")
	Game.minutes = 22 * 60
	folk.place_everyone()
	main._on_interact(Vector2i.ZERO)
	check(tessa.area == "shop" and not main.hud.dialogue.visible, "Tessa's home at night, but the shop stays shut")
	main._exit_building()
	main.go_to_town()

	# Talking and gifts.
	Game.minutes = 10 * 60
	folk.place_everyone()
	Game.met.clear()
	Game.friendship.clear()
	Game.talked_today.clear()
	Game.gifted_today.clear()
	player.global_position = lila.global_position + Vector2(0, -20)
	main._on_interact(Vector2i.ZERO)
	check(main.hud.dialogue.visible and main.hud.dialogue.name_label.text == "Lila", "E next to Lila starts a chat")
	check(main.hud.dialogue.text_label.text == main.TownsfolkData.LINES["lila"]["first"][0], "she introduces herself the first time")
	check(Game.friendship["lila"] == Game.FRIEND_TALK and "lila" in Game.met, "chatting raises friendship")
	main.hud.dialogue.close()
	main.talk("lila")
	check(Game.friendship["lila"] == Game.FRIEND_TALK, "only the first chat each day counts")
	check(main.hud.dialogue.text_label.text != main.TownsfolkData.LINES["lila"]["first"][0], "after that she says other things")
	Game.produce["strawberry"] = 2
	_pick_option(main, "Give a gift")
	_pick_option(main, "Strawberry (2)")
	check(Game.produce["strawberry"] == 1 and Game.friendship["lila"] == Game.FRIEND_TALK + Game.FRIEND_GIFT["love"],
		"Lila loves strawberries")
	check(main.hud.dialogue.text_label.text == main.TownsfolkData.LINES["lila"]["love"], "and says so")
	main.hud.dialogue.close()
	check(Game.give_gift("lila", "strawberry", main.TownsfolkData.PEOPLE) == "", "one gift per person per day")
	check(Game.give_gift("ronan", "strawberry", main.TownsfolkData.PEOPLE) == "dislike" and Game.friendship["ronan"] == 0,
		"Ronan dislikes strawberries (friendship can't go below zero)")
	Game.friendship["lila"] = 450
	check(Game.hearts("lila") == 4, "100 points per heart")
	main.talk("lila")
	check(main.hud.dialogue.hearts_label.text.begins_with("♥♥♥♥♡"), "the chat box shows her hearts")
	main.hud.dialogue.close()
	check(not player.frozen, "closing the chat lets you move again")

	# Raids: everyone outdoors hides at home; a wrecked home sends them to the inn.
	check(lila.area == "town", "Lila is out in the square at 10:00")
	var raider = _spawn_thief(main, main.TOWN_ORIGIN + main.TownLayout.ENTRY, 3)
	raider.mode = "town"
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(lila.area == "cottage_west", "bandits in town send Lila indoors")
	con.buildings["cottage_west"].damage(99)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(lila.area == "inn", "with her cottage wrecked, she shelters at the inn")
	main.talk("lila")
	check(main.hud.dialogue.text_label.text == main.TownsfolkData.LINES["lila"]["home_ruined"][0], "and talks about her cottage")
	main.hud.dialogue.close()
	var f_before: int = Game.friendship["ardan"] if Game.friendship.has("ardan") else 0
	main.town_raid_started = true
	main.town_raid_cleared = false
	raider.remove_from_group("enemies")
	raider.queue_free()
	main._advance_clock(10)
	check(main.town_raid_cleared and Game.friendship["ardan"] == f_before + Game.FRIEND_DEFENDED,
		"driving off the bandits makes the whole town grateful")

	# Heart events.
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	await get_tree().physics_frame
	for tb in con.buildings.values():
		if tb.is_town() and tb.state != "built":
			tb.state = "built"
			tb.refresh()
			main.doors[tb.kind] = tb.door_position()
	main.hud.dialogue.close()
	player.frozen = false
	Game.heart_events_done.clear()
	Game.heart_event_today = false
	Game.friendship = {"lila": 150, "ardan": 0, "tessa": 0, "ronan": 0}
	if not main.outdoors():
		main._exit_building()
	main.go_to_town()
	Game.minutes = 9 * 60
	folk.place_everyone()
	player.global_position = lila.global_position + Vector2(-40, -10)
	check(folk.heart_event_for("town", player.global_position).is_empty(), "no heart event before 2 hearts")
	Game.friendship["lila"] = 200
	var ev: Dictionary = folk.heart_event_for("town", player.global_position)
	check(ev.get("id", "") == "lila_2", "at 2 hearts, Lila's first heart event is ready in the morning")
	player.global_position = lila.global_position + Vector2(400, 0)
	check(folk.heart_event_for("town", player.global_position).is_empty(), "but only when you're near her")
	player.global_position = lila.global_position + Vector2(-40, -10)
	main._advance_clock(0)
	var box = main.hud.dialogue
	check(box.visible and player.frozen and box.text_label.text == ev["lines"][0][1], "walking by starts the scene")
	var pages := 1
	while box.options.size() == 1 and box.options[0]["label"] == "Next":
		box.choose(0)
		pages += 1
	check(pages == ev["lines"].size() and box.options.size() == ev["choice"].size(), "the scene steps through its lines to a choice")
	check(Game.heart_events_done.is_empty(), "nothing's recorded until you choose")
	var f0: int = Game.friendship["lila"]
	_pick_option(main, "Move it into the sun")
	check(box.text_label.text == ev["choice"][1][1] and Game.friendship["lila"] == f0 + 50, "your choice sets her reply and friendship")
	check("lila_2" in Game.heart_events_done and Game.heart_event_today, "the event is recorded")
	box.close()
	check(not player.frozen, "you can move again after the scene")
	check(folk.heart_event_for("town", player.global_position).is_empty(), "it doesn't repeat (and only one a day)")

	# An event indoors, with a reward: Ronan's at 8 hearts at the forge.
	Game.heart_event_today = false
	Game.heart_events_done.append_array(["ronan_2", "ronan_5"])
	Game.friendship["ronan"] = 800
	Game.owned_weapons = ["rusty_sword"]
	Game.weapon = "rusty_sword"
	Game.minutes = 10 * 60
	folk.place_everyone()
	main._enter("smithy")
	check(box.visible and box.name_label.text == "Ronan", "entering the forge at 8 hearts starts Ronan's scene")
	while box.options.size() == 1 and box.options[0]["label"] == "Next":
		box.choose(0)
	box.choose(0)
	check("steel_sword" in Game.owned_weapons and Game.weapon == "steel_sword", "Ronan's gift: a steel sword, equipped")
	check("received" in box.text_label.text, "the reward is shown")
	box.close()
	main._exit_building()
	Game.heart_event_today = false
	var you_page: Dictionary = main._speaker_page("you", "lila", "Hi", [])
	check(you_page["name"] == "You" and you_page["hearts"] == -1, "your own lines show your portrait, without hearts")

	# Story beats.
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	await get_tree().physics_frame
	box.close()
	Game.story_done.clear()
	Game.flags.clear()
	Game.objective = ""
	Game.shipped_total = 0
	Game.events_done.clear()
	Game.raids_beaten.clear()
	Game.last_town_raid_day = 0
	Game.heart_event_today = true  # keep heart events out of the way
	main.town_raid = {}
	main.town_raid_started = false
	main.town_raid_cleared = false
	Game.minutes = 8 * 60
	main.townsfolk.place_everyone()
	var story = main.story
	main._enter("house", false)
	check(not box.visible and story.ready_beat("house", player.global_position).is_empty(),
		"no story beat plays before its conditions are met")
	main._exit_building()
	main.go_to_town()
	check(box.visible and box.name_label.text == "Ardan", "the story starts the first time you reach town")
	_finish_scene(box)
	check(Game.story_done.has("welcome") and "ship" in Game.objective, "the welcome beat sets your first goal")
	# The HUD redraws in its _process, after the process_frame signal.
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.hud.objective_label.text.begins_with("Goal: "), "the goal shows under the top bar")
	main.go_to_farm()
	check(not box.visible, "a beat plays only once")

	main._enter("house", false)
	check(not box.visible, "the next beat waits for your first shipment")
	main._exit_building()
	Game.shipped_total = 40
	main._enter("house", false)
	check(box.visible and box.name_label.text == "", "after shipping, a note waits at home (narrator, no portrait)")
	_finish_scene(box)
	check("chapel" in Game.objective, "the goal moves on to the chapel")
	main._exit_building()

	Game.minutes = 18 * 60
	main.townsfolk.place_everyone()
	main._enter("church", false)
	check(not box.visible, "beats wait for their time window")
	main._exit_building()
	box.close()
	Game.minutes = 7 * 60
	main.townsfolk.place_everyone()
	var ardan_f := Game.friendship.get("ardan", 0) as int
	main._enter("church", false)
	check(box.visible and box.name_label.text == "Ardan", "Ardan's warning plays in the chapel while he's there")
	_finish_scene(box)
	check(main.town_raid.get("id", "") == "bandit_scouts", "a story beat sets off a town raid")
	check(Game.friendship["ardan"] == ardan_f + 30, "a choice's effects apply (+30 with Ardan)")
	check("Defend" in Game.objective, "and the goal says to defend the town")
	main._exit_building()
	box.close()

	Game.minutes = main.RAID_START - 10
	main._advance_clock(10)
	check(main.townsfolk.raid_on() and story.ready_beat("town", player.global_position).is_empty(),
		"beats wait while bandits are in town")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	await get_tree().physics_frame
	main._advance_clock(10)
	check("bandit_scouts" in Game.raids_beaten, "beating the raid is recorded")
	box.close()
	main.go_to_farm()
	main.go_to_town()
	var shade_spoke := false
	check(box.visible, "the aftermath plays when you're back in town")
	while box.visible and box.options.size() == 1 and box.options[0]["label"] == "Next":
		if box.name_label.text == "Shade":
			shade_spoke = true
		box.choose(0)
	_finish_scene(box)
	check(shade_spoke and "shade_known" in Game.flags, "Shade's letter shows Shade's portrait and sets a flag")

	Game.minutes = 7 * 60
	main.townsfolk.place_everyone()
	main.go_to_farm()
	main._enter("church", false)
	check(not box.visible, "the gang waits 5 days after the scouts")
	main._exit_building()
	box.close()
	Game.day += 5
	main.townsfolk.place_everyone()
	main._enter("church", false)
	check(box.visible, "5 days on, Ardan warns of the gang")
	while box.options.size() == 1 and box.options[0]["label"] == "Next":
		box.choose(0)
	_pick_option(main, "\"Who is Shade?\"")
	check("asked_about_shade" in Game.flags and main.town_raid.get("id", "") == "bandit_gang",
		"the second choice sets its own flag, and the gang is coming")
	box.close()
	main._exit_building()
	main.town_raid = {}

	# Conditions on their own.
	var pos: Vector2 = player.global_position
	check(not story.conditions_met({"season": "winter"}, "town", pos) and story.conditions_met({"season": Game.season()}, "town", pos), "season condition")
	check(not story.conditions_met({"hearts": {"lila": 11}}, "town", pos), "hearts condition")
	check(not story.conditions_met({"not_flags": ["shade_known"]}, "town", pos) and story.conditions_met({"flags": ["shade_known"]}, "town", pos), "flag conditions")
	check(not story.conditions_met({"day_min": Game.day + 1}, "town", pos), "day_min condition")
	var story_gold := Game.gold
	main.apply_story_effects({"gold": 50, "objective": ""})
	check(Game.gold == story_gold + 50 and Game.objective == "", "effects give rewards and can clear the goal")
	Game.heart_event_today = false

	# Saving and loading.
	var saves = main.SaveSystem
	saves.dir = "user://test_saves"
	for slot in range(1, saves.SLOTS + 1):
		saves.delete(slot)
	check(saves.latest_slot() == 0 and saves.describe(1).ends_with("empty -"), "no saves to begin with")
	box.close()
	var lurker = _spawn_thief(main, Vector2(600, 600), 3)
	check(saves.save_game(main, 1) != "" and not saves.exists(1), "can't save with raiders about")
	lurker.remove_from_group("enemies")
	lurker.queue_free()
	await get_tree().physics_frame

	# Make the game easy to recognise.
	Game.gold = 4321
	Game.wood = 500
	Game.stone = 500
	Game.flags.append("saved_flag")
	Game.objective = "Test goal"
	var save_soil := Vector2i(-1, -1)
	var wall_cell := Vector2i(-1, -1)
	for y in range(14, 26):
		for x in range(15, 31):
			var c := Vector2i(x, y)
			if farm.tiles.has(c) or main.fences.has_fence(c):
				continue
			if save_soil.x < 0 and farm.till_problem(c) == "":
				save_soil = c
			elif wall_cell.x < 0 and main.fences.placement_problem(c, "wall") == "":
				wall_cell = c
	farm.till(save_soil)
	farm.plant(save_soil, "corn")
	farm.tiles[save_soil]["age"] = 2
	main.fences.place(wall_cell, "wall")
	main.fences.fences[wall_cell].hp = 3
	var save_woods = main.woodland
	var tree_ids: Array = save_woods.trees.keys()
	var stumped: int = tree_ids[0]
	var felled: int = tree_ids[1]
	save_woods.trees[stumped].set_stage("stump")
	var gone: Node = save_woods.trees[felled]
	gone.cleared.emit(gone)
	gone.queue_free()
	var rock_id: int = main.quarry.rocks.keys()[0]
	main.quarry.rocks[rock_id].set_stage("mid")
	main.quarry.rocks[rock_id].hits = 1
	var rock_variant: String = main.quarry.rocks[rock_id].variant
	# A rock broken today: its rubble is saved too.
	var rubble_id: int = main.quarry.rocks.keys()[1]
	var rubble_variant: String = main.quarry.rocks[rubble_id].variant
	while main.quarry.rocks.has(rubble_id):
		main.quarry.rocks[rubble_id].smash(4)
	con.buildings["windmill"].damage(999)
	main.go_to_town()
	box.close()
	player.global_position = main.TOWN_ORIGIN + Vector2(900, 700)
	Game.minutes = 13 * 60 + 20
	var want := {"tiles": farm.tiles.size(), "fences": main.fences.fences.size(), "trees": save_woods.trees.size(),
		"rocks": main.quarry.rocks.size(), "day": Game.day, "animals": Game.animals.size(),
		"buildings": con.buildings.keys(), "story": Game.story_done.duplicate(), "pos": player.global_position,
		"house": Game.house_level, "friend": Game.friendship.duplicate()}

	check(saves.save_game(main, 2) == "" and saves.exists(2) and Game.current_slot == 2, "the game saves into a slot")
	check(saves.latest_slot() == 2 and "4321G" in saves.describe(2), "the slot list shows the save")
	var saved: Dictionary = saves.read(2)
	check(saved["game"]["gold"] == 4321 and typeof(saved["game"]["day"]) == TYPE_INT, "the save reads back with its types")

	# A new game starts clean.
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	Game.reset()
	check(Game.gold == 200 and Game.flags.is_empty() and Game.story_done.is_empty() and Game.day == 1,
		"a new game resets everything")

	# Load it into a fresh game, the way the title screen and pause menu do.
	Game.import_state(saved["game"])
	Game.pending_load = saved
	Game.current_slot = 2
	var loaded: Node2D = load("res://scenes/main.tscn").instantiate()
	add_child(loaded)
	await get_tree().process_frame
	loaded.set_process(false)
	loaded.hud.dialogue.close()
	check(Game.pending_load.is_empty(), "the world is rebuilt from the save")
	check(Game.gold == 4321 and Game.day == want["day"] and Game.minutes == 13 * 60 + 20 and Game.objective == "Test goal",
		"gold, day, time and goal come back")
	check(Game.flags.get_typed_builtin() == TYPE_STRING and "saved_flag" in Game.flags, "story flags come back (still a typed list)")
	check(Game.story_done == want["story"] and Game.friendship == want["friend"] and Game.animals.size() == want["animals"],
		"story progress, friendship and animals come back")
	check(loaded.farm.tiles.size() == want["tiles"] and loaded.farm.tiles[save_soil]["crop"] == "corn" and loaded.farm.tiles[save_soil]["age"] == 2,
		"tilled save_soil and growing crops come back")
	check(loaded.fences.fences.size() == want["fences"] and loaded.fences.fences[wall_cell].kind == "wall"
		and loaded.fences.fences[wall_cell].hp == 3, "fences and walls come back, damage and all")
	check(loaded.woodland.trees.size() == want["trees"] and loaded.woodland.trees[stumped].stage == "stump"
		and not loaded.woodland.trees.has(felled), "trees come back: stumps stay stumps, felled trees stay gone")
	var back_rock = loaded.quarry.rocks.get(rock_id)
	check(loaded.quarry.rocks.size() == want["rocks"] and back_rock != null and back_rock.stage == "mid" and back_rock.hits == 1
		and back_rock.variant == rock_variant and back_rock.state == 1, "rocks come back: the same rock, partly broken, cracked as before")
	var back_rubble = loaded.quarry.rubble.get(rubble_id)
	check(back_rubble != null and back_rubble.variant == rubble_variant and back_rubble.broken and back_rubble.state == 4
		and back_rubble.collision_layer == 0 and not loaded.quarry.rocks.has(rubble_id) and back_rubble.smash(4) == 0,
		"a broken rock comes back as rubble: no collision and no more stone")
	check(loaded.construction.buildings.keys() == want["buildings"] and loaded.construction.buildings["windmill"].state == "ruined"
		and not loaded.doors.has("windmill"), "buildings come back, wrecked ones still wrecked")
	check(loaded.location == "town" and loaded.player.area == "town" and loaded.player.global_position == want["pos"],
		"you're back where you saved")
	loaded._end_day("You slept soundly.", true)
	check(saves.read(2)["summary"]["date"] == Game.date_text(), "sleeping in bed saves the game")
	var pause = loaded.hud.pause_menu
	pause.open()
	check(pause.visible and get_tree().paused and pause.menu.options[0]["label"] == "Resume", "Esc opens the pause menu and pauses the game")
	pause.menu.choose_label("Save game")
	check(pause.menu.options.size() == saves.SLOTS + 1 and pause.menu.options[1]["label"].ends_with("*"), "the save menu lists the slots, marking yours")
	pause.menu.choose_label("Slot 2")
	check("Saved in slot 2" in pause.menu.text_label.text, "saving from the pause menu")
	pause.close()
	check(not get_tree().paused, "closing the menu unpauses")
	var title: Control = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	var cont: Dictionary = title.menu.options[0]
	check(cont["label"].begins_with("Continue") and not cont.get("disabled", false) and Game.date_text() in cont["label"],
		"the title screen offers to continue the latest save")
	title.slots_page("load")
	check(title.menu.options[0].get("disabled", false) and not title.menu.options[1].get("disabled", false),
		"empty slots can't be loaded")
	title.main_page()
	title.menu.choose_label("Delete save")
	title.menu.choose_label("Slot 2")
	check(title.menu.title_label.text == "Delete this save?" and saves.exists(2), "deleting asks first")
	title.menu.choose_label("No")
	check(saves.exists(2), "saying no keeps the save")
	title.menu.choose_label("Slot 2")
	title.menu.choose_label("Yes")
	check(not saves.exists(2) and saves.latest_slot() == 0 and title.menu.options[0].get("disabled", false),
		"deleting the last save takes you back, with Continue greyed out")
	title.queue_free()
	saves.save_game(loaded, 3)
	pause.open()
	pause.menu.choose_label("Delete a save")
	check(pause.menu.options[0].get("disabled", false) and not pause.menu.options[2].get("disabled", false),
		"the pause menu's delete list skips empty slots")
	pause.menu.choose_label("Slot 3")
	pause.menu.choose_label("Yes")
	check(not saves.exists(3) and "deleted" in pause.menu.text_label.text, "deleting from the pause menu")
	pause.close()
	for slot in range(1, saves.SLOTS + 1):
		saves.delete(slot)

	# ---- Turn-based battles ----
	var bt = loaded.battle
	bt.fast = true
	bt.rng.seed = 12345
	Game.levels["farmer"] = 1
	Game.xp["farmer"] = 0
	Game.weapon = "rusty_sword"
	Game.shield = ""
	Game.restore_party()
	check(Game.stat("farmer", "atk") == 5 + 3 and Game.stat("farmer", "hp") == 28, "level 1 battle stats, with the rusty sword")
	Game.weapon = "greatsword"
	check(Game.stat("farmer", "atk") == 5 + 13 and Game.skills_of("farmer")[0] == "sweep", "a better weapon adds attack")
	Game.weapon = "spear"
	check(Game.skills_of("farmer")[0] == "pierce", "each weapon has its own skill")
	Game.shield = "kite"
	check(Game.stat("farmer", "def") == 2 + 4 and Game.block_chance("farmer") > 0.0, "a shield adds defence and a chance to block")
	var bt_ups := Game.gain_xp("farmer", 30)
	check(Game.levels["farmer"] == 2 and bt_ups.size() == 1 and Game.party_hp["farmer"] == Game.stat("farmer", "hp")
		and Game.stat("farmer", "hp") == 35, "experience raises your level and HP")
	Game.restore_party()
	loaded.battle_grace = 0.0
	var bt_gold: int = Game.gold
	check(loaded.start_battle(["thornling"], {"backdrop": null}), "a battle starts")
	check(bt.active and bt.visible and get_tree().paused and bt.phase == "command" and bt.foes.size() == 1,
		"the battle screen opens, pauses the world and asks for a command")
	check("Thornling appears" in bt.message.text or "What will you do" in bt.message.text, "the battle announces the foe")
	for i in 10:
		if not bt.active:
			break
		bt.act({"type": "attack", "target": 0})
	check(not bt.active and not bt.visible and not get_tree().paused, "beating every foe ends the battle")
	check(Game.gold == bt_gold + 4 and Game.xp["farmer"] == 30 + 5, "winning pays gold and experience")

	# Skills use SP; food from the basket heals.
	loaded.battle_grace = 0.0
	loaded.start_battle(["mudling", "mudling"], {"backdrop": null})
	check(bt.foes[0]["name"] == "Mudling A" and bt.foes[1]["name"] == "Mudling B", "two of a kind get letters")
	var bt_sp: int = Game.party_sp["farmer"]
	bt.act({"type": "skill", "skill": "sweep"})
	check(Game.party_sp["farmer"] == bt_sp - 4, "a skill costs SP")
	check(bt.foes[0]["hp"] < bt.foes[0]["max_hp"] and bt.foes[1]["hp"] < bt.foes[1]["max_hp"], "Sweeping Slash hits every foe")
	Game.produce["turnip"] = 2
	Game.party_hp["farmer"] = 5
	bt.act({"type": "item", "item": "turnip"})
	check(Game.produce["turnip"] == 1, "eating food in battle uses it up")
	bt._open_list("item")
	check(bt.list_entries.size() >= 1 and bt.list_entries[0]["id"] == "turnip", "the Item menu lists the food in your basket")
	bt._cancel()
	var bt_hp: int = Game.party_hp["farmer"]
	bt.phase = "command"
	await bt._heal("farmer", 10, 0)
	check(Game.party_hp["farmer"] == mini(bt_hp + 10, Game.stat("farmer", "hp")), "healing restores HP, up to the maximum")
	# Running away.
	var bt_ran := false
	for i in 20:
		if not bt.active:
			bt_ran = bt.result == "run"
			break
		Game.party_hp["farmer"] = Game.stat("farmer", "hp")
		bt.act({"type": "run"})
	check(bt_ran and not get_tree().paused and loaded.battle_grace > 0.0, "running away ends the battle, with a moment's grace")
	check(not loaded.start_battle(["thornling"], {"backdrop": null}), "no new battle during the grace after running")
	loaded.battle_grace = 0.0

	# Menus: picking Attack asks which foe; Esc goes back.
	loaded.battle_grace = 0.0
	loaded.start_battle(["thornling", "dusk_crow"], {"backdrop": null})
	bt.cmd_index = 0
	bt._confirm()
	check(bt.phase == "target" and bt.cursor.visible, "Attack asks which foe")
	bt._move(1)
	check(bt.target_index == 1 and "Dusk Crow" in bt.message.text, "left / right picks the foe")
	bt._cancel()
	check(bt.phase == "command", "Esc goes back to the commands")
	bt.cmd_index = 1
	bt._confirm()
	check(bt.phase == "skill" and bt.list_entries.size() == 2, "the Skill menu lists your skills")
	bt._cancel()

	# Losing is game over.
	Game.party_hp["farmer"] = 1
	for i in 20:
		if not bt.active:
			break
		bt.act({"type": "defend"})
	check(bt.result == "lose" and bt.game_over.visible, "losing a battle is game over")
	check(bt.game_over.menu.options[0].get("disabled", false) and bt.game_over.menu.options[1]["label"] == "Title screen",
		"with no save, game over offers only the title screen")
	bt.game_over.visible = false
	bt.visible = false
	get_tree().paused = false
	Game.restore_party()

	# The wilds: off the farm's south road, foes walk about; touching one is a battle.
	loaded._exit_building() if not loaded.outdoors() else null
	loaded.go_to_farm()
	loaded.player.global_position = Vector2(1024, 1270)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(loaded.location == "wilds" and loaded.player.area == "wilds", "the forest road leads to the wilds")
	Game.foes_beaten.clear()
	loaded.wilds.spawn_foes()
	check(get_tree().get_nodes_in_group("foes").size() == loaded.wilds.SPAWNS.size(), "foes roam the wilds")
	var wfoe = loaded.wilds.foes[0]
	wfoe.global_position = loaded.player.global_position + Vector2(8, 0)
	loaded.player.facing = Vector2.RIGHT
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(bt.active and bt.foes.size() == wfoe.group.size(), "touching a foe starts a battle with its group")
	for i in 20:
		if not bt.active:
			break
		Game.party_hp["farmer"] = Game.stat("farmer", "hp")
		bt.act({"type": "attack", "target": 0})
	await get_tree().process_frame
	check(not is_instance_valid(wfoe) and 0 in Game.foes_beaten, "a beaten foe is gone for the day")
	loaded.wilds.spawn_foes()
	check(loaded.wilds.foes.size() == loaded.wilds.SPAWNS.size() - 1, "beaten foes don't come back the same day")
	check(not bt.active, "a beaten foe doesn't start another battle as it leaves")
	loaded.battle_grace = 0.0
	var foe2 = loaded.wilds.foes[0]
	foe2.hit(1, Vector2.RIGHT)
	check(bt.active and "strike first" in bt.message.text or bt.phase == "command", "hitting a foe first gives you a free round")
	for i in 20:
		if not bt.active:
			break
		Game.party_hp["farmer"] = Game.stat("farmer", "hp")
		bt.act({"type": "attack", "target": 0})
	await get_tree().process_frame
	var wild_save := Game.export_state()
	check(wild_save["levels"]["farmer"] == Game.levels["farmer"] and wild_save["foes_beaten"].size() == 2,
		"levels and today's beaten foes are saved")
	loaded.player.global_position = loaded.WILDS_ORIGIN + Vector2(800, 6)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(loaded.location == "outside" and get_tree().get_nodes_in_group("foes").is_empty(), "walking back north returns to the farm")
	Game.party_hp["farmer"] = 3
	loaded._end_day("You slept soundly.")
	check(Game.party_hp["farmer"] == Game.stat("farmer", "hp") and Game.foes_beaten.is_empty(),
		"sleeping restores HP and SP, and the foes are back tomorrow")

	# Town raids: bandits you meet fight you turn by turn, with their friends close by.
	loaded.go_to_town()
	var b1 = _spawn_thief(loaded, loaded.player.global_position + Vector2(60, 0), 3)
	var b2 = _spawn_thief(loaded, loaded.player.global_position + Vector2(90, 0), 3)
	for bnd in [b1, b2]:
		bnd.mode = "town"
		bnd.main = loaded
		bnd.town = loaded.town
		bnd.battle_id = "bandit_scout"
	loaded.battle_grace = 0.0
	loaded.encounter_bandits(b1, false)
	check(bt.active and bt.foes.size() == 2 and bt.foes[0]["id"] == "bandit_scout", "meeting a bandit fights it and those nearby")
	for i in 30:
		if not bt.active:
			break
		Game.party_hp["farmer"] = Game.stat("farmer", "hp")
		bt.act({"type": "attack", "target": 0})
	check(not b1.is_in_group("enemies") and not b2.is_in_group("enemies") and not loaded.townsfolk.raid_on(),
		"beating the bandits drives them out of town")
	await get_tree().process_frame

	# A save from the old square farm: soil, fences and trees where the new
	# layout has paths, cliffs or nothing are dropped, and you wake at the door.
	var old_save: Dictionary = saves.capture(loaded)
	old_save.erase("farm_layout")
	old_save["farm"][Vector2i(20, 12)] = {"tilled": true, "watered": false, "crop": "", "age": 0}
	old_save["farm"][Vector2i(22, 18)] = {"tilled": true, "watered": false, "crop": "turnip", "age": 1}
	old_save["fences"].append({"cell": Vector2i(20, 26), "kind": "fence", "hp": 3})
	old_save["trees"][999] = {"stage": "tree", "hp": 4, "age": 9, "sprite": "tree_round"}
	old_save["main"]["location"] = "outside"
	old_save["player"]["area"] = "farm"
	old_save["player"]["position"] = Vector2(100, 100)
	old_save["player"]["mount"] = 0
	saves.restore(loaded, old_save)
	check(not loaded.farm.tiles.has(Vector2i(20, 12)) and loaded.farm.tiles.has(Vector2i(22, 18))
		and not loaded.fences.has_fence(Vector2i(20, 26)) and not loaded.woodland.trees.has(999),
		"an old-farm save drops soil, fences and trees that don't fit the new layout")
	check(loaded.location == "outside" and loaded.player.global_position.distance_to(loaded.DOOR + Vector2(0, 16)) < 1.0,
		"and you start at the front door")
	check(saves.capture(loaded)["farm_layout"] == saves.FARM_LAYOUT, "new saves note the farm layout they were made on")

	# --- ENV-001 ground art (the environmental test area) ----------------------
	var Lib = load("res://scripts/env_library.gd")
	var env_map: Array = load("res://scripts/env_test.gd").MAP
	var missing: Array = []
	for mat in ["maintained", "meadow", "shaded", "wild", "flowered", "rocky", "mossy", "worn", "dirt", "cobble"]:
		if not ResourceLoader.exists(Lib.ground(mat)):
			missing.append(mat)
	for mat in Lib.BLENDS:
		if not ResourceLoader.exists(Lib.blend(mat)):
			missing.append("blend " + mat)
	for kind in Lib.SOIL:
		if not ResourceLoader.exists(Lib.soil(kind)):
			missing.append(kind)
	for mat in Lib.DECOR:
		for dec in Lib.DECOR[mat][1]:
			if not ResourceLoader.exists(Lib.overlay(dec)):
				missing.append(dec)
	check(missing.is_empty(), "every ENV-001 texture, blend and decoration is there %s" % [missing])
	# Any two variations of a ground can sit side by side or one above the
	# other without a seam: the step across the join is no bigger than the
	# texture's own pixel-to-pixel steps.
	var worst := 0.0
	for mat in ["maintained", "meadow", "shaded", "wild", "flowered", "rocky", "mossy", "worn", "dirt", "cobble"]:
		var img: Image = load(Lib.ground(mat)).get_image()
		var inner := 0.0
		for y in 32:
			for x in range(1, 31):
				inner += _color_step(img.get_pixel(x, y), img.get_pixel(x + 1, y))
		inner /= 32.0 * 30.0
		for va in 4:
			for vb in 4:
				var across := 0.0
				var down := 0.0
				for k in 32:
					across += _color_step(img.get_pixel(va * 32 + 31, k), img.get_pixel(vb * 32, k))
					down += _color_step(img.get_pixel(va * 32 + k, 31), img.get_pixel(vb * 32 + k, 0))
				worst = maxf(worst, maxf(across, down) / 32.0 / maxf(inner, 0.001))
	check(worst < 1.6, "ground variations join without seams (worst join %.2f x a normal pixel step)" % worst)
	# Blend shapes agree along every side they share with a neighbour.
	var mismatched := 0
	for mat in ["dirt", "meadow"]:
		var bimg: Image = load(Lib.blend(mat)).get_image()
		for m in range(1, 16):
			for n in range(1, 16):
				# m's right side (its top-right and bottom-right corners) meets
				# n's left side (its top-left and bottom-left).
				if ((m >> 1) & 1) != (n & 1) or ((m >> 3) & 1) != ((n >> 2) & 1):
					continue
				var diff := 0
				for k in 32:
					if (bimg.get_pixel(m * 32 + 31, k).a > 0.5) != (bimg.get_pixel(n * 32, k).a > 0.5):
						diff += 1
				mismatched = maxi(mismatched, diff)
	check(mismatched <= 3, "path and meadow edges line up tile to tile (at most %d stray pixels)" % mismatched)
	var GL = load("res://scripts/ground_layers.gd")
	var g1 = GL.new()
	var g2 = GL.new()
	add_child(g1)
	add_child(g2)
	g1.build(env_map)
	g2.build(env_map)
	var same := true
	var counts := [0, 0, 0, 0]
	for y in env_map.size():
		for x in env_map[0].length():
			var at: Vector2i = g1.layers["maintained"].get_cell_atlas_coords(Vector2i(x, y))
			counts[at.x] += 1
			if at != g2.layers["maintained"].get_cell_atlas_coords(Vector2i(x, y)):
				same = false
	var d1: Array = g1.decor.get_children().map(func(c): return [c.position, c.texture.resource_path])
	var d2: Array = g2.decor.get_children().map(func(c): return [c.position, c.texture.resource_path])
	check(same and d1 == d2 and d1.size() > 15 and d1.size() < 50,
		"variations and decorations land in the same places every time, and there are fewer of them (%d)" % d1.size())
	check(counts.min() > 0 and counts.max() < env_map.size() * env_map[0].length() * 0.4, "all four grass variations are used, none too often %s" % [counts])
	var solid: Array = g1.find_children("*", "CollisionObject2D", true, false)
	check(solid.is_empty() and g1.tile_set.get_physics_layers_count() == 0, "ground art and decorations have no collision")
	var on_paths: Array = g1.decor.get_children().filter(func(c): return g1.material_at(c.get_meta("cell")) in ["dirt", "cobble", "soil_dry", "soil_wet"])
	check(on_paths.is_empty(), "no decorations on paths or tilled soil")
	var g3 = GL.new()
	g3.old_art = true
	add_child(g3)
	g3.build(env_map)
	check(g3.layers.has("dirt") and g3.layers["maintained"].get_used_cells().size() == 600, "the test area can also be drawn in the old art, for comparison")
	for g in [g1, g2, g3]:
		g.queue_free()

	# --- ENV-001 spring batch: supplied art, used exactly as delivered --------
	var untouched := true
	for rel in Lib.SUPPLIED_MD5:
		if FileAccess.get_md5(Lib.DIR + rel) != Lib.SUPPLIED_MD5[rel]:
			untouched = false
	check(untouched, "every supplied spring file is byte-for-byte as delivered (%d files)" % Lib.SUPPLIED_MD5.size())
	var sp := {}
	for nm in ["ground_maintained", "ground_dirt", "blend_dirt", "soil_dry", "soil_wet"]:
		sp[nm] = load(Lib.art(nm, "spring")).get_image()
	check(sp["ground_maintained"].get_size() == Vector2i(128, 32) and sp["ground_dirt"].get_size() == Vector2i(128, 32)
		and sp["blend_dirt"].get_size() == Vector2i(512, 128) and sp["soil_dry"].get_size() == Vector2i(128, 32)
		and sp["soil_wet"].get_size() == Vector2i(128, 32), "the spring files are the requested sizes")
	var distinct := true
	for nm in ["ground_maintained", "ground_dirt", "soil_dry", "soil_wet"]:
		var tiles := []
		for v in 4:
			tiles.append(sp[nm].get_region(Rect2i(v * 32, 0, 32, 32)).get_data())
		for a_i in 4:
			for b_i in range(a_i + 1, 4):
				if tiles[a_i] == tiles[b_i]:
					distinct = false
	check(distinct, "each spring sheet has four different variations")
	var sp_worst := 0.0
	for nm in ["ground_maintained", "ground_dirt"]:
		var img: Image = sp[nm]
		var inner := 0.0
		for y in 32:
			for x in range(1, 31):
				inner += _color_step(img.get_pixel(x, y), img.get_pixel(x + 1, y))
		inner /= 32.0 * 30.0
		for va in 4:
			for vb in 4:
				var across := 0.0
				var down := 0.0
				for k in 32:
					across += _color_step(img.get_pixel(va * 32 + 31, k), img.get_pixel(vb * 32, k))
					down += _color_step(img.get_pixel(va * 32 + k, 31), img.get_pixel(vb * 32 + k, 0))
				sp_worst = maxf(sp_worst, maxf(across, down) / 32.0 / maxf(inner, 0.001))
	check(sp_worst < 1.6, "spring grass and dirt variations join without seams in any order (worst %.2f)" % sp_worst)
	var bd: Image = sp["blend_dirt"]
	var col0_empty := true
	var corners_ok := true
	var sides_bad := 0
	var fill_ok := true
	for v in 4:
		for y in 32:
			for x in 32:
				if bd.get_pixel(x, v * 32 + y).a > 0.0:
					col0_empty = false
		for m in range(1, 16):
			var ox := m * 32
			var oy := v * 32
			var bits := [m & 1, (m >> 1) & 1, (m >> 2) & 1, (m >> 3) & 1]
			var seen := [bd.get_pixel(ox, oy).a > 0.5, bd.get_pixel(ox + 31, oy).a > 0.5,
				bd.get_pixel(ox, oy + 31).a > 0.5, bd.get_pixel(ox + 31, oy + 31).a > 0.5]
			for k in 4:
				if bool(bits[k]) != seen[k]:
					corners_ok = false
		for y in 32:
			for x in 32:
				var bc: Color = bd.get_pixel(15 * 32 + x, v * 32 + y)
				var dc: Color = sp["ground_dirt"].get_pixel(v * 32 + x, y)
				if not Color(bc.r, bc.g, bc.b).is_equal_approx(Color(dc.r, dc.g, dc.b)):
					fill_ok = false
	for m in range(1, 16):
		for n in range(1, 16):
			for va in 4:
				for vb in 4:
					if ((m >> 1) & 1) == (n & 1) and ((m >> 3) & 1) == ((n >> 2) & 1):
						for k in 32:
							if (bd.get_pixel(m * 32 + 31, va * 32 + k).a > 0.5) != (bd.get_pixel(n * 32, vb * 32 + k).a > 0.5):
								sides_bad += 1
					if ((m >> 2) & 1) == (n & 1) and ((m >> 3) & 1) == ((n >> 1) & 1):
						for k in 32:
							if (bd.get_pixel(m * 32 + k, va * 32 + 31).a > 0.5) != (bd.get_pixel(n * 32 + k, vb * 32).a > 0.5):
								sides_bad += 1
	check(col0_empty and corners_ok, "all 16 dirt shapes are in the documented order (column 0 empty, corners match their bits)")
	check(sides_bad == 0, "every dirt shape meets every compatible neighbour exactly, sideways and up-down (%d stray pixels)" % sides_bad)
	check(fill_ok, "the all-dirt shape matches the plain dirt sheet, so filled paths have no seams")

	# --- Tile quality: no visible grid, real variations, clean transitions ----
	# Detail = the average colour change between neighbouring pixels. A tile
	# whose edges are smoothed (Revision 3) reads as a grid even when it joins
	# without a seam, so edge detail must be 85-115% of the tile's interior,
	# and the band across every join at least 70% of it.
	for q_extra in ["ground_meadow", "ground_shaded", "ground_wild", "ground_flowered"]:
		sp[q_extra] = load(Lib.art(q_extra, "spring")).get_image()
		check(Lib.art(q_extra, "spring").contains("/spring/") and sp[q_extra].get_size() == Vector2i(128, 32),
			"%s: supplied spring sheet, 128 x 32" % q_extra)
	for q_nm in ["ground_maintained", "ground_dirt", "ground_meadow", "ground_shaded", "ground_wild", "ground_flowered"]:
		var q_img: Image = sp[q_nm]
		# Edge brightness: a band brighter or darker than the tile's middle
		# shows as stripes or rows even when the joins match (batch 2's first
		# shaded grass).
		var q_shift := _edge_brightness_shift(q_img)
		check(q_shift <= 8.0, "%s: no edge band brighter or darker than the tile (largest shift %.1f of 255, limit 8)" % [q_nm, q_shift])
		# Hard lines: a 1-pixel line 16+ pixels long repeats on every copy of
		# the tile and reads as a grid. Sheets in KNOWN_ART_DEFECTS are awaiting
		# a corrected revision: reported, not failed. Empty it once fixed.
		var q_lines := _thin_lines(q_img)
		if q_nm in KNOWN_ART_DEFECTS:
			print("KNOWN ART DEFECT %s: %d thin line(s) 16+ px long (%s)" % [q_nm, q_lines, KNOWN_ART_DEFECTS[q_nm]])
		else:
			check(q_lines == 0, "%s: no hard 1-pixel lines that would repeat as a grid (%d found)" % [q_nm, q_lines])
		var q_edge_sum := 0.0
		var q_core_sum := 0.0
		var q_per_var := []
		var q_mid_sum := 0.0
		for q_v in 4:
			var q_ox := q_v * 32
			var q_e := (_region_detail(q_img, Rect2i(q_ox, 0, 32, 4)) + _region_detail(q_img, Rect2i(q_ox, 28, 32, 4))
				+ _region_detail(q_img, Rect2i(q_ox, 0, 4, 32)) + _region_detail(q_img, Rect2i(q_ox + 28, 0, 4, 32))) / 4.0
			var q_c := _region_detail(q_img, Rect2i(q_ox + 4, 4, 24, 24))
			q_edge_sum += q_e
			q_core_sum += q_c
			q_per_var.append("%d%%" % roundi(100.0 * q_e / q_c))
			q_mid_sum += _region_detail(q_img, Rect2i(q_ox + 8, 8, 16, 16))
		var q_edge_ratio := q_edge_sum / q_core_sum
		check(q_edge_ratio >= 0.85 and q_edge_ratio <= 1.15,
			"%s: edge detail is %d%% of the interior (target 85-115%%; variations %s)" % [q_nm, roundi(100.0 * q_edge_ratio), ", ".join(q_per_var)])
		var q_join_sum := 0.0
		var q_joins := 0
		for q_va in 4:
			for q_vb in 4:
				q_join_sum += _join_detail(q_img, q_va, q_vb, true) + _join_detail(q_img, q_va, q_vb, false)
				q_joins += 2
		var q_join_ratio := (q_join_sum / q_joins) / (q_mid_sum / 4.0)
		check(q_join_ratio >= 0.7, "%s: no smoothing across tile joins (%d%% of interior detail, minimum 70%%)" % [q_nm, roundi(100.0 * q_join_ratio)])
		var q_max_corr := -1.0
		for q_va in 4:
			for q_vb in range(q_va + 1, 4):
				q_max_corr = maxf(q_max_corr, _interior_corr(q_img, q_va, q_vb))
		check(q_max_corr < 0.5, "%s: the four variations are different pictures, not copies (closest pair correlates %.2f)" % [q_nm, q_max_corr])
		var q_opaque := true
		for q_y in 32:
			for q_x in 128:
				if q_img.get_pixel(q_x, q_y).a < 1.0:
					q_opaque = false
		check(q_opaque, "%s: fully opaque" % q_nm)
	# All 64 transition tiles: binary alpha, each shape a real mixture (15 all
	# dirt), its four variations different, and every side whose two corners
	# agree solid or clear at its midpoint, so diagonal shapes (6 and 9) meet
	# any neighbour without a stray band.
	var q_alpha_binary := true
	var q_mixtures_ok := true
	var q_variants_differ := true
	var q_mids_ok := true
	for q_m in 16:
		var q_datas := []
		for q_v in 4:
			var q_r := Rect2i(q_m * 32, q_v * 32, 32, 32)
			q_datas.append(bd.get_region(q_r).get_data())
			var q_solid := 0
			for q_y in 32:
				for q_x in 32:
					var q_al := bd.get_pixel(q_r.position.x + q_x, q_r.position.y + q_y).a
					if q_al > 0.0 and q_al < 1.0:
						q_alpha_binary = false
					if q_al > 0.5:
						q_solid += 1
			if (q_m == 0 and q_solid != 0) or (q_m == 15 and q_solid != 1024) or (q_m > 0 and q_m < 15 and (q_solid == 0 or q_solid == 1024)):
				q_mixtures_ok = false
			if q_m == 0:
				continue
			var q_tl := q_m & 1
			var q_tr := (q_m >> 1) & 1
			var q_bl := (q_m >> 2) & 1
			var q_br := (q_m >> 3) & 1
			for q_side in [[q_tl, q_tr, Vector2i(16, 0)], [q_bl, q_br, Vector2i(16, 31)], [q_tl, q_bl, Vector2i(0, 16)], [q_tr, q_br, Vector2i(31, 16)]]:
				if q_side[0] == q_side[1]:
					var q_p: Vector2i = q_r.position + q_side[2]
					if (bd.get_pixel(q_p.x, q_p.y).a > 0.5) != (q_side[0] == 1):
						q_mids_ok = false
		if q_m > 0:
			for q_va in 4:
				for q_vb in range(q_va + 1, 4):
					if q_datas[q_va] == q_datas[q_vb]:
						q_variants_differ = false
	check(q_alpha_binary, "all 64 transition tiles use only fully clear or fully solid pixels")
	check(q_mixtures_ok, "shape 0 is empty, shape 15 is all dirt, shapes 1-14 mix dirt and grass, in all 4 variations")
	check(q_variants_differ, "every shape's four variations are different")
	check(q_mids_ok, "every transition side meets its neighbour cleanly, including the diagonal shapes")
	var soil_same := true
	for y in 32:
		for x in 128:
			if (sp["soil_dry"].get_pixel(x, y).a > 0.5) != (sp["soil_wet"].get_pixel(x, y).a > 0.5):
				soil_same = false
	check(soil_same, "dry and watered soil have exactly the same outline")
	var g4 = GL.new()
	g4.batch = "spring"
	add_child(g4)
	g4.build(env_map)
	var shapes := {}
	var dirt_layer: TileMapLayer = g4.layers["dirt"]
	for c in dirt_layer.get_used_cells():
		var tex_path: String = g4.tile_set.get_source(dirt_layer.get_cell_source_id(c)).texture.resource_path
		shapes[15 if tex_path.contains("ground_dirt") else dirt_layer.get_cell_atlas_coords(c).x] = true
	check(shapes.size() == 15, "the test area shows all 15 dirt shapes (the 16th is no dirt) %s" % [shapes.keys()])
	check(g4.layers["maintained"].tile_set.get_source(g4.layers["maintained"].get_cell_source_id(Vector2i(0, 0))).texture.resource_path.ends_with("spring/ground_maintained_spring.png")
		and g4.tile_set.get_source(g4.layers["soil_wet"].get_cell_source_id(Vector2i(4, 11))).texture.resource_path.ends_with("spring/soil_wet_spring.png"),
		"the test area draws the supplied spring grass, path and soil")
	check(g4.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "nearest-neighbour filtering (no smoothing)")
	g4.queue_free()

	# --- Batch 2 transition sheets ------------------------------------------
	for q_bm in ["meadow", "shaded", "wild", "flowered"]:
		var q_bpath: String = Lib.art("blend_" + q_bm, "spring")
		var q_bimg: Image = load(q_bpath).get_image()
		var q_r: Dictionary = _blend_sheet_report(q_bimg, sp["ground_" + q_bm])
		check(q_bpath.contains("/spring/") and q_bimg.get_size() == Vector2i(512, 128), "blend_%s: supplied spring sheet, 512 x 128" % q_bm)
		check(q_r["binary"], "blend_%s: only fully clear or fully solid pixels" % q_bm)
		check(q_r["order"], "blend_%s: shapes in corner-bit order (0 empty, 15 full, corners match bits TL 1 TR 2 BL 4 BR 8), all 4 variations" % q_bm)
		check(q_r["mids"], "blend_%s: inside and outside corners and diagonals meet their neighbours cleanly" % q_bm)
		check(q_r["stray"] == 0, "blend_%s: every shape meets every compatible neighbour exactly (%d stray pixels)" % [q_bm, q_r["stray"]])
		check(q_r["distinct"], "blend_%s: every shape's 4 variations differ" % q_bm)
		check(q_r["fill"], "blend_%s: the full shape matches the ground sheet, so whole and edge tiles join" % q_bm)

	# --- Batch 2 in the designed garden scene ---------------------------------
	var garden_map: Array = load("res://scripts/env_test.gd").GARDEN
	var gg = GL.new()
	gg.batch = "spring"
	add_child(gg)
	gg.build(garden_map)
	var gg_types := {}
	for gq_row in garden_map:
		for gq_ch in gq_row:
			gg_types[Lib.LEGEND[gq_ch]] = true
	check(gg_types.has("maintained") and gg_types.has("meadow") and gg_types.has("shaded") and gg_types.has("wild") and gg_types.has("flowered"),
		"the garden scene uses all five grass types")
	var gg_supplied := true
	for gq_gm in ["meadow", "shaded", "wild", "flowered"]:
		if not gg.supplied(gq_gm) or not gg.supplied_blend(gq_gm) or gg.textures.has("masked:" + gq_gm):
			gg_supplied = false
	check(gg_supplied, "meadow, shaded, wild and flowered use the supplied ground and transition sheets (no run-time edges)")
	# Full tiles use the supplied pixels exactly.
	var gm_layer: TileMapLayer = gg.layers["meadow"]
	var gm_full_ok := false
	for gq_c in gm_layer.get_used_cells():
		var gq_tp: String = gg.tile_set.get_source(gm_layer.get_cell_source_id(gq_c)).texture.resource_path
		if gq_tp.ends_with("spring/ground_meadow_spring.png"):
			gm_full_ok = true
			break
	check(gm_full_ok, "whole meadow tiles are drawn straight from the supplied sheet")
	# Edge tiles are drawn from the supplied transition sheet.
	var gm_edge_ok := false
	for gq_c in gm_layer.get_used_cells():
		var gq_tp: String = gg.tile_set.get_source(gm_layer.get_cell_source_id(gq_c)).texture.resource_path
		if gq_tp.ends_with("spring/blend_meadow_spring.png"):
			gm_edge_ok = true
			break
	check(gm_edge_ok, "meadow edge tiles are drawn from the supplied transition sheet")
	# Grass carries on under the paths and the grass types above it: where
	# meadow meets the track, the meadow layer covers the join.
	var gm_under := true
	for gq_gy in garden_map.size():
		for gq_gx in garden_map[0].length():
			if garden_map[gq_gy][gq_gx] == "d" and gq_gx > 0 and garden_map[gq_gy][gq_gx - 1] == "m":
				if gm_layer.get_cell_source_id(Vector2i(gq_gx, gq_gy)) < 0 and gm_layer.get_cell_source_id(Vector2i(gq_gx, gq_gy + 1)) < 0:
					gm_under = false
	check(gm_under, "meadow continues under the track's edge, so no strip of other grass shows between them")
	# No base tile repeats the variation to its left or above.
	var gb: TileMapLayer = gg.layers["maintained"]
	var gb_ok := true
	for gq_gy in garden_map.size():
		for gq_gx in garden_map[0].length():
			var gq_gv := gb.get_cell_atlas_coords(Vector2i(gq_gx, gq_gy)).x
			if (gq_gx > 0 and gb.get_cell_atlas_coords(Vector2i(gq_gx - 1, gq_gy)).x == gq_gv) or (gq_gy > 0 and gb.get_cell_atlas_coords(Vector2i(gq_gx, gq_gy - 1)).x == gq_gv):
				gb_ok = false
	check(gb_ok, "no grass tile repeats the variation beside or above it")
	check(gg.decor.get_child_count() < 40, "decorations stay light on the supplied grass (%d in the garden)" % gg.decor.get_child_count())
	check(gg.build_ms < 1000.0, "the garden ground builds quickly (%.0f ms)" % gg.build_ms)
	gg.queue_free()

	await _rock_checks()
	await _r2_checks()
	await _r3a_checks("r3a", false)
	await _r3a_checks("r3a3", true)

	print("SMOKE TEST ", "OK" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(failures)


func _color_step(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


## Supplied sheets with a known defect awaiting a corrected revision: their
## hard-line check is reported instead of failed. Remove an entry once the
## corrected art arrives.
const KNOWN_ART_DEFECTS := {}


## Thin lines: 1-pixel-wide runs of 16+ pixels at least 30 brightness levels
## darker or lighter than both neighbours, within any tile, across or down.
func _thin_lines(img: Image) -> int:
	var count := 0
	for v in img.get_width() / 32:
		for vertical in [true, false]:
			for k in range(1, 31):
				var best := 0
				var run := 0
				for t in 32:
					var x0: int = v * 32 + (k if vertical else t)
					var y0: int = t if vertical else k
					var here := img.get_pixel(x0, y0).get_luminance() * 255.0
					var a := img.get_pixel(x0 - 1, y0).get_luminance() * 255.0 if vertical else img.get_pixel(x0, y0 - 1).get_luminance() * 255.0
					var b := img.get_pixel(x0 + 1, y0).get_luminance() * 255.0 if vertical else img.get_pixel(x0, y0 + 1).get_luminance() * 255.0
					if (here < a - 30.0 and here < b - 30.0) or (here > a + 30.0 and here > b + 30.0):
						run += 1
						best = maxi(best, run)
					else:
						run = 0
				if best >= 16:
					count += 1
	return count


## Checks a 512 x 128 transition sheet against its ground sheet: binary alpha,
## shape order, side midpoints, neighbour agreement, distinct variations and
## the full shape matching the ground sheet.
func _blend_sheet_report(bimg: Image, gimg: Image) -> Dictionary:
	var rep := {"binary": true, "order": true, "mids": true, "stray": 0, "distinct": true, "fill": true}
	for m in 16:
		var datas := []
		for v in 4:
			var r := Rect2i(m * 32, v * 32, 32, 32)
			datas.append(bimg.get_region(r).get_data())
			var solid := 0
			for y in 32:
				for x in 32:
					var al := bimg.get_pixel(r.position.x + x, r.position.y + y).a
					if al > 0.0 and al < 1.0:
						rep["binary"] = false
					if al > 0.5:
						solid += 1
			if (m == 0 and solid != 0) or (m == 15 and solid != 1024) or (m > 0 and m < 15 and (solid == 0 or solid == 1024)):
				rep["order"] = false
			if m == 0:
				continue
			var bits := [m & 1, (m >> 1) & 1, (m >> 2) & 1, (m >> 3) & 1]
			var seen := [bimg.get_pixel(r.position.x, r.position.y).a > 0.5, bimg.get_pixel(r.position.x + 31, r.position.y).a > 0.5,
				bimg.get_pixel(r.position.x, r.position.y + 31).a > 0.5, bimg.get_pixel(r.position.x + 31, r.position.y + 31).a > 0.5]
			for k in 4:
				if bool(bits[k]) != seen[k]:
					rep["order"] = false
			for side in [[bits[0], bits[1], Vector2i(16, 0)], [bits[2], bits[3], Vector2i(16, 31)], [bits[0], bits[2], Vector2i(0, 16)], [bits[1], bits[3], Vector2i(31, 16)]]:
				if side[0] == side[1]:
					var p: Vector2i = r.position + side[2]
					if (bimg.get_pixel(p.x, p.y).a > 0.5) != (side[0] == 1):
						rep["mids"] = false
			if m == 15:
				for y in 32:
					for x in 32:
						var bc := bimg.get_pixel(r.position.x + x, r.position.y + y)
						var gc := gimg.get_pixel(v * 32 + x, y)
						if not Color(bc.r, bc.g, bc.b).is_equal_approx(Color(gc.r, gc.g, gc.b)):
							rep["fill"] = false
		if m > 0:
			for a in 4:
				for b in range(a + 1, 4):
					if datas[a] == datas[b]:
						rep["distinct"] = false
	for m in range(1, 16):
		for n in range(1, 16):
			for va in 4:
				for vb in 4:
					if ((m >> 1) & 1) == (n & 1) and ((m >> 3) & 1) == ((n >> 2) & 1):
						for k in 32:
							if (bimg.get_pixel(m * 32 + 31, va * 32 + k).a > 0.5) != (bimg.get_pixel(n * 32, vb * 32 + k).a > 0.5):
								rep["stray"] += 1
					if ((m >> 2) & 1) == (n & 1) and ((m >> 3) & 1) == ((n >> 1) & 1):
						for k in 32:
							if (bimg.get_pixel(m * 32 + k, va * 32 + 31).a > 0.5) != (bimg.get_pixel(n * 32 + k, vb * 32).a > 0.5):
								rep["stray"] += 1
	return rep


## The largest brightness difference (0-255) between a 3-pixel edge band of
## a ground sheet (left, right, top or bottom, over all variations) and the
## middle of its tiles.
func _edge_brightness_shift(img: Image) -> float:
	var sums := [0.0, 0.0, 0.0, 0.0]
	var core := 0.0
	for v in 4:
		for y in 32:
			for x in 32:
				var l := img.get_pixel(v * 32 + x, y).get_luminance() * 255.0
				if x < 3:
					sums[0] += l
				if x > 28:
					sums[1] += l
				if y < 3:
					sums[2] += l
				if y > 28:
					sums[3] += l
				if x >= 8 and x < 24 and y >= 8 and y < 24:
					core += l
	core /= 4.0 * 256.0
	var worst := 0.0
	for k in 4:
		worst = maxf(worst, absf(sums[k] / (4.0 * 96.0) - core))
	return worst


## Average colour change between neighbouring pixels inside `r`, across and down.
func _region_detail(img: Image, r: Rect2i) -> float:
	var across := 0.0
	var down := 0.0
	for y in r.size.y:
		for x in r.size.x - 1:
			across += _color_step(img.get_pixel(r.position.x + x, r.position.y + y), img.get_pixel(r.position.x + x + 1, r.position.y + y))
	for y in r.size.y - 1:
		for x in r.size.x:
			down += _color_step(img.get_pixel(r.position.x + x, r.position.y + y), img.get_pixel(r.position.x + x, r.position.y + y + 1))
	return (across / (r.size.y * (r.size.x - 1)) + down / ((r.size.y - 1) * r.size.x)) / 2.0


## Detail in the 8-pixel band across the join where variation `vb` follows
## variation `va`: sideways, or (horizontal = false) below it.
func _join_detail(img: Image, va: int, vb: int, horizontal: bool) -> float:
	var total := 0.0
	for k in 32:
		var line := []
		for t in 8:
			var src := va if t < 4 else vb
			var off := 28 + t if t < 4 else t - 4
			line.append(img.get_pixel(src * 32 + off, k) if horizontal else img.get_pixel(src * 32 + k, off))
		for t in 7:
			total += _color_step(line[t], line[t + 1])
	return total / (32.0 * 7.0)


## How alike two variations' interiors are (brightness correlation, -1..1).
func _interior_corr(img: Image, va: int, vb: int) -> float:
	var xs := []
	var ys := []
	for y in range(4, 28):
		for x in range(4, 28):
			xs.append(img.get_pixel(va * 32 + x, y).get_luminance())
			ys.append(img.get_pixel(vb * 32 + x, y).get_luminance())
	var mx := 0.0
	var my := 0.0
	for i in xs.size():
		mx += xs[i]
		my += ys[i]
	mx /= xs.size()
	my /= ys.size()
	var sxy := 0.0
	var sxx := 0.0
	var syy := 0.0
	for i in xs.size():
		sxy += (xs[i] - mx) * (ys[i] - my)
		sxx += (xs[i] - mx) * (xs[i] - mx)
		syy += (ys[i] - my) * (ys[i] - my)
	return sxy / sqrt(maxf(sxx * syy, 0.000001))


func _spawn_thief(main: Node, pos: Vector2, hp: int) -> Node:
	var thief = main.EnemyScript.new()
	thief.farm = main.farm
	thief.player = main.player
	thief.max_hp = hp
	thief.speed = 0.0
	thief.position = pos
	main.world.add_child(thief)
	return thief


## Picks the dialogue option with this label.
## Steps through a scene's "Next" pages, picks the first choice, and closes it.
func _finish_scene(box: Node) -> void:
	for i in 30:
		if not box.visible:
			return
		box.choose(0)
	box.close()


func _pick_option(main: Node, label: String) -> void:
	var box = main.hud.dialogue
	for i in box.options.size():
		if box.options[i]["label"] == label:
			box.choose(i)
			return
	print("no option ", label)


# --- ENV-002 natural rocks (R1 Revision 2) -----------------------------------

## Art limitations accepted at ENV-002 R1 approval: reported, not failed.
## (Every defect found during validation is fixed: pinholes, loose specks and
## the tuft-free fragments are strict checks now.)
const KNOWN_ROCK_DEFECTS := {
	"resampled": "accepted, non-blocking: rocks enlarged for size variety were resized with nearest-neighbour, which repeats an occasional pixel column and row; not visible at normal gameplay scale (approved at ENV-002 R1 acceptance; see docs/env002_r1_approved.md)",
}


## The PNG file as delivered (not the imported texture, whose importer may
## change the colour of fully transparent pixels).
func _rock_image(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img


## Transparent regions not connected to the image border (4-connected).
func _enclosed_holes(img: Image) -> int:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array = []
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or seen[p.y * w + p.x] or img.get_pixel(p.x, p.y).a > 0.0:
			continue
		seen[p.y * w + p.x] = 1
		stack.append_array([p + Vector2i.LEFT, p + Vector2i.RIGHT, p + Vector2i.UP, p + Vector2i.DOWN])
	var holes := 0
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a == 0.0 and not seen[y * w + x]:
				holes += 1
				# Flood this hole so it's counted once.
				var st: Array = [Vector2i(x, y)]
				while not st.is_empty():
					var q: Vector2i = st.pop_back()
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] or img.get_pixel(q.x, q.y).a > 0.0:
						continue
					seen[q.y * w + q.x] = 1
					st.append_array([q + Vector2i.LEFT, q + Vector2i.RIGHT, q + Vector2i.UP, q + Vector2i.DOWN])
	return holes


## Opaque pieces (8-connected): returns sizes, largest first.
func _pieces(img: Image) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var sizes := []
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a == 0.0 or seen[y * w + x]:
				continue
			var n := 0
			var st: Array = [Vector2i(x, y)]
			while not st.is_empty():
				var q: Vector2i = st.pop_back()
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] or img.get_pixel(q.x, q.y).a == 0.0:
					continue
				seen[q.y * w + q.x] = 1
				n += 1
				for d in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
					st.append(q + d)
			sizes.append(n)
	sizes.sort()
	sizes.reverse()
	return sizes


## Pixels in loose pieces (8-connected, any but the largest) that are mostly
## yellow-green vegetation colours.
func _loose_vegetation(img: Image) -> int:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var pieces: Array = []
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a == 0.0 or seen[y * w + x]:
				continue
			var px: Array = []
			var st: Array = [Vector2i(x, y)]
			while not st.is_empty():
				var q: Vector2i = st.pop_back()
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] or img.get_pixel(q.x, q.y).a == 0.0:
					continue
				seen[q.y * w + q.x] = 1
				px.append(q)
				for d in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
					st.append(q + d)
			pieces.append(px)
	pieces.sort_custom(func(a, b): return a.size() > b.size())
	var total := 0
	for i in range(1, pieces.size()):
		var veg := 0
		for q in pieces[i]:
			var c := img.get_pixel(q.x, q.y)
			if c.g8 > c.b8 + 60 and c.r8 > c.b8 + 30:
				veg += 1
		if veg * 2 >= pieces[i].size():
			total += pieces[i].size()
	return total


func _rock_checks() -> void:
	var Rocks = load("res://scripts/rock_library.gd")
	var dir: String = Rocks.DIR
	# Files: exactly as supplied.
	var rk_bad := []
	for f in Rocks.SUPPLIED_MD5:
		if FileAccess.get_md5(dir + f) != Rocks.SUPPLIED_MD5[f]:
			rk_bad.append(f)
	check(rk_bad.is_empty() and Rocks.SUPPLIED_MD5.size() == 104, "ENV-002 rocks: all 104 supplied files (45 sprites, 7 atlases, 45 shadows, 5 tuft-free, 2 manifests) byte-for-byte as delivered %s" % [rk_bad])
	var counts := {}
	for id in Rocks.ids():
		counts[Rocks.category(id)] = counts.get(Rocks.category(id), 0) + 1
	check(Rocks.ids().size() == 45 and counts == {"small": 8, "medium": 8, "large": 5, "boulder": 4, "mossy": 6, "cluster": 6, "debris": 8},
		"ENV-002 rocks: the manifest lists 45 sprites (small 8, medium 8, large 5, boulder 4, mossy 6, cluster 6, debris 8)")
	# Import: nearest filtering (project default), no mipmaps, lossless.
	var rk_imp := []
	for f in Rocks.SUPPLIED_MD5:
		if not f.ends_with(".png"):
			continue
		var cfg := ConfigFile.new()
		cfg.load(dir + f + ".import")
		if cfg.get_value("params", "mipmaps/generate", true) or cfg.get_value("params", "compress/mode", -1) != 0:
			rk_imp.append(f)
	check(rk_imp.is_empty() and ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter") == 0,
		"ENV-002 rocks: imported lossless with no mipmaps, drawn with nearest filtering %s" % [rk_imp])
	# Per sprite.
	var atlas_bad := []
	var alpha_bad := []
	var origin_bad := []
	var resampled := []
	var size_bad := []
	var holes_single := {}
	var holes_group := {}
	var strays := []
	var fp_bad := []
	var atlases := {}
	for id in Rocks.ids():
		var e: Dictionary = Rocks.entry(id)
		var img := _rock_image(dir + e["file"])
		var r: Array = e["rect"]
		var want: Vector2i = {"small": Vector2i(32, 32), "medium": Vector2i(32, 32), "debris": Vector2i(32, 32), "boulder": Vector2i(96, 96)}.get(Rocks.category(id), Vector2i(64, 64))
		if img.get_size() != want or Vector2i(r[2], r[3]) != want:
			size_bad.append(id)
		if not atlases.has(e["atlas"]):
			atlases[e["atlas"]] = _rock_image(dir + e["atlas"])
		var sub: Image = atlases[e["atlas"]].get_region(Rect2i(r[0], r[1], r[2], r[3]))
		if sub.get_data() != img.get_data():
			atlas_bad.append(id)
		var top := img.get_height()
		var bottom := -1
		var x0 := img.get_width()
		var x1 := -1
		var dup_cols := 0
		var cols := 0
		for y in img.get_height():
			for x in img.get_width():
				var a := img.get_pixel(x, y).a
				if a > 0.0 and a < 1.0:
					if not id in alpha_bad:
						alpha_bad.append(id)
				if a > 0.0:
					top = mini(top, y)
					bottom = maxi(bottom, y)
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
		for x in range(x0, x1):
			var same := true
			var any := false
			for y in range(top, bottom + 1):
				if img.get_pixel(x, y).a > 0.0:
					any = true
					if img.get_pixel(x, y) != img.get_pixel(x + 1, y):
						same = false
						break
			if any:
				cols += 1
				if same:
					dup_cols += 1
		if cols > 0 and float(dup_cols) / cols > 0.05:
			resampled.append(id)
		var o: Vector2 = Rocks.origin(id)
		if bottom != int(o.y) - 1 or absf((x0 + x1 + 1) / 2.0 - o.x) > 2.0:
			origin_bad.append("%s (base %d, origin %d)" % [id, bottom, o.y])
		var cat: String = Rocks.category(id)
		var nh := _enclosed_holes(img)
		if cat in ["small", "medium", "large", "boulder", "mossy"]:
			if nh > 0:
				holes_single[id] = nh
		elif nh > 0:
			holes_group[id] = nh
		var pcs := _pieces(img)
		for k in range(1, pcs.size()):
			if pcs[k] <= 3:
				strays.append(id)
				break
		# Footprint: rocks block with a base-line footprint inside the sprite; debris doesn't.
		var fp: Rect2 = Rocks.footprint(id)
		if Rocks.blocks(id) == (cat == "debris"):
			fp_bad.append(id + " (blocking)")
		elif cat != "debris" and (fp.end.y != 0.0 or fp.position.x + o.x < x0 or fp.end.x + o.x > x1 + 1 or fp.size.y < 6.0):
			fp_bad.append(id)
	check(size_bad.is_empty(), "ENV-002 rocks: sprite and manifest sizes are 32, 64 or 96 px squares by category %s" % [size_bad])
	check(atlas_bad.is_empty(), "ENV-002 rocks: every atlas rect is pixel-identical to its sprite file (45 of 45) %s" % [atlas_bad])
	check(alpha_bad.is_empty(), "ENV-002 rocks: only fully clear or fully opaque pixels (no partial alpha, no soft halos) %s" % [alpha_bad])
	check(origin_bad.is_empty(), "ENV-002 rocks: each origin sits 1 px below the lowest opaque row, centred on the rock (Y-sort at the base) %s" % [origin_bad])
	if KNOWN_ROCK_DEFECTS.has("resampled"):
		print("ACCEPTED ART LIMITATION rocks: over 5%% of pixel columns repeated (enlarged with nearest-neighbour) in %s (%s)" % [resampled, KNOWN_ROCK_DEFECTS["resampled"]])
	else:
		check(resampled.is_empty(), "ENV-002 rocks: no duplicated pixel columns from upscaling (native 1:1 pixel scale) %s" % [resampled])
	check(fp_bad.is_empty(), "ENV-002 rocks: all but debris block, each with a footprint on its base line and within its width %s" % [fp_bad])
	var hole_total := 0
	for k in holes_single:
		hole_total += holes_single[k]
	check(holes_single.is_empty(), "ENV-002 rocks: no transparent pinholes inside the 31 single rocks (%d holes) %s" % [hole_total, holes_single])
	print("INFO rocks: gaps enclosed inside clusters and debris (may be gaps between stones): %s" % [holes_group])
	check(strays.is_empty(), "ENV-002 rocks: no loose specks of 3 px or less in any of the 45 rocks %s" % [strays])
	# Contact shadows (shadow_manifest.json): one per rock, one flat dark
	# colour, 1-bit alpha, wider than the rock's base and straddling it.
	var sh_bad := []
	for id in Rocks.ids():
		var se: Dictionary = Rocks.shadow_entry(id)
		if se.is_empty():
			sh_bad.append(id + " (missing)")
			continue
		var simg := _rock_image(dir + se["file"])
		var colours := {}
		var partial := false
		for y in simg.get_height():
			for x in simg.get_width():
				var c := simg.get_pixel(x, y)
				if c.a > 0.0 and c.a < 1.0:
					partial = true
				if c.a > 0.0:
					colours[c.to_html(false)] = true
		var off: Vector2 = Rocks.shadow_offset(id)
		var base := _rock_image(dir + Rocks.entry(id)["file"])
		var bx0 := base.get_width()
		var bx1 := -1
		var by := -1
		for y in base.get_height():
			for x in base.get_width():
				if base.get_pixel(x, y).a > 0.0:
					by = y
		for x in base.get_width():
			if base.get_pixel(x, by).a > 0.0:
				bx0 = mini(bx0, x)
				bx1 = maxi(bx1, x)
		var o: Vector2 = Rocks.origin(id)
		var top := o.y + off.y
		var bottom := top + simg.get_height()
		if partial or colours.size() != 1 or top > o.y - 1 or bottom <= o.y or o.x + off.x > bx0 or o.x + off.x + simg.get_width() <= bx1:
			sh_bad.append(id)
	check(sh_bad.is_empty() and Rocks.ids().size() == 45,
		"ENV-002 rocks: every rock has a contact shadow: one flat colour, 1-bit alpha, straddling its base line and covering its base %s" % [sh_bad])
	# Tuft-free alternatives: the five tufted rocks, same size, no grass left,
	# no stone pixels added or recoloured.
	var tf_bad := []
	var tf_specks := {}
	for id in Rocks.TUFT_FREE:
		var a := _rock_image(dir + Rocks.entry(id)["file"])
		var t := _rock_image(dir + "tuft_free/%s.png" % id)
		if a.get_size() != t.get_size():
			tf_bad.append(id + " (size)")
			continue
		var grass := 0
		var changed := 0
		for y in t.get_height():
			for x in t.get_width():
				var c := t.get_pixel(x, y)
				if c.a == 0.0:
					continue
				if c.g8 > c.r8 + 30 and c.g8 > c.b8 + 30:
					grass += 1
				if c != a.get_pixel(x, y):
					changed += 1
		if grass > 0 or changed > 0:
			tf_bad.append("%s (%d grass, %d changed)" % [id, grass, changed])
		# Loose vegetation: any opaque piece apart from the stones themselves
		# that is mostly yellow-green.
		var loose := _loose_vegetation(t)
		if loose > 0:
			tf_specks[id] = loose
	check(tf_bad.is_empty() and Rocks.TUFT_FREE.size() == 5,
		"ENV-002 rocks: the 5 tuft-free alternatives match their rock's size, with all grass removed and no stone pixel added or recoloured %s" % [tf_bad])
	check(tf_specks.is_empty(), "ENV-002 rocks: the tuft-free alternatives have no loose yellow-green vegetation fragments %s" % [tf_specks])
	# Movement and Y-sort, in the validation scene, far from the farm.
	var rt: Node2D = load("res://scenes/rock_test.tscn").instantiate()
	rt.set_meta("checks_only", true)
	add_child(rt)
	var results: Dictionary = await rt.run_checks(Vector2(-40000, -40000))
	for cat in results:
		for what in results[cat]:
			var failed: Array = results[cat][what]
			check(failed.is_empty(), "ENV-002 rocks, %s (%d): %s %s" % [cat, Rocks.ids(cat).size(), what, failed])
	rt.queue_free()


# --- ENV-002 R2 destructible rocks and mineral deposits (staging) -----------

## Art defects in the R2 staging atlases: reported, not failed, until
## corrected art arrives (see docs/env002_r2_destructible.md). Delete an entry
## to make its check strict.
const KNOWN_R2_DEFECTS := {
	"holes": "R2 staging: enclosed transparency holes in 26 regions (deposits, effects and drops)",
	"specks": "R2 staging: loose specks of 4 px or less in 13 regions",
	"normalized": "R2 staging: every region's art is stretched to 58 px wide (x 3..60), so categories and states don't keep their relative sizes; display scale per category is set in mineral_data.gd",
}


func _r2_checks() -> void:
	var Lib = load("res://scripts/destructible_library.gd")
	var Data = load("res://scripts/mineral_data.gd")
	var dir: String = Lib.DIR
	# Files exactly as supplied.
	var bad := []
	for f in Lib.SUPPLIED_MD5:
		if FileAccess.get_md5(dir + f) != Lib.SUPPLIED_MD5[f]:
			bad.append(f)
	check(bad.is_empty() and Lib.SUPPLIED_MD5.size() == 8, "ENV-002 R2: the 7 atlases and manifest are byte-for-byte as delivered %s" % [bad])
	var imp_bad := []
	for f in Lib.SUPPLIED_MD5:
		if f.ends_with(".png"):
			var cfg := ConfigFile.new()
			cfg.load(dir + f + ".import")
			if cfg.get_value("params", "mipmaps/generate", true) or cfg.get_value("params", "compress/mode", -1) != 0:
				imp_bad.append(f)
	check(imp_bad.is_empty(), "ENV-002 R2: atlases imported lossless with no mipmaps (drawn with nearest filtering) %s" % [imp_bad])
	# Manifest: counts, 64 px cells on the grid, inside the atlas, origins.
	var m: Dictionary = Lib.manifest()
	var counts := {}
	var grid_bad := []
	var alpha_bad := []
	var holes := {}
	var specks := {}
	var widths := {}
	for atlas in m:
		var img := Image.load_from_file(ProjectSettings.globalize_path(Lib.atlas_path(atlas)))
		img.convert(Image.FORMAT_RGBA8)
		counts[atlas] = m[atlas]["entries"].size()
		for e in m[atlas]["entries"]:
			var r: Array = e["rect"]
			if r[2] != 64 or r[3] != 64 or int(r[0]) % 64 != 0 or int(r[1]) % 64 != 0 or r[0] + r[2] > img.get_width() or r[1] + r[3] > img.get_height() or int(e["origin"][0]) != 32 or int(e["origin"][1]) != 60:
				grid_bad.append(e["id"])
				continue
			var sub := img.get_region(Rect2i(r[0], r[1], r[2], r[3]))
			for y in 64:
				for x in 64:
					var a := sub.get_pixel(x, y).a
					if a > 0.0 and a < 1.0 and not e["id"] in alpha_bad:
						alpha_bad.append(e["id"])
			var nh := _enclosed_holes(sub)
			if nh > 0:
				holes["%s/%s" % [atlas, e["id"]]] = nh
			var pcs := _pieces(sub)
			for k in range(1, pcs.size()):
				if pcs[k] <= 4:
					specks["%s/%s" % [atlas, e["id"]]] = true
					break
			widths[sub.get_used_rect().size.x] = true
	check(counts == {"rocks_small_medium": 30, "rocks_large_boulders": 20, "rocks_moss_clusters": 35, "ores_metals": 30, "ores_gems": 30, "effects": 21, "drops": 24},
		"ENV-002 R2: the manifest lists 190 regions in 7 atlases (rocks 30 + 20 + 35, ores 30 + 30, effects 21, drops 24) %s" % [counts])
	check(grid_bad.is_empty(), "ENV-002 R2: every region is a 64 x 64 cell on the atlas grid, inside the atlas, anchored at (32, 60) %s" % [grid_bad])
	check(alpha_bad.is_empty(), "ENV-002 R2: only fully clear or fully opaque pixels (real transparency, no checkerboard or soft edges) %s" % [alpha_bad])
	print("KNOWN ART DEFECT R2: enclosed transparency holes in %d regions: %s (%s)" % [holes.size(), holes, KNOWN_R2_DEFECTS["holes"]])
	print("KNOWN ART DEFECT R2: loose specks in %d regions: %s (%s)" % [specks.size(), specks.keys(), KNOWN_R2_DEFECTS["specks"]])
	print("KNOWN ART DEFECT R2: visible widths of all 190 regions: %s (%s)" % [widths.keys(), KNOWN_R2_DEFECTS["normalized"]])
	# Families: five states each; three seven-frame effects; every mineral.
	var fams: Array = Lib.families()
	var state_bad := []
	for f in fams:
		for st in 5:
			if Lib.region(Lib.frame_key(f, st)).is_empty():
				state_bad.append("%s_%02d" % [f, st + 1])
	check(fams.size() == 29 and state_bad.is_empty(), "ENV-002 R2: 29 families (17 rocks, 12 minerals), each with all five states %s" % [state_bad])
	var minerals_missing := []
	for mn in ["copper", "tin", "iron", "silver", "gold", "platinum", "mythril", "crystal", "ruby", "sapphire", "emerald", "obsidian"]:
		if not mn in fams or not Data.MINERALS.has(mn):
			minerals_missing.append(mn)
	check(minerals_missing.is_empty(), "ENV-002 R2: all 12 minerals have a deposit and data (copper to obsidian) %s" % [minerals_missing])
	check(Lib.effect_frames("spark").size() == 7 and Lib.effect_frames("dust").size() == 7 and Lib.effect_frames("fragments").size() == 7,
		"ENV-002 R2: spark, dust and fragment effects have 7 frames each")
	var no_icon := []
	for mn in Data.MINERALS:
		if Lib.item_icon(mn) == null:
			no_icon.append(mn)
	print("MISSING ART R2: no drop icon supplied for %s; no contact shadows; no sound effects" % [no_icon])
	# The playable farm has no deposits.
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(not main_src.contains("deposit") and get_tree().get_nodes_in_group("deposits").is_empty(),
		"ENV-002 R2: nothing is placed on the playable farm (main.gd makes no deposit field)")

	# Behaviour, with a field far from the farm.
	var FieldScript = load("res://scripts/deposit_field.gd")
	var holder := Node2D.new()
	holder.position = Vector2(-60000, -60000)
	add_child(holder)
	var field: Node2D = FieldScript.new()
	field.notify = false
	holder.add_child(field)
	var stone0 := Game.stone
	var minerals0: Dictionary = Game.minerals.duplicate()
	var seq_bad := []
	var drop_bad := []
	var block_bad := []
	for f in fams:
		var rock: Node = field.add(f, Vector2(0, 0))
		var seen := [rock.state]
		var got := 0
		var collected := [0]
		var cb := func(_r, _d): collected[0] += 1
		field.collected.connect(cb)
		var stone_before := Game.stone
		var min_before := int(Game.minerals.get(f, 0))
		var res: Dictionary = {}
		var guard := 0
		while not rock.broken and guard < 100:
			res = field.strike(rock, int(Data.family_info(f)["tool_level"]))
			if not rock.broken:
				seen.append(rock.state)
			guard += 1
		seen.append(rock.state)
		rock.breaking_time = 0.0
		rock._refresh()
		seen.append(rock.state)
		# States only move forward, end in breaking then rubble, and show the
		# atlas frame for the state.
		var ok: bool = seen[0] == 0 and seen[-2] == 3 and seen[-1] == 4 and rock.sprite.texture == Lib.frame(f, 4)
		for i in range(1, seen.size()):
			if seen[i] < seen[i - 1]:
				ok = false
		# Anything taking three or more blows shows both crack states.
		if guard >= 3 and not (1 in seen and 2 in seen):
			ok = false
		if not ok:
			seq_bad.append("%s %s" % [f, seen])
		# Mining it again gives nothing more.
		for i in 3:
			field.strike(rock, 2)
		var gained_stone := Game.stone - stone_before
		var gained_min := int(Game.minerals.get(f, 0)) - min_before
		var want: Dictionary = res.get("drops", {})
		if collected[0] != 1 or gained_stone != int(want.get("stone", 0)) or (Data.MINERALS.has(f) and gained_min != int(want.get(f, 0))) or gained_stone + gained_min <= 0:
			drop_bad.append("%s (collected %d, stone %d, %s %d, rolled %s)" % [f, collected[0], gained_stone, f, gained_min, want])
		field.collected.disconnect(cb)
	# Collision switches off at the end of the frame it breaks in.
	await get_tree().process_frame
	for rk in field.deposits.values():
		if rk.collision_layer != 0 or not rk.shape.disabled:
			block_bad.append(rk.family)
	check(seq_bad.is_empty(), "ENV-002 R2: mining with the weakest mallet that works moves every family through intact, cracked and heavily cracked (when it takes 3+ blows), breaking, then rubble, never backwards %s" % [seq_bad])
	check(drop_bad.is_empty(), "ENV-002 R2: each deposit's drops reach the inventory exactly once; striking the rubble again gives nothing %s" % [drop_bad])
	check(block_bad.is_empty(), "ENV-002 R2: a broken deposit stops blocking (collision off) %s" % [block_bad])
	# Tool levels: too weak a mallet clangs off without damage.
	var gold_rock: Node = field.add("platinum", Vector2(200, 0))
	var r1: Dictionary = field.strike(gold_rock, 0)
	check(r1["result"] == "clang" and gold_rock.damage == 0 and gold_rock.last_sound == "clang",
		"ENV-002 R2: a deposit needing a better mallet (platinum: gold) clangs off a basic one, with no damage")
	var r2: Dictionary = field.strike(gold_rock, 2)
	check(r2["result"] == "hit" and gold_rock.damage == Game.TOOL_POWER[2], "ENV-002 R2: a gold mallet damages it by the gold mallet's power (%d)" % Game.TOOL_POWER[2])
	# Reach and facing.
	var target: Node = field.add("boulder_a", Vector2(400, 0))
	var tfp: Rect2 = target.footprint()
	var body_left: Vector2 = target.global_position + Vector2(tfp.position.x - 14, tfp.get_center().y - 4)
	check(field.target_in_reach(body_left, Vector2.RIGHT) == target, "ENV-002 R2: a swing reaches a deposit just in front of the farmer")
	check(field.target_in_reach(body_left, Vector2.LEFT) == null, "ENV-002 R2: facing away from it, the swing misses")
	check(field.target_in_reach(body_left - Vector2(30, 0), Vector2.RIGHT) == null, "ENV-002 R2: out of reach (30 px further), the swing misses")
	# Save and reload: damaged and broken states survive, through the same
	# text form a save file uses.
	field.strike(target, 1)
	var saved: Dictionary = str_to_var(var_to_str(field.capture()))
	var field2: Node2D = FieldScript.new()
	field2.notify = false
	holder.add_child(field2)
	for k in field.deposits:
		var orig: Node = field.deposits[k]
		field2.add(orig.family, orig.position, k)
	field2.restore(saved)
	await get_tree().physics_frame
	var load_bad := []
	for k in field.deposits:
		var a: Node = field.deposits[k]
		var b: Node = field2.deposits[k]
		if a.damage != b.damage or a.broken != b.broken or a.state != b.state or (b.broken and not b.shape.disabled) or a.respawn_left != b.respawn_left:
			load_bad.append(k)
	check(load_bad.is_empty() and saved.size() >= fams.size(), "ENV-002 R2: after saving and loading, every damaged and broken deposit is as it was (%d saved) %s" % [saved.size(), load_bad])
	var again := 0
	for k in field2.deposits:
		if field2.deposits[k].broken:
			again += 1 if field2.strike(field2.deposits[k], 2)["result"] != "none" else 0
	check(again == 0, "ENV-002 R2: a deposit broken before saving can't be mined again after loading (no duplicate drops)")
	# Respawn: rubble grows back after its days, if its category says so.
	var small: Node = field2.deposits.values().filter(func(d): return d.family == "small_a")[0]
	var days: int = Data.CATEGORIES["small"]["respawn_days"]
	for i in days - 1:
		field2.advance_day()
	var still: bool = small.broken
	field2.advance_day()
	await get_tree().physics_frame
	check(still and not small.broken and small.state == 0 and not small.shape.disabled,
		"ENV-002 R2: a small rock's rubble grows back into a full rock after %d days (configurable)" % days)
	var ore: Node = field2.deposits.values().filter(func(d): return d.family == "gold")[0]
	for i in 30:
		field2.advance_day()
	check(ore.broken, "ENV-002 R2: mined-out ore deposits don't grow back (respawn 0)")
	# Inventory: minerals show on the Items page, and are saved.
	check(int(Game.minerals.get("gold", 0)) > 0, "ENV-002 R2: mining a gold deposit put gold ore in the inventory (%d)" % int(Game.minerals.get("gold", 0)))
	var inv: Control = load("res://scripts/inventory_screen.gd").new()
	add_child(inv)
	var items: Array = inv._entries_for("items")
	inv.queue_free()
	var shown := items.filter(func(e): return e["id"] == "gold")
	check(not shown.is_empty() and shown[0]["name"] == "Gold Ore" and shown[0]["icon"] != null,
		"ENV-002 R2: mined minerals appear on the inventory's Items page with their name and icon")
	check(Game.export_state().has("minerals") and Game.export_state()["minerals"].get("gold", 0) == Game.minerals["gold"],
		"ENV-002 R2: the mineral counts are part of the saved game")
	# Impact timing with the real player: no damage at the swing's start, one
	# blow at the impact frame, and only one per swing.
	var PlayerScript = load("res://scripts/player.gd")
	var p: CharacterBody2D = PlayerScript.new()
	p.frozen = true
	p.deposits = field2
	var hit_rock: Node = field2.add("large_a", Vector2(800, 0))
	var hfp: Rect2 = hit_rock.footprint()
	p.position = hit_rock.position + Vector2(hfp.position.x - 14, hfp.get_center().y - 4)
	p.facing = Vector2.RIGHT
	holder.add_child(p)
	await get_tree().physics_frame
	p.smash()
	var at_start: int = hit_rock.damage
	var delay: float = p.impact_delay()
	var t0 := Time.get_ticks_msec()
	var impact_frame := ""
	var impact_t := -1.0
	while Time.get_ticks_msec() - t0 < 1000:
		await get_tree().physics_frame
		if hit_rock.damage > 0 and impact_t < 0.0:
			impact_t = 1.0 - p.swing_time / p.swing_total
			impact_frame = p.anim_frame
	check(at_start == 0 and hit_rock.damage == Game.TOOL_POWER[Game.tool_level("mallet")] and impact_frame == "hammer_1" and impact_t >= 0.45,
		"ENV-002 R2: the blow lands on the mallet's impact frame (%s, %.0f%% through the %.2f s swing; scheduled at %.2f s), once per swing" % [impact_frame, impact_t * 100.0, p.swing_total, delay])
	holder.queue_free()
	Game.stone = stone0
	Game.minerals.clear()
	Game.minerals.merge(minerals0)
	# Collision and Y-sort for every family (the test scene's walks).
	var rt: Node2D = load("res://scenes/env002_test.tscn").instantiate()
	rt.set_meta("checks_only", true)
	add_child(rt)
	var results: Dictionary = await rt.run_r2_checks(Vector2(-70000, -70000))
	for what in results:
		check(results[what].is_empty(), "ENV-002 R2, all %d families: %s %s" % [fams.size(), what, results[what]])
	rt.queue_free()


# --- ENV-002 R3-A destruction stages for 17 R1 rocks (validation) ------------

## Art defects in R3-A: reported, not failed, until corrected art arrives
## (see docs/env002_r3a_destruction.md). Delete an entry to make it strict.
const KNOWN_R3A_DEFECTS := {
	"breaking_cut": "R3-A: every breaking frame is split by a straight, fully clear 3-row band across the whole rock",
	"breaking_sinks": "R3-A: in every breaking frame the lower part drops up to 2 px below the base line",
	"specks": "R3-A: loose specks in cluster_04's breaking frame",
	"rubble_base": "R3-A: large_02's rubble ends 1 px above the base line",
	"rubble_floating": "R3-A: rubble pieces whose lowest pixel is 7 px or more above the base",
	"pinholes": "R3-A: single see-through pixels in the breaking frames",
	"cracks_faint": "R3-A: cracks too light to read at gameplay size",
}


## Validates one destruction candidate. R3-A (strict = false) reports its
## known art defects; R3-A3 (strict = true) fails on any of them. (R3-A2 was
## checked strictly the same way; it is superseded by R3-A3.)
func _r3a_checks(set_name := "r3a", strict := false) -> void:
	var L = load("res://scripts/r3a_library.gd")
	var R1 = load("res://scripts/rock_library.gd")
	L.use(set_name)
	var tag: String = "ENV-002 " + set_name.to_upper().replace("R3A", "R3-A")
	var md5: Dictionary = L.supplied_md5()
	var bad := []
	for f in md5:
		if FileAccess.get_md5(L.dir() + f) != md5[f]:
			bad.append(f)
	if set_name == "r3a3":
		# R3-A3 is made here from R3-A2: it must differ only at the 23 pixels
		# its cleanup log lists (22 pinhole pixels filled, 1 speck cleared).
		var diff_bad := _r3a3_pixel_diff(L)
		check(bad.is_empty() and md5.size() == 18 and diff_bad.is_empty(),
			"%s: the 17 sheets and the manifest match their checksums, and differ from R3-A2 only at the 23 logged cleanup pixels %s %s" % [tag, bad, diff_bad])
	else:
		check(bad.is_empty() and md5.size() == 18, "%s: the 17 sheets and the manifest are byte-for-byte as delivered %s" % [tag, bad])
	var imp_bad := []
	for id in L.ids():
		var cfg := ConfigFile.new()
		cfg.load(L.sheet_path(id) + ".import")
		if cfg.get_value("params", "mipmaps/generate", true) or cfg.get_value("params", "compress/mode", -1) != 0:
			imp_bad.append(id)
	check(imp_bad.is_empty(), "%s: sheets imported lossless with no mipmaps (drawn with nearest filtering) %s" % [tag, imp_bad])
	var r1_bad := []
	var man_bad := []
	var alpha_bad := []
	var same_sil := []
	var crack_none := []
	var crack_order := []
	var crack_faint := []
	var holes_new := []
	var pinholes := []
	var specks := []
	var rubble_big := []
	var rubble_base := []
	var floating := []
	var cut := []
	var sinks := []
	for e in L.manifest():
		var id: String = e["id"]
		if L.STATES != e["states"] or e["rects"].size() != 5 or int(e["origin"][0]) != 56 or int(e["origin"][1]) != 104 or not R1.ids().has(id):
			man_bad.append(id)
			continue
		var single := not (id.begins_with("cluster") or id.begins_with("debris"))
		var cells := []
		for st in 5:
			var r: Array = e["rects"][st]
			if r[2] != 112 or r[3] != 112 or int(r[0]) != st * 112 or r[1] != 0:
				man_bad.append("%s:%d" % [id, st])
			cells.append(L.frame_image(id, st))
		for st in 5:
			var c: Image = cells[st]
			if c.get_size() != Vector2i(112, 112):
				man_bad.append("%s:%d size" % [id, st])
			for y in 112:
				for x in 112:
					var a := c.get_pixel(x, y).a
					if a > 0.0 and a < 1.0 and not id in alpha_bad:
						alpha_bad.append(id)
		# Intact = the approved R1 sprite, pixel for pixel, at the shared origin.
		var r1img := Image.load_from_file(ProjectSettings.globalize_path(R1.DIR + R1.entry(id)["file"]))
		r1img.convert(Image.FORMAT_RGBA8)
		var o1: Vector2 = R1.origin(id)
		var canvas := Image.create(112, 112, false, Image.FORMAT_RGBA8)
		canvas.blit_rect(r1img, Rect2i(Vector2i.ZERO, r1img.get_size()), Vector2i(56 - int(o1.x), 104 - int(o1.y)))
		if canvas.get_data() != cells[0].get_data():
			r1_bad.append(id)
		# Cracked and heavily cracked keep the intact outline and only recolour
		# pixels; the heavy stage has more cracks, and cracks are dark enough
		# to read: on average at least 70 of 255 levels darker than the stone.
		var used0: Rect2i = cells[0].get_used_rect()
		var d := [0, 0, 0]
		var drop := [0.0, 0.0, 0.0]
		for y in 112:
			for x in 112:
				var p0: Color = cells[0].get_pixel(x, y)
				for st in [1, 2]:
					var p: Color = cells[st].get_pixel(x, y)
					if (p.a > 0.0) != (p0.a > 0.0):
						if not id in same_sil:
							same_sil.append(id)
					elif p != p0:
						d[st] += 1
						drop[st] += (p0.get_luminance() - p.get_luminance()) * 255.0
		if d[1] == 0 or d[2] == 0:
			crack_none.append(id)
		elif drop[1] / d[1] < 70.0 or drop[2] / d[2] < 70.0:
			crack_faint.append("%s (%.0f, %.0f)" % [id, drop[1] / d[1], drop[2] / d[2]])
		if d[2] <= d[1]:
			crack_order.append(id)
		# Holes and specks.
		var h0 := _enclosed_holes(cells[0])
		for st in range(1, 5):
			if _enclosed_holes(cells[st]) > h0 and st < 3:
				holes_new.append("%s:%s" % [id, L.STATES[st]])
			var pcs := _pieces(cells[st])
			for k in range(1, pcs.size()):
				if pcs[k] <= 4:
					specks.append("%s:%s" % [id, L.STATES[st]])
					break
			# Single rocks have no pinholes in R1; clusters and debris have
			# natural gaps between their stones, as R1 allows.
			if single:
				var ph := _small_holes(cells[st], 2)
				if not ph.is_empty():
					pinholes.append("%s:%s %s" % [id, L.STATES[st], ph])
		# Rubble: smaller than the rock, inside its width, resting on the base,
		# with no piece standing clear of it.
		var ur: Rect2i = cells[4].get_used_rect()
		var n0 := 0
		var n4 := 0
		for y in 112:
			for x in 112:
				n0 += 1 if cells[0].get_pixel(x, y).a > 0.0 else 0
				n4 += 1 if cells[4].get_pixel(x, y).a > 0.0 else 0
		if n4 >= n0 or ur.position.x < used0.position.x - 2 or ur.end.x > used0.end.x + 2:
			rubble_big.append(id)
		if ur.end.y != used0.end.y:
			rubble_base.append("%s (rubble ends row %d, rock %d)" % [id, ur.end.y - 1, used0.end.y - 1])
		for b in _piece_bottoms(cells[4]):
			if b <= used0.end.y - 7:
				floating.append(id)
				break
		# Nothing below the base line in any stage.
		for st in 5:
			var u: Rect2i = cells[st].get_used_rect()
			if u.end.y > used0.end.y:
				sinks.append("%s:%s +%d px" % [id, L.STATES[st], u.end.y - used0.end.y])
		# No straight clear band through the breaking frame.
		for y in range(used0.position.y, used0.end.y):
			var row0 := 0
			var rowb := 0
			for x in 112:
				row0 += 1 if cells[0].get_pixel(x, y).a > 0.0 else 0
				rowb += 1 if cells[3].get_pixel(x, y).a > 0.0 else 0
			if row0 > 4 and rowb == 0:
				cut.append(id)
				break
	check(man_bad.is_empty() and L.ids().size() == 17, "%s: 17 R1 rocks, each with five 112 x 112 stages in order (intact, cracked, heavily cracked, breaking, rubble) and the common origin (56, 104) %s" % [tag, man_bad])
	check(alpha_bad.is_empty(), "%s: only fully clear or fully opaque pixels in every stage %s" % [tag, alpha_bad])
	check(r1_bad.is_empty(), "%s: every intact stage is the approved R1 sprite pixel for pixel, at the same base and scale %s" % [tag, r1_bad])
	check(same_sil.is_empty(), "%s: cracked and heavily cracked keep the intact outline exactly (same position, no shift) %s" % [tag, same_sil])
	check(crack_none.is_empty() and crack_order.is_empty(), "%s: cracks grow from cracked to heavily cracked on every rock %s %s" % [tag, crack_none, crack_order])
	check(holes_new.is_empty(), "%s: the crack stages add no transparency holes %s" % [tag, holes_new])
	check(rubble_big.is_empty(), "%s: rubble is smaller than the rock and stays within its width %s" % [tag, rubble_big])
	# The art-defect checks: strict for R3-A2, reported for R3-A.
	var art := [
		[cut.is_empty(), "no straight clear band through any breaking frame %s" % [cut], "breaking_cut"],
		[sinks.is_empty(), "nothing below the base line (row 103) in any stage %s" % [sinks], "breaking_sinks"],
		[rubble_base.is_empty(), "rubble rests on the base line %s" % [rubble_base], "rubble_base"],
		[floating.is_empty(), "no rubble piece stands clear of the base %s" % [floating], "rubble_floating"],
		[specks.is_empty(), "no loose specks of 4 px or less in any stage %s" % [specks], "specks"],
		[pinholes.is_empty(), "no pinholes (2 px or less) in any stage of a single rock %s" % [pinholes], "pinholes"],
		[crack_faint.is_empty(), "cracks are dark enough to read at gameplay size (at least 70 of 255 levels darker on average) %s" % [crack_faint], "cracks_faint"],
	]
	for a in art:
		if strict:
			check(a[0], "%s (strict): %s" % [tag, a[1]])
		elif not a[0]:
			print("KNOWN ART DEFECT %s: %s (%s)" % [tag, a[1], KNOWN_R3A_DEFECTS.get(a[2], "not listed")])
	# Nothing outside the validation scene uses either set.
	var users := []
	for f in ["res://scripts/main.gd", "res://scripts/rock_library.gd", "res://scripts/destructible_rock.gd", "res://scripts/deposit_field.gd",
			"res://scripts/player.gd", "res://scripts/quarry.gd", "res://scripts/rock.gd", "res://scripts/save_system.gd"]:
		if FileAccess.get_file_as_string(f).contains("r3a"):
			users.append(f)
	# The farm's rocks (rock.gd, quarry.gd) use R3-A3, by name; nothing else does.
	var farm_set := FileAccess.get_file_as_string("res://scripts/rock.gd").contains('ART_SET := "r3a3"')
	if set_name == "r3a3":
		check(farm_set and users == ["res://scripts/quarry.gd", "res://scripts/rock.gd"],
			"%s: the farm's rocks draw this set; the R1 library, R2 deposits and main game scripts don't use it %s" % [tag, users])
	else:
		check(farm_set, "%s: archived only: the farm draws R3-A3, not this set" % tag)
	# Shadows: R1's for every stage; rubble's shrunk and faded, still centred.
	var sh0: Sprite2D = L.make_shadow("boulder_02", Vector2(100, 100), 0)
	var sh4: Sprite2D = L.make_shadow("boulder_02", Vector2(100, 100), 4)
	var c0: Vector2 = sh0.position + sh0.texture.get_size() / 2.0
	var c4: Vector2 = sh4.position + sh4.texture.get_size() * sh4.scale / 2.0
	check(sh0.texture == R1.shadow_texture("boulder_02") and sh0.scale == Vector2.ONE and sh4.scale.x < 1.0 and sh4.modulate.a < 1.0 and c0.distance_to(c4) < 0.01,
		"%s: every stage uses the approved R1 contact shadow; rubble's is shrunk and faded about the same centre" % tag)
	sh0.free()
	sh4.free()
	# Collision and Y-sort, every rock in every stage.
	var rt: Node2D = load("res://scenes/r3a_test.tscn").instantiate()
	rt.set_meta("checks_only", true)
	add_child(rt)
	var results: Dictionary = await rt.run_r3a_checks(Vector2(-80000, -80000))
	for what in results:
		check(results[what].is_empty(), "%s, all rocks and stages: %s %s" % [tag, what, results[what]])
	rt.queue_free()


## Compares every R3-A3 pixel with R3-A2; returns anything that differs other
## than exactly the pixels in cleanup_r3a3.json (or a logged pixel unchanged).
func _r3a3_pixel_diff(L) -> Array:
	var log: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(L.dir() + "cleanup_r3a3.json"))
	var expected := {}
	for c in log["changed_pixels"]:
		expected["%s:%d,%d" % [c["id"], int(c["x"]) + 3 * 112, int(c["y"])]] = c
	var problems := []
	var found := 0
	var src_dir: String = L.SETS["r3a2"]["dir"]
	for id in L.ids():
		var a := Image.load_from_file(ProjectSettings.globalize_path(src_dir + "sheets/" + id + ".png"))
		var b := Image.load_from_file(ProjectSettings.globalize_path(L.sheet_path(id)))
		a.convert(Image.FORMAT_RGBA8)
		b.convert(Image.FORMAT_RGBA8)
		if a.get_size() != b.get_size():
			problems.append("%s size" % id)
			continue
		for y in a.get_height():
			for x in a.get_width():
				if a.get_pixel(x, y) != b.get_pixel(x, y):
					var k := "%s:%d,%d" % [id, x, y]
					if expected.has(k):
						found += 1
					else:
						problems.append(k)
	if found != 23 or expected.size() != 23:
		problems.append("%d of %d logged pixels changed" % [found, expected.size()])
	return problems


## One mallet swing, waiting for it to land on the swing's impact frame.
func _mallet_blow(p: Node) -> void:
	p.smash()
	for i in 120:
		if p.pending_strike == null:
			return
		await get_tree().physics_frame


## Takes every rock off the farm and puts a fresh one on every spot.
func _reset_quarry(quarry: Node) -> void:
	for r in quarry.rocks.values() + quarry.rubble.values():
		r.collision_layer = 0
		r.queue_free()
	quarry.rocks.clear()
	quarry.rubble.clear()
	await get_tree().process_frame
	for i in quarry.spots.size():
		quarry._spawn(i)
	await get_tree().physics_frame


## Whether anything on physics layer `mask` is at `pos`.
func _solid_at(pos: Vector2, mask: int) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = pos
	q.collision_mask = mask
	return not get_viewport().world_2d.direct_space_state.intersect_point(q, 1).is_empty()


## ENV-002 R3-A3 in the playable farm: all 17 rocks placed, drawn, mined with
## the mallet through all five stages, and cleared.
func _farm_rock_checks(main: Node) -> void:
	var R3A := preload("res://scripts/r3a_library.gd")
	var R1 := preload("res://scripts/rock_library.gd")
	var tag := "ENV-002 R3-A3 on the farm"
	var quarry = main.quarry
	var player = main.player
	var farm = main.farm
	await _reset_quarry(quarry)
	var seen := {}
	for r in quarry.rocks.values():
		seen[r.variant] = true
	check(seen.size() == 17 and quarry.rocks.size() == quarry.spots.size(),
		"%s: every rock spot has a rock, and all 17 approved rocks are on the farm (%d kinds, %d rocks)" % [tag, seen.size(), quarry.rocks.size()])
	var bad := []
	for i in quarry.rocks:
		var r = quarry.rocks[i]
		var tex: AtlasTexture = r.sprite.texture
		var ok: bool = tex.atlas.resource_path == R3A.sheet_path(r.variant, "r3a3") and tex.region == R3A.frame(r.variant, 0, "r3a3").region
		ok = ok and r.sprite.offset == -Vector2(56, 104) and not r.sprite.centered and r.position == quarry.spots[i]
		ok = ok and r.get_parent() == main.world and r.shadow != null and r.shadow.get_parent() == main.rock_shadows
		ok = ok and r.shadow.texture == R1.shadow_texture(r.variant) and r.shadow.position == quarry.spots[i] + R1.shadow_offset(r.variant)
		if r.blocks():
			ok = ok and r.collision_layer == R1.SOLID_LAYER and r.shape.position == R1.footprint(r.variant).get_center()
			ok = ok and _solid_at(r.world_rect().get_center(), 1)
		else:
			ok = ok and r.collision_layer == 0 and r.variant == "debris_04"
		ok = ok and farm.till_problem(Vector2i(quarry.spots[i] / 32.0)) != ""
		if not ok:
			bad.append("%d:%s" % [i, r.variant])
	check(bad.is_empty() and main.world.y_sort_enabled and main.rock_shadows.get_index() < main.world.get_index(),
		"%s: each rock draws its intact R3-A3 frame at the R1 origin (56, 104) on its spot, Y-sorted in the world over its R1 contact shadow, blocks with its R1 footprint (debris_04 doesn't), and can't be tilled %s" % [tag, bad])
	var blocking_cells := 0
	for r in quarry.rocks.values():
		if r.blocks():
			blocking_cells += quarry.cells_of(r.world_rect()).size()
	check(quarry.obstacle_cells().size() == blocking_cells and blocking_cells >= 20,
		"%s: raiders path around every tile a rock's footprint covers (%d tiles)" % [tag, blocking_cells])

	# Mine every rock with the basic mallet, from below.
	Game.tool_levels["mallet"] = 0
	player.tool = player.Tool.MALLET
	var impact_ok := false
	var problems := []
	for i in quarry.rocks.keys():
		var r = quarry.rocks[i]
		player.global_position = r.global_position + Vector2(0, 10)
		player.facing = Vector2.UP
		Game.stone = 0
		var states := [r.state]
		var blows := 0
		var stone_steps := []
		while quarry.rocks.has(i) and blows < 12:
			player.smash()
			if blows == 0 and i == quarry.rocks.keys()[0]:
				impact_ok = player.pending_strike == r and r.hits == 0 and player.impact_delay() > 0.0
			for f in 120:
				if player.pending_strike == null:
					break
				await get_tree().physics_frame
			if blows == 0 and i == quarry.rocks.keys()[0]:
				impact_ok = impact_ok and r.hits == 1
			blows += 1
			stone_steps.append(Game.stone)
			if r.state != states.back():
				states.append(r.state)
		var breaking: bool = r.state == 3 and r.breaking_time > 0.0 and r.breaking_time <= 0.18
		await get_tree().physics_frame
		await get_tree().physics_frame
		var passable: bool = r.collision_layer == 0 and (r.shape == null or r.shape.disabled) and not _solid_at(r.world_rect().get_center(), 1)
		await get_tree().create_timer(0.25).timeout
		states.append(r.state)
		var shadow_ok: bool = r.shadow != null and r.shadow.scale.x < 1.0 and r.shadow.get_parent() == main.rock_shadows
		# Hitting the rubble gives nothing more.
		var stone := Game.stone
		player.smash()
		for f in 30:
			await get_tree().physics_frame
		var no_more: bool = Game.stone == stone and r.smash(4) == 0 and quarry.rock_in_reach(player.global_position, Vector2.UP) == null
		var ok: bool = blows == 6 and stone_steps == [0, 0, 2, 2, 4, 5] and states == [0, 1, 2, 3, 4] and breaking and passable
		ok = ok and shadow_ok and no_more and quarry.rubble.get(i) == r and farm.till_problem(Vector2i(quarry.spots[i] / 32.0)) != ""
		if not ok:
			problems.append("%d:%s blows=%d stone=%s states=%s breaking=%s passable=%s shadow=%s no_more=%s" % [
				i, r.variant, blows, stone_steps, states, breaking, passable, shadow_ok, no_more])
	check(impact_ok, "%s: the mallet's blow lands on the swing's impact frame, not when the swing starts" % tag)
	check(problems.is_empty(),
		"%s, all 21 rocks: 6 basic-mallet blows give 2, 2 and 1 stone as before; intact -> cracked -> heavily cracked -> breaking (0.18 s) -> rubble; collision off at the break; rubble shadow; no more stone from rubble; rubble can't be tilled %s" % [tag, problems])
	check(quarry.rocks.is_empty() and quarry.rubble.size() == quarry.spots.size() and quarry.obstacle_cells().is_empty(),
		"%s: rubble doesn't block raiders' paths" % tag)
	var shadows_before: int = main.rock_shadows.get_child_count()
	quarry.new_day(func(_p): return true)
	for f in 3:
		await get_tree().process_frame
	check(quarry.rubble.is_empty() and quarry.rocks.is_empty() and main.rock_shadows.get_child_count() == 0 and shadows_before == quarry.spots.size(),
		"%s: overnight the rubble and its shadows are cleared away (no rock surfaces where something's in the way)" % tag)
	await _reset_quarry(quarry)
	Game.stone = 0


## Enclosed transparent holes of at most `max_px` pixels: their top-left points.
func _small_holes(img: Image, max_px: int) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var outside := PackedByteArray()
	outside.resize(w * h)
	var stack: Array = []
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or outside[p.y * w + p.x] or img.get_pixel(p.x, p.y).a > 0.0:
			continue
		outside[p.y * w + p.x] = 1
		stack.append_array([p + Vector2i.LEFT, p + Vector2i.RIGHT, p + Vector2i.UP, p + Vector2i.DOWN])
	var found := []
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.0 or outside[y * w + x]:
				continue
			var cells := []
			var st: Array = [Vector2i(x, y)]
			while not st.is_empty():
				var q: Vector2i = st.pop_back()
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or outside[q.y * w + q.x] or img.get_pixel(q.x, q.y).a > 0.0:
					continue
				outside[q.y * w + q.x] = 1
				cells.append(q)
				st.append_array([q + Vector2i.LEFT, q + Vector2i.RIGHT, q + Vector2i.UP, q + Vector2i.DOWN])
			if cells.size() <= max_px:
				found.append(cells[0])
	return found


## The lowest row (exclusive end) of each opaque piece, 8-connected.
func _piece_bottoms(img: Image) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var seen := {}
	var out := []
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a == 0.0 or seen.has(Vector2i(x, y)):
				continue
			var stack := [Vector2i(x, y)]
			seen[Vector2i(x, y)] = true
			var bottom := y
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				bottom = maxi(bottom, p.y)
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var q := p + Vector2i(dx, dy)
						if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and not seen.has(q) and img.get_pixel(q.x, q.y).a > 0.0:
							seen[q] = true
							stack.append(q)
			out.append(bottom + 1)
	return out
