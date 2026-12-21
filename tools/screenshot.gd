extends Node
## Renders a staged scene to screenshot.png (needs a display, e.g. xvfb-run).
## Run: SHOT_OUT=out.png [SHOT_MINUTES=600] [SHOT_ROOM=house|shop|barn|smithy]
##      [SHOT_MENU=1|shields] [SHOT_WEAPON=spear] [SHOT_FACING=right|left|up|down]
##      [SHOT_SHIELD=kite (raised, mid-block)] [SHOT_TOOL=hoe|water] [SHOT_MENU=seeds] \
##      godot --path . res://tools/screenshot.tscn

func _ready() -> void:
	var main: Node2D = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.set_process(false)
	var farm = main.farm
	for x in range(8, 16):
		for y in range(8, 11):
			var c := Vector2i(x, y)
			farm.till(c)
			var crop: String = Game.CROP_ORDER[(x + y * 3) % Game.CROP_ORDER.size()]
			farm.plant(c, crop)
			farm.tiles[c]["age"] = (x * 5 + y * 2) % (Game.CROPS[crop]["days"] + 1)
			if x % 2 == 0:
				farm.water(c)
	for x in range(17, 21):
		farm.till(Vector2i(x, 13))
	Game.minutes = int(OS.get_environment("SHOT_MINUTES")) if OS.get_environment("SHOT_MINUTES") != "" else 10 * 60
	main._update_tint()
	main._exit_building()
	main.player.global_position = Vector2(400, 300)
	main.player.facing = Vector2.RIGHT
	main.player.tool = 3
	if Game.minutes >= 19 * 60:
		main._start_raid()
		for e in get_tree().get_nodes_in_group("enemies"):
			e.global_position = Vector2(480 + randf() * 200, 280 + randf() * 140)
	var room := OS.get_environment("SHOT_ROOM")
	if room != "":
		main._enter(room)
		var spot: String = {"house": "wake", "shop": "counter", "barn": "hay", "smithy": "anvil"}[room]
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
		main.player.tool = 0 if OS.get_environment("SHOT_TOOL") == "hoe" else 1
		main.player.use_tool()
		for i in 6:
			await get_tree().physics_frame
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
		if OS.get_environment("SHOT_MENU") == "shields":
			Game.owned_shields.append("buckler")
			Game.shield = "buckler"
			main.hud.weapon_menu.show_tab(1)
			main.hud.weapon_menu.selected = 1
		else:
			main.hud.weapon_menu.selected = 3
		main.hud.weapon_menu._refresh()
	elif room == "" and shield == "":
		main.player.use_tool()
		for i in 4:
			await get_tree().physics_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	get_tree().quit()
