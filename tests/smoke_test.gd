extends Node
## Headless smoke test: drives the game logic through a few days and a raid.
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
	var farm = main.farm
	var cell := Vector2i(10, 10)

	check(farm.till(cell), "till field tile")
	check(not farm.till(Vector2i(0, 0)), "cannot till outside field")
	check(farm.plant(cell, "turnip"), "plant turnip")
	for d in 3:
		farm.water(cell)
		main._end_day("test")
	check(farm.is_ripe(cell), "turnip ripe after 3 watered days")

	main.player.global_position = farm.cell_center(cell) - Vector2(0, 26)
	main.player.facing = Vector2.DOWN
	main._on_interact(main.player.target_cell())
	check(Game.produce["turnip"] == 1, "harvest adds produce")

	main._ship_produce()
	var gold_before := Game.gold
	main._end_day("test")
	check(Game.gold == gold_before + 60, "shipping pays out next morning")

	# Raid: boar should eat a crop.
	farm.till(Vector2i(12, 10))
	farm.plant(Vector2i(12, 10), "turnip")
	main._start_raid()
	var boars := get_tree().get_nodes_in_group("enemies")
	check(boars.size() >= 2, "raid spawns thieves")
	main.player.global_position = Vector2(150, 190)
	main.set_process(false)  # freeze the clock
	for i in 60 * 15:
		await get_tree().physics_frame
	check(not farm.has_crop(Vector2i(12, 10)), "thieves steal crops")

	# Sword defeats a raider.
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	main._start_raid()
	var boar = get_tree().get_nodes_in_group("enemies")[0]
	main.player.global_position = boar.global_position - Vector2(20, 0)
	main.player.facing = Vector2.RIGHT
	for i in 3:
		boar.hp = mini(boar.hp, 3 - i)
		main.player.global_position = boar.global_position - Vector2(20, 0)
		main.player.use_tool()
	await get_tree().process_frame
	check(not is_instance_valid(boar), "sword defeats thief")

	print("SMOKE TEST ", "OK" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(failures)
