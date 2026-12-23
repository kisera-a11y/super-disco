extends Node
## Renders a staged scene to screenshot.png (needs a display, e.g. xvfb-run).
## Run: SHOT_OUT=out.png [SHOT_MINUTES=600] [SHOT_ROOM=house|shop|barn|smithy|stable]
##      [SHOT_PAD=1|xbox|playstation|switch (controller hints)] [SHOT_INVENTORY=tools|weapons|shields|seeds|items] [SHOT_MENU=1|shields] [SHOT_WEAPON=spear] [SHOT_FACING=right|left|up|down]
##      [SHOT_SHIELD=kite (raised, mid-block)] [SHOT_TOOL=hoe|water|axe] [SHOT_MENU=seeds] \
##      [SHOT_FENCES=1 (fence ring with a gate, a stump, and the build preview)] \
##      [SHOT_LIVESTOCK=1 (chickens, a chick and horses in the barn/stable)] [SHOT_MENU=livestock] \
##      [SHOT_TILL=1 (plots dug in the fields)] [SHOT_MAP=1 (whole farm, zoomed out)] [SHOT_RIDE=1 (riding a horse, another grazing)] \
##      [SHOT_WALK=down|up|left|right (walking that way), SHOT_STEPS=frames walked] \
##      [SHOT_FISH=wait|bite|reel (fishing at the farm pond)] [SHOT_STONE=1 (stone walls, rocks, mallet swing)] \
##      [SHOT_BUILD=1 (farmhouse, barn, stable going up) | 2 (ruined barn, house expanding)] \
##      [SHOT_SEASON=spring|summer|fall|winter] [SHOT_TOWN=1 (town square) [SHOT_TALK=lila|ardan (chat, at 10:00) SHOT_FRIEND=points [SHOT_HEART=lila_2 SHOT_PAGE=n]] | map (whole town) | raid (bandits, a wrecked cottage)] \
##      [SHOT_WILDS=1 (the wilds, foes about)] [SHOT_BATTLE=wilds|target|skill|item|win|town (the battle screen)] \
##      godot --path . res://tools/screenshot.tscn

func _ready() -> void:
	var main: Node2D = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.set_process(false)
	# Story scenes stay out of the way unless SHOT_STORY asks for one.
	var story_shot := OS.get_environment("SHOT_STORY")
	for b in main.StoryData.BEATS:
		if b["id"] != story_shot:
			Game.story_done[b["id"]] = 1
	var farm = main.farm
	for x in range(16, 24):
		for y in range(15, 18):
			var c := Vector2i(x, y)
			farm.till(c)
			var crop: String = Game.CROP_ORDER[(x + y * 3) % Game.CROP_ORDER.size()]
			farm.plant(c, crop)
			farm.tiles[c]["age"] = (x * 5 + y * 2) % (Game.CROPS[crop]["days"] + 1)
			if x % 2 == 0:
				farm.water(c)
	# SHOT_PAD=1: hints show controller buttons.
	if OS.get_environment("SHOT_PAD") != "":
		if OS.get_environment("SHOT_PAD") in ["xbox", "playstation", "switch"]:
			Game.detected_pad = OS.get_environment("SHOT_PAD")
		Game.set_using_pad(true)
	var season_shot := OS.get_environment("SHOT_SEASON")
	if season_shot != "":
		Game.day = Game.SEASONS.find(season_shot) * Game.DAYS_PER_SEASON + 1
		main._apply_season()
	var build_shot := OS.get_environment("SHOT_BUILD")
	if build_shot == "":
		for x in range(17, 21):
			farm.till(Vector2i(x, 19))
	Game.minutes = int(OS.get_environment("SHOT_MINUTES")) if OS.get_environment("SHOT_MINUTES") != "" else 10 * 60
	main._update_tint()
	main._exit_building()
	main.player.global_position = Vector2(470, 520)
	main.player.facing = Vector2.RIGHT
	main.player.tool = 3
	if Game.minutes >= 19 * 60:
		main._start_raid()
		for e in get_tree().get_nodes_in_group("enemies"):
			e.global_position = Vector2(560 + randf() * 200, 600 + randf() * 120)
	if OS.get_environment("SHOT_FENCES") != "":
		Game.wood = 999
		for x in range(15, 31):
			main.fences.place(Vector2i(x, 22), "gate" if x == 22 else "fence")
		for y in range(14, 22):
			main.fences.place(Vector2i(15, y), "fence")
			main.fences.place(Vector2i(30, y), "fence")
		main.fences.fences[Vector2i(30, 18)].hp = 2
		for i in 4:
			main.woodland.trees[1].chop()
		Game.wood = 7
		main.player.global_position = Vector2(440, 640)
	if build_shot != "":
		var con = main.construction
		main.player.global_position = Vector2(1300, 640)
		Game.wood = 999
		Game.build_item = "house"
		con.house.start_upgrade()
		for i in Game.HOUSE_LEVELS[1]["work"]:
			con.house.hammer()
		con.place("barn", Rect2i(42, 15, 4, 5))
		for i in Game.STRUCTURES["barn"]["work"]:
			con.buildings["barn"].hammer()
		con.place("stable", Rect2i(47, 15, 4, 5))
		for i in 9:
			con.buildings["stable"].hammer()
		if build_shot == "2":
			con.buildings["barn"].damage(999)
			con.house.start_upgrade()
			for i in 10:
				con.house.hammer()
		Game.wood = 37
		Game.build_item = "stable"
		main.player.global_position = con.buildings["stable"].base + Vector2(0, 4)
		main.player.facing = Vector2.UP
	if OS.get_environment("SHOT_LIVESTOCK") != "":
		for i in 4:
			var hen := Game.add_animal("chicken")
			hen["ready"] = ["egg", "", "egg_large", ""][i]
			hen["mood"] = [55, 5, 90, 70][i]
		Game.add_animal("chicken", false)
		var cow := Game.add_animal("cow")
		cow["ready"] = "milk_rich"
		cow["mood"] = 85
		Game.add_animal("cow")["mood"] = 30
		Game.add_animal("horse")["mood"] = 65
		Game.add_animal("horse")
		Game.incubating.append(2)
		Game.fodder = 14
		main._refresh_animals()
		for node in get_tree().get_nodes_in_group("animals"):
			if node.data["kind"] == "cow" and node.data["mood"] > 50:
				node.show_heart()
	var stone_shot := OS.get_environment("SHOT_STONE") != ""
	if stone_shot:
		Game.wood = 999
		Game.stone = 999
		for x in range(15, 31):
			main.fences.place(Vector2i(x, 22), "gate" if x == 22 else ("wall" if x < 22 else "fence"))
		for y in range(14, 22):
			main.fences.place(Vector2i(15, y), "wall")
		main.fences.fences[Vector2i(18, 22)].hp = 5
		for i in 3:
			main.quarry.rocks[1].smash()
		Game.stone = 11
		main.player.global_position = main.quarry.rocks[0].global_position + Vector2(-22, 0)
		main.player.facing = Vector2.RIGHT
	# SHOT_ROCKS=i: stand to the left of farm rock i with the mallet, facing it.
	# SHOT_ROCK_STAGES=i:stage,...: set rocks to big, mid, small, breaking or rubble.
	if OS.get_environment("SHOT_ROCK_STAGES") != "":
		for pair in OS.get_environment("SHOT_ROCK_STAGES").split(","):
			var kv := pair.split(":")
			var r = main.quarry.rocks.get(int(kv[0]))
			if r == null:
				continue
			if kv[1] in ["big", "mid", "small"]:
				r.set_stage(kv[1])
			else:
				while not r.broken:
					r.smash(4)
				# Hold the breaking frame for the shot, or go straight to rubble.
				r.breaking_time = 999.0 if kv[1] == "breaking" else 0.0001
	if OS.get_environment("SHOT_ROCKS") != "":
		var i := int(OS.get_environment("SHOT_ROCKS"))
		var r = main.quarry.rocks.get(i, main.quarry.rubble.get(i))
		var area: Rect2 = r.world_rect()
		main.player.tool = main.player.Tool.MALLET
		main.player.global_position = Vector2(area.position.x - 12, r.global_position.y - 2)
		main.player.facing = Vector2.RIGHT
	var ride_shot := OS.get_environment("SHOT_RIDE") != ""
	if ride_shot:
		var steed := Game.add_animal("horse")
		steed["mood"] = 70
		var spare := Game.add_animal("horse")
		spare["outside"] = Vector2(820, 500)
		main.player.global_position = Vector2(720, 420)
		main.player.get_on(steed)
		main._refresh_animals()
	var fish_shot := OS.get_environment("SHOT_FISH")
	if fish_shot != "":
		var p: CharacterBody2D = main.player
		p.tool = p.Tool.ROD
		p.global_position = Vector2(446, 950)
		p.facing = Vector2.DOWN
		p.cast()
		p.fish_timer = 99.0
		if fish_shot == "bite":
			p.fish_on = "bluegill"
			p.fish_state = "bite"
	var till_shot := OS.get_environment("SHOT_TILL") != ""
	if till_shot:
		for x in range(24, 29):
			for y in range(15, 19):
				var c := Vector2i(x, y)
				if farm.till(c) and (x + y) % 3 != 0:
					farm.plant(c, Game.CROP_ORDER[(x * 3 + y) % Game.CROP_ORDER.size()])
					farm.tiles[c]["age"] = (x + y * 2) % 5
		for x in range(16, 20):
			for y in range(20, 23):
				farm.till(Vector2i(x, y))
				if x < 4:
					farm.water(Vector2i(x, y))
		for x in range(16, 22):
			farm.till(Vector2i(x, 14))
		main.player.global_position = Vector2(840, 660)
		main.player.facing = Vector2.UP
	var room := OS.get_environment("SHOT_ROOM")
	if room != "":
		main._enter(room)
		var spot: String = {"house": "wake", "shop": "counter", "barn": "trough", "smithy": "anvil", "stable": "stalls",
			"inn": "bed", "church": "altar", "windmill": "oven"}.get(room, "")
		if spot != "":
			main.player.global_position = main.interiors[room].spot(spot) + Vector2(0, 30)
	if OS.get_environment("SHOT_WEAPON") != "":
		Game.weapon = OS.get_environment("SHOT_WEAPON")
	var facing_name := OS.get_environment("SHOT_FACING")
	if facing_name != "":
		main.player.facing = {"right": Vector2.RIGHT, "left": Vector2.LEFT, "up": Vector2.UP, "down": Vector2.DOWN}[facing_name]
	var shield := OS.get_environment("SHOT_SHIELD")
	if shield != "":
		Game.owned_shields.append(shield)
		Game.shield = shield
		Input.action_press("block")
	for i in 30:
		await get_tree().process_frame
	if shield != "":
		main.player.hurt(1, main.player.global_position + main.player.facing * 20)
		await get_tree().physics_frame
	elif OS.get_environment("SHOT_TOOL") != "":
		main.player.tool = {"hoe": 0, "water": 1, "axe": 4, "scythe": 7}[OS.get_environment("SHOT_TOOL")]
		if main.player.tool == 7:
			var c0 := Vector2i(16, 15)
			for dx in 4:
				for dy in 3:
					var c := c0 + Vector2i(dx, dy)
					main.farm.till(c)
					main.farm.plant(c, "corn")
					main.farm.tiles[c]["age"] = 3
			main.player.global_position = main.farm.cell_center(c0 + Vector2i(1, 0)) - Vector2(0, 26)
			main.player.facing = Vector2.DOWN
			main.farm.destroy_crop(c0 + Vector2i(2, 0))
		if main.player.tool == 4:
			main.player.global_position = main.woodland.trees[2].global_position - main.player.facing * 22
		main.player.use_tool()
		for i in 6:
			await get_tree().physics_frame
	elif OS.get_environment("SHOT_INVENTORY") != "":
		# SHOT_INVENTORY=tools|weapons|shields|seeds|items: a well-stocked inventory.
		Game.owned_weapons.append_array(["dagger", "steel_sword", "spear"])
		Game.weapon = "steel_sword"
		Game.owned_shields.append("buckler")
		Game.shield = "buckler"
		Game.tool_levels = {"hoe": 1, "can": 2, "axe": 1, "mallet": 0, "scythe": 0}
		Game.seeds["carrot"] = 12
		Game.seeds["strawberry"] = 4
		Game.selected_crop = "carrot"
		for item in [["turnip", 5], ["carrot", 3], ["egg", 4], ["milk", 2], ["carp", 1], ["trout", 2]]:
			Game.produce[item[0]] = item[1]
		Game.stone = 14
		main.player.tool = main.player.Tool.AXE
		var inv_page: int = ["tools", "weapons", "shields", "seeds", "items"].find(OS.get_environment("SHOT_INVENTORY"))
		main.hud.pause_menu.open_inventory(maxi(inv_page, 0))
	elif OS.get_environment("SHOT_MENU") == "livestock":
		Game.gold = 1400
		main.doors["barn"] = Vector2.ZERO
		main.open_livestock_menu()
		main.hud.livestock_menu.selected = 0
		main.hud.livestock_menu._refresh()
	elif OS.get_environment("SHOT_MENU") == "seeds":
		Game.gold = 300
		Game.seeds["carrot"] = 3
		main.open_seed_menu()
		main.hud.seed_menu.selected = 3
		main.hud.seed_menu._refresh()
	elif OS.get_environment("SHOT_MENU") != "":
		Game.gold = 650
		Game.owned_weapons.append("dagger")
		main.open_weapon_menu()
		if OS.get_environment("SHOT_MENU") == "tools":
			Game.gold = 1250
			Game.stone = 22
			Game.tool_levels = {"hoe": 1, "can": 2, "axe": 1, "mallet": 0, "scythe": 0}
			main.hud.weapon_menu.show_tab(2)
			main.hud.weapon_menu.selected = 2
		elif OS.get_environment("SHOT_MENU") == "shields":
			Game.owned_shields.append("buckler")
			Game.shield = "buckler"
			main.hud.weapon_menu.show_tab(1)
			main.hud.weapon_menu.selected = 1
		else:
			main.hud.weapon_menu.selected = 3
		main.hud.weapon_menu._refresh()
	elif till_shot:
		main.player.tool = 0
		main.player.use_tool()
		for i in 5:
			await get_tree().physics_frame
	elif ride_shot:
		main.player.ride_side = -1.0 if main.player.facing == Vector2.LEFT else 1.0
		main.player.tool = 3
		main.player._update_sprite(false)
	elif stone_shot:
		main.player.tool = 6
		main.player.use_tool()
		for i in 5:
			await get_tree().physics_frame
	elif build_shot != "":
		main.player.tool = 5
		main.player.use_tool()
		for i in 5:
			await get_tree().physics_frame
	elif OS.get_environment("SHOT_FENCES") != "":
		main.player.tool = 4
		main.player.use_tool()
		for i in 5:
			await get_tree().physics_frame
	elif fish_shot == "reel":
		# The catch coming out of the water (started late: it only takes a moment).
		main.player.fish_on = "golden_koi"
		main.player.fish_texture("golden_koi")
		main.player.fish_state = "reel"
		main.player.fish_timer = main.player.REEL_TIME * 0.55
		await get_tree().physics_frame
	elif room == "" and shield == "" and fish_shot == "":
		main.player.use_tool()
		for i in 4:
			await get_tree().physics_frame
	var town_shot := OS.get_environment("SHOT_TOWN")
	if town_shot != "":
		main.go_to_town()
		# SHOT_AT=x,y: where to stand (town pixels); default: the square.
		var at := Vector2(900, 700)
		if OS.get_environment("SHOT_AT") != "":
			var xy := OS.get_environment("SHOT_AT").split(",")
			at = Vector2(float(xy[0]), float(xy[1]))
		main.player.global_position = main.TOWN_ORIGIN + at
		main.player.facing = Vector2.DOWN
		if town_shot == "raid":
			main.construction.buildings["cottage_west"].damage(99)
			var inn = main.construction.buildings["inn"]
			inn.damage(5)
			main.player.global_position = inn.door_spot() + Vector2(-90, 40)
			main.player.facing = Vector2.RIGHT
			for off in [Vector2(-20, 14), Vector2(26, 18)]:
				var bandit = main.EnemyScript.new()
				bandit.mode = "town"
				bandit.farm = main.farm
				bandit.player = main.player
				bandit.speed = 0.0
				bandit.position = inn.door_spot() + off
				main.world.add_child(bandit)
		main.townsfolk.place_everyone()
		var talk_to := OS.get_environment("SHOT_TALK")
		if talk_to != "":
			var npc = main.townsfolk.people[talk_to]
			main.player.global_position = npc.global_position + Vector2(-30, -12)
			main.player.facing = Vector2.RIGHT
			if OS.get_environment("SHOT_FRIEND") != "":
				Game.friendship[talk_to] = int(OS.get_environment("SHOT_FRIEND"))
				Game.met.append(talk_to)
			var heart_ev := OS.get_environment("SHOT_HEART")
			if heart_ev != "":
				for ev in main.TownsfolkData.HEART_EVENTS:
					if ev["id"] == heart_ev:
						main.play_heart_event(ev)
						for p in int(OS.get_environment("SHOT_PAGE")):
							main.hud.dialogue.choose(0)
			else:
				main.talk(talk_to)
		if story_shot != "":
			# SHOT_STORY=<beat id>: play that beat, SHOT_PAGE pages in;
			# SHOT_GOAL shows a goal under the top bar.
			Game.objective = OS.get_environment("SHOT_GOAL")
			main.play_story_beat(main.story.beat(story_shot))
			for p in int(OS.get_environment("SHOT_PAGE")):
				main.hud.dialogue.choose(0)
		for i in 4:
			await get_tree().physics_frame
		main._follow_player(true)
		main.set_physics_process(false)
		if town_shot == "map":
			main.camera.zoom = Vector2(0.4167, 0.4167)
			main.camera.position = main.TOWN_ORIGIN - Vector2(0, 120)
			main.hud.visible = false
	if OS.get_environment("SHOT_MAP") != "":
		# The whole farm at half size, without the HUD.
		main.set_physics_process(false)
		main.camera.zoom = Vector2(0.5, 0.5)
		main.camera.position = Vector2.ZERO
		main.hud.visible = false
	if OS.get_environment("SHOT_PAUSE") != "":
		# SHOT_PAUSE=1: the pause menu; =save: its slot list; =delete: deleting
		# your own slot (with a sample save).
		main.SaveSystem.dir = "user://shot_saves"
		main.SaveSystem.save_game(main, 1)
		Game.current_slot = 1
		main.hud.pause_menu.open()
		if OS.get_environment("SHOT_PAUSE") == "save":
			main.hud.pause_menu.menu.choose_label("Save game")
		if OS.get_environment("SHOT_PAUSE") == "delete":
			main.hud.pause_menu.menu.choose_label("Delete a save")
			main.hud.pause_menu.menu.choose_label("Slot 1")
	var wilds_shot := OS.get_environment("SHOT_WILDS") != ""
	var battle_shot := OS.get_environment("SHOT_BATTLE")
	if wilds_shot or battle_shot in ["wilds", "target", "skill", "item", "win"]:
		# The wilds, standing on the road in, with today's foes about.
		main.go_to_wilds()
		main.hud.dialogue.close()
		main.player.global_position = main.WILDS_ORIGIN + Vector2(800, 380)
		main.wilds.foes[5].global_position = main.WILDS_ORIGIN + Vector2(870, 440)
		main.wilds.foes[0].global_position = main.WILDS_ORIGIN + Vector2(690, 300)
		for f in main.wilds.foes:
			f.set_physics_process(false)
		for i in 3:
			await get_tree().physics_frame
		main._follow_player(true)
		main.camera.reset_smoothing()
	if battle_shot != "":
		# SHOT_BATTLE=wilds|target|skill|item|win (a fight in the wilds) or town
		# (bandits, during a raid).
		Game.levels["farmer"] = 3
		Game.xp["farmer"] = 80
		Game.weapon = "steel_sword"
		Game.shield = "kite"
		Game.restore_party()
		Game.party_hp["farmer"] = Game.stat("farmer", "hp") - 9
		Game.produce["turnip"] = 3
		Game.produce["egg"] = 2
		Game.produce["milk"] = 1
		if battle_shot == "town":
			main.go_to_town()
			main.hud.dialogue.close()
			main.player.global_position = main.TOWN_ORIGIN + Vector2(900, 700)
			for i in 3:
				await get_tree().physics_frame
			main._follow_player(true)
			main.camera.reset_smoothing()
		await get_tree().process_frame
		await get_tree().process_frame
		var bt = main.battle
		bt.rng.seed = 4
		var group: Array = ["bandit_scout", "bandit", "bandit_scout"] if battle_shot == "town" else ["thornling", "mudling", "dusk_crow"]
		main.start_battle(group)
		await get_tree().create_timer(1.3).timeout
		match battle_shot:
			"target":
				bt._confirm()
				bt._move(1)
			"skill":
				bt.cmd_index = 1
				bt._confirm()
			"item":
				bt.cmd_index = 2
				bt._confirm()
				bt._move(1)
			"win":
				for f in bt.foes:
					f["hp"] = 1
				bt.act({"type": "skill", "skill": "sweep"})
				await get_tree().create_timer(9.0).timeout
	# SHOT_WALK=down|up|left|right: caught mid-stride, walking that way.
	if OS.get_environment("SHOT_WALK") != "":
		main.player.tool = 0
		main.player.swing_time = 0.0
		main.player.one_shot_time = 0.0
		Input.action_press("move_" + OS.get_environment("SHOT_WALK"))
		for i in int(OS.get_environment("SHOT_STEPS")) if OS.get_environment("SHOT_STEPS") != "" else 9:
			await get_tree().physics_frame
		print("SHOT_PLAYER_SCREEN ", main.player.get_global_transform_with_canvas().origin)
	await get_tree().process_frame
	await get_tree().process_frame
	if OS.get_environment("SHOT_ROCKS") != "":
		var i := int(OS.get_environment("SHOT_ROCKS"))
		var r = main.quarry.rocks.get(i, main.quarry.rubble.get(i))
		print("ROCK_SCREEN ", r.get_global_transform_with_canvas().origin)
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	get_tree().quit()
