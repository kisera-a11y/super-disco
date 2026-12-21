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
	var farm = main.farm
	var player = main.player
	var cell := Vector2i(10, 10)

	# The day starts in the house; walk out through the door gap.
	check(main.location == "house", "day starts at home")
	player.global_position = main.interiors["house"].entry_point() + Vector2(0, 30)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(main.location == "outside" and not player.indoors, "walking through the door leaves the house")

	check(farm.till(cell), "till field tile")
	check(not farm.till(Vector2i(0, 0)), "cannot till outside field")
	check(farm.plant(cell, "turnip"), "plant turnip")
	for d in 3:
		farm.water(cell)
		main._end_day("test")
	check(farm.is_ripe(cell), "turnip ripe after 3 watered days")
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
	player.global_position = main.SHOP_DOOR
	main._on_interact(Vector2i.ZERO)
	check(main.location == "shop" and player.indoors, "enter shop at its door")

	# Shop: buy seeds at the counter.
	player.global_position = main.interiors["shop"].spot("counter")
	var seeds_before: int = Game.seeds[Game.selected_crop]
	main._on_interact(Vector2i.ZERO)
	check(Game.seeds[Game.selected_crop] == seeds_before + 1, "buy seeds at shop counter")
	main._exit_building()
	check(main.location == "outside" and not player.indoors, "exit shop")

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
	farm.till(Vector2i(12, 10))
	farm.plant(Vector2i(12, 10), "turnip")
	main._start_raid()
	check(get_tree().get_nodes_in_group("enemies").size() >= 2, "raid spawns thieves")
	player.global_position = Vector2(150, 260)
	for i in 60 * 15:
		await get_tree().physics_frame
	check(not farm.has_crop(Vector2i(12, 10)), "thieves steal crops")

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

	# Sword defeats a raider.
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	main._start_raid()
	var thief = get_tree().get_nodes_in_group("enemies")[0]
	player.facing = Vector2.RIGHT
	for i in 3:
		thief.hp = mini(thief.hp, 3 - i)
		player.global_position = thief.global_position - Vector2(20, 0)
		player.use_tool()
	await get_tree().process_frame
	check(not is_instance_valid(thief), "sword defeats thief")

	print("SMOKE TEST ", "OK" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(failures)
