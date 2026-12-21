extends Node
## Renders a staged scene to screenshot.png (needs a display, e.g. xvfb-run).
## Run: SHOT_OUT=out.png [SHOT_MINUTES=600] [SHOT_ROOM=house|shop|barn] \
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
			farm.plant(c, Game.CROP_ORDER[(x + y) % 3])
			farm.tiles[c]["age"] = (x * 3 + y) % 9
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
		var spot: String = {"house": "wake", "shop": "counter", "barn": "hay"}[room]
		main.player.global_position = main.interiors[room].spot(spot) + Vector2(0, 30)
	for i in 30:
		await get_tree().process_frame
	if room == "":
		main.player.use_tool()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	get_tree().quit()
