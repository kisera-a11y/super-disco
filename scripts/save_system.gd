extends RefCounted
## Saving and loading. There are three save slots, each a file in the
## user data folder (user://saves/slot_N.save). A save holds Game's variables
## plus the state of the world: tilled soil and crops, fences and walls,
## buildings, trees, rocks, the time of day and where you are.
##
## Files are written with Godot's binary Variant format, without objects,
## so loading a file can't run code.

const SLOTS := 3
## The folder saves go in (tests point it somewhere else).
static var dir := "user://saves"
const VERSION := 1
## Which farm layout a save was made on: 2 is the redesigned farm
## (farm_layout.gd). Saves without it are from the old square farm.
const FARM_LAYOUT := 2
const FarmLayoutScript := preload("res://scripts/farm_layout.gd")


static func path(slot: int) -> String:
	return "%s/slot_%d.save" % [dir, slot]


static func exists(slot: int) -> bool:
	return FileAccess.file_exists(path(slot))


## The whole save in `slot`, or {} if there's none (or it can't be read).
static func read(slot: int) -> Dictionary:
	if not exists(slot):
		return {}
	var f := FileAccess.open(path(slot), FileAccess.READ)
	if f == null:
		return {}
	var data: Variant = f.get_var(false)
	if not data is Dictionary or not data.has("game") or int(data.get("version", 0)) > VERSION:
		return {}
	return data


static func write(slot: int, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(data, false)
	f.close()
	return true


static func delete(slot: int) -> void:
	if exists(slot):
		DirAccess.remove_absolute(path(slot))


## One line describing a slot, for the title screen and the save menu.
static func describe(slot: int) -> String:
	var data := read(slot)
	if data.is_empty():
		return "Slot %d:  - empty -" % slot
	var s: Dictionary = data["summary"]
	return "Slot %d:  %s   %dG" % [slot, s["date"], s["gold"]]


## The slot saved most recently (0 if there are no saves).
static func latest_slot() -> int:
	var best := 0
	var best_time := -1
	for slot in range(1, SLOTS + 1):
		if exists(slot):
			var t := FileAccess.get_modified_time(path(slot))
			if t > best_time:
				best = slot
				best_time = t
	return best


## Why the game can't be saved right now, or "".
static func save_problem(main: Node) -> String:
	if main.get_tree().get_nodes_in_group("enemies").size() > 0:
		return "You can't save with raiders about!"
	return ""


## Everything needed to rebuild the game as it is now.
static func capture(main: Node) -> Dictionary:
	var player: Node2D = main.player
	var structures := {}
	var all: Dictionary = main.construction.buildings.duplicate()
	all["house"] = main.construction.house
	for kind in all:
		var b: Node = all[kind]
		structures[kind] = {"base": b.base, "state": b.state, "work": b.work, "work_needed": b.work_needed,
			"hp": b.hp, "rebuilding": b.rebuilding, "upgrading": b.upgrading}
	var fences := []
	for cell in main.fences.fences:
		var f: Node = main.fences.fences[cell]
		fences.append({"cell": cell, "kind": f.kind, "hp": f.hp})
	var trees := {}
	for i in main.woodland.trees:
		var t: Node = main.woodland.trees[i]
		trees[i] = {"stage": t.stage, "hp": t.hp, "age": t.age, "sprite": t.tree_sprite}
	var rocks := {}
	for i in main.quarry.rocks:
		var r: Node = main.quarry.rocks[i]
		rocks[i] = {"stage": r.stage, "hits": r.hits, "variant": r.variant}
	# Rubble from rocks broken today (cleared the next morning).
	var rubble := {}
	for i in main.quarry.rubble:
		rubble[i] = main.quarry.rubble[i].variant
	return {
		"version": VERSION,
		"summary": {"date": Game.date_text(), "clock": Game.clock_text(), "gold": Game.gold,
			"saved_at": Time.get_datetime_string_from_system(false, true).left(16)},
		"game": Game.export_state(),
		"main": {"location": main.location, "rested_today": main.rested_today,
			"raid_tonight": main.raid_tonight, "raid_warned": main.raid_warned, "raid_started": main.raid_started,
			"town_raid": main.town_raid.get("id", ""), "town_raid_warned": main.town_raid_warned,
			"town_raid_started": main.town_raid_started, "town_raid_cleared": main.town_raid_cleared},
		"player": {"position": player.global_position, "facing": player.facing, "area": player.area,
			"tool": player.tool, "mount": player.mount.get("id", 0)},
		"farm": main.farm.tiles.duplicate(true),
		"fences": fences,
		"structures": structures,
		"trees": trees,
		"rocks": rocks,
		"rock_rubble": rubble,
		# Destructible deposits (ENV-002 R2): only where a map has them.
		"deposits": main.deposits.capture() if main.get("deposits") != null else {},
		"farm_layout": FARM_LAYOUT,
	}


## Saves the game into `slot`. Returns "" or what went wrong.
static func save_game(main: Node, slot: int) -> String:
	var problem := save_problem(main)
	if problem != "":
		return problem
	if not write(slot, capture(main)):
		return "Couldn't write the save file."
	Game.current_slot = slot
	return ""


## Rebuilds the world in a freshly made game scene from `data` (Game's own
## variables are loaded first, by Game.import_state, before the scene is made).
static func restore(main: Node, data: Dictionary) -> void:
	# Soil and crops. A save from before the farm's redesign may have soil,
	# trees, rocks or fences where the new layout has paths, cliffs or water:
	# those are dropped.
	var old_farm: bool = int(data.get("farm_layout", 1)) < FARM_LAYOUT
	main.farm.tiles = {}
	for cell in data["farm"]:
		if not old_farm or main.farm.in_field(cell):
			main.farm.tiles[cell] = data["farm"][cell].duplicate(true)
	main.farm.queue_redraw()

	# Trees and rocks: clear the fresh ones, then put back the saved ones.
	var woodland: Node = main.woodland
	for t in woodland.trees.values():
		t.collision_layer = 0
		t.queue_free()
	woodland.trees.clear()
	for i in data["trees"]:
		if old_farm and i >= woodland.spots.size():
			continue
		var info: Dictionary = data["trees"][i]
		var tree: Node = woodland._spawn(i, info["stage"])
		tree.tree_sprite = info["sprite"]
		tree.hp = info["hp"]
		tree.age = info["age"]
		tree.refresh_look()
	var quarry: Node = main.quarry
	for r in quarry.rocks.values() + quarry.rubble.values():
		r.collision_layer = 0
		r.queue_free()
	quarry.rocks.clear()
	quarry.rubble.clear()
	# Saves from before the R3-A3 rocks have no variant: each spot's own is used.
	for i in data["rocks"]:
		if old_farm and i >= quarry.spots.size():
			continue
		var rock: Node = quarry._spawn(i, data["rocks"][i].get("variant", ""))
		rock.set_stage(data["rocks"][i]["stage"])
		rock.hits = data["rocks"][i]["hits"]
	var rubble_data: Dictionary = data.get("rock_rubble", {})
	for i in rubble_data:
		if i < quarry.spots.size() and not quarry.rocks.has(i):
			quarry.restore_rubble(i, rubble_data[i])
	# Destructible deposits (ENV-002 R2), where the map has them.
	if main.get("deposits") != null:
		main.deposits.restore(data.get("deposits", {}))

	# Fences, gates and walls.
	for f in data["fences"]:
		if old_farm and FarmLayoutScript.blocked(f["cell"]):
			continue
		main.fences.restore(f["cell"], f["kind"], f["hp"])

	# Buildings: the house and town buildings already stand; barns and stables
	# are put back where they were built.
	var con: Node = main.construction
	for kind in data["structures"]:
		var info: Dictionary = data["structures"][kind]
		var b: Node
		if kind == "house":
			b = con.house
		elif con.buildings.has(kind):
			b = con.buildings[kind]
		else:
			b = con.restore(kind, info["base"])
		for key in ["state", "work", "work_needed", "hp", "rebuilding", "upgrading"]:
			b.set(key, info[key])
		b.refresh()
		if kind != "house":
			var door: Variant = b.door_position()
			if door == null:
				main.doors.erase(kind)
			else:
				main.doors[kind] = door

	# The day's raids.
	var m: Dictionary = data["main"]
	for key in ["rested_today", "raid_tonight", "raid_warned", "raid_started",
			"town_raid_warned", "town_raid_started", "town_raid_cleared"]:
		main.set(key, m[key])
	main.town_raid = Game.town_raid_event(m["town_raid"]) if m["town_raid"] != "" else {}

	main._refresh_animals()
	main._apply_season()
	main.townsfolk.place_everyone()
	main.town.refresh()

	# Where you are.
	var p: Dictionary = data["player"]
	var player: Node2D = main.player
	player.tool = p["tool"]
	var location: String = m["location"]
	if location == "outside" or location == "town" or location == "wilds":
		main.location = location
		player.indoors = false
		player.area = p["area"]
		player.global_position = p["position"]
		# Saved outside on the old farm: start again at the front door.
		if old_farm and location == "outside":
			player.global_position = main.DOOR + Vector2(0, 16)
		main._follow_player(true)
		main.camera.reset_smoothing()
		if location == "wilds":
			main.wilds.spawn_foes()
	else:
		main._enter(location, false)
		player.global_position = p["position"]
	player.facing = p["facing"]
	if int(p["mount"]) > 0:
		for a in Game.animals:
			if a["id"] == p["mount"]:
				a.erase("outside")
				player.get_on(a)
				main._refresh_animals()
	main._update_tint()
