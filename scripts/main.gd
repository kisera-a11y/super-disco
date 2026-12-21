extends Node2D
## Builds the homestead, runs the clock, handles buildings and nightly raids.

const TILE := 32
const MAP_SIZE := Game.MAP_SIZE
## Size of the screen; the camera follows the farmer around the bigger map.
const VIEW := Vector2(960, 640)
## Screen space the HUD's top and bottom bars cover.
const HUD_TOP := 28.0
const HUD_BOTTOM := 62.0
## Real seconds per 10 in-game minutes.
const SECONDS_PER_TICK := 1.0

## Collision footprints and interaction points (pixels).
const HOUSE_BASE := Vector2(144, 196)
const DOOR := Vector2(144, 174)
const BIN_BASE := Vector2(52, 190)
const BIN := Rect2(36, 162, 32, 26)
const SHOP_BASE := Vector2(840, 200)
const SHOP := Rect2(782, 50, 116, 128)
const SHOP_DOOR := Vector2(836, 184)
const SMITHY_BASE := Vector2(470, 196)
const SMITHY := Rect2(424, 60, 94, 112)
const SMITHY_DOOR := Vector2(484, 182)
const INTERACT_RANGE := 44.0
## Dirt roads: the lane past the buildings (out to the east fields) and the road south.
const PATHS := [Rect2(110, 198, 1700, 24), Rect2(1000, 222, 24, 960), Rect2(1024, 1158, 500, 24)]

const RAID_WARNING := 16 * 60
const RAID_START := 19 * 60

const FarmScript := preload("res://scripts/farm.gd")
const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const HudScript := preload("res://scripts/hud.gd")
const InteriorScript := preload("res://scripts/interior.gd")
const FencesScript := preload("res://scripts/fences.gd")
const WoodlandScript := preload("res://scripts/woodland.gd")
const QuarryScript := preload("res://scripts/quarry.gd")
const ConstructionScript := preload("res://scripts/construction.gd")
const AnimalScript := preload("res://scripts/animal.gd")
const GRASS := preload("res://assets/sprites/grass.png")
const DIRT := preload("res://assets/sprites/dirt.png")

var farm: Node2D
## Placed fences/gates, and the choppable trees.
var fences: Node
var woodland: Node
## Rocks to break with the mallet for stone.
var quarry: Node
## Buildings made with wood: the farmhouse (and its expansions), barn and stable.
var construction: Node
var player: CharacterBody2D
var hud: CanvasLayer
var tint: CanvasModulate
var tick_timer := 0.0
var raid_tonight := false
var raid_warned := false
var raid_started := false
## Y-sorted layer holding everything that stands on the ground.
var world: Node2D
var camera: Camera2D
## Building interiors by name; each lives off to the side of the farm map.
var interiors := {}
## Outdoor door position of each building.
## The barn and stable are added once you build them.
var doors := {"house": DOOR, "shop": SHOP_DOOR, "smithy": SMITHY_DOOR}
## "outside" or the name of the building the player is in.
var location := "outside"
var rested_today := false
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	_setup_input()

	farm = FarmScript.new()
	farm.no_till = PATHS
	add_child(farm)
	_build_interiors()

	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	_build_world()

	player = PlayerScript.new()
	player.farm = farm
	player.position = DOOR + Vector2(0, 16)
	player.interact_requested.connect(_on_interact)
	player.died.connect(_on_player_died)
	player.ride_requested.connect(toggle_ride)
	world.add_child(player)

	woodland = WoodlandScript.new()
	add_child(woodland)
	woodland.setup(world)
	fences = FencesScript.new()
	add_child(fences)
	fences.setup(world, farm, player)
	player.fences = fences
	player.woodland = woodland
	quarry = QuarryScript.new()
	add_child(quarry)
	quarry.setup(world)
	player.quarry = quarry
	construction = ConstructionScript.new()
	add_child(construction)
	construction.setup(world, farm, fences, player, HOUSE_BASE)
	construction.door_changed.connect(_on_door_changed)
	player.construction = construction

	camera = Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	camera.make_current()

	tint = CanvasModulate.new()
	add_child(tint)

	hud = HudScript.new()
	hud.player = player
	add_child(hud)
	hud.weapon_menu.closed.connect(func(): player.frozen = false)
	hud.seed_menu.closed.connect(func(): player.frozen = false)
	hud.livestock_menu.closed.connect(func(): player.frozen = false)
	hud.livestock_menu.animals_changed.connect(_refresh_animals)

	_enter("house", false)
	player.global_position = interiors["house"].spot("wake")
	player.facing = Vector2.DOWN
	_update_tint()
	Game.notify.call_deferred("Day 1. Head outside, till soil, plant seeds and water daily. Sleep in your bed with E.")


func _setup_input() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"use": [KEY_SPACE, KEY_J],
		"interact": [KEY_E, KEY_K],
		"tool_1": [KEY_1],
		"tool_2": [KEY_2],
		"tool_3": [KEY_3],
		"tool_4": [KEY_4],
		"tool_5": [KEY_5],
		"tool_6": [KEY_6],
		"tool_7": [KEY_7],
		"tool_8": [KEY_8],
		"tool_next": [KEY_TAB],
		"cycle_seed": [KEY_Q],
		"cycle_weapon": [KEY_R],
		"block": [KEY_SHIFT, KEY_L],
		"ride": [KEY_F],
	}
	for action in bindings:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in bindings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


func _build_world() -> void:
	var w := MAP_SIZE.x * TILE
	var h := MAP_SIZE.y * TILE
	# Tree line around the edges blocks movement.
	_add_wall(Rect2(0, 0, w, TILE))
	_add_wall(Rect2(0, h - TILE, w, TILE))
	_add_wall(Rect2(0, 0, TILE, h))
	_add_wall(Rect2(w - TILE, 0, TILE, h))

	_place("crate", BIN_BASE, 1.3)
	_add_wall(BIN)
	_place("barrel", Vector2(546, 190))
	_place("shop", SHOP_BASE)
	_add_wall(SHOP)
	_place("signboard", Vector2(712, 194))
	_place("pond", Vector2(110, 590))
	_add_wall(Rect2(30, 480, 160, 95))
	_place("well", Vector2(390, 150))
	_add_wall(Rect2(370, 128, 40, 24))
	_place("lamp", Vector2(100, 214))
	_place("rocks", Vector2(560, 596))
	_add_wall(Rect2(530, 578, 60, 18))
	for p in [Vector2(56, 236), Vector2(270, 250), Vector2(470, 560), Vector2(700, 580), Vector2(780, 300)]:
		_place("flowers_a" if int(p.x) % 2 == 0 else "flowers_b", p)
	for p in [Vector2(52, 300), Vector2(900, 260), Vector2(250, 560)]:
		_place("bush", p)
	_place("blacksmith", SMITHY_BASE)
	_add_wall(SMITHY)
	_place("flower_bush", Vector2(584, 188))
	_place("tree_big", Vector2(640, 150))
	_add_wall(Rect2(628, 132, 24, 18))

	# Decorative tree border (skips spots covered by the pond).
	var x := 10
	while x < w:
		_place("tree_pine_small" if (x / 40) % 2 == 0 else "tree_round", Vector2(x, 34))
		x += 40
	x = 20
	while x < w:
		_place("tree_round" if (x / 44) % 2 == 0 else "tree_small", Vector2(x, h))
		x += 44
	var y := 80
	while y < h:
		if y < 460 or y > 600:
			_place("tree_pine_small", Vector2(14, y))
		_place("tree_pine_small" if (y / 44) % 3 == 0 else "tree_round", Vector2(w - 14, y))
		y += 44
	_build_east_and_south()


## The new land: east meadows and the rocky rise (north-east), the forest
## (south-east), and the south meadow with a second pond.
func _build_east_and_south() -> void:
	_place("pond", Vector2(560, 1030))
	_add_wall(Rect2(480, 920, 160, 95))
	_place("signboard", Vector2(1040, 250))
	_place("lamp", Vector2(1030, 1150))
	var flowers := [Vector2(1180, 300), Vector2(1450, 520), Vector2(1700, 610), Vector2(240, 760),
		Vector2(420, 860), Vector2(820, 900), Vector2(300, 1100), Vector2(760, 1180), Vector2(1150, 700),
		Vector2(1260, 1100), Vector2(1600, 260)]
	for i in flowers.size():
		_place(["flowers_a", "flowers_b", "flower_bush"][i % 3], flowers[i])
	for p in [Vector2(1120, 560), Vector2(1560, 700), Vector2(160, 900), Vector2(900, 760),
			Vector2(680, 1180), Vector2(1880, 700)]:
		_place("bush" if int(p.x) % 2 == 0 else "bush_round", p)
	_place("rocks", Vector2(1720, 140))
	_add_wall(Rect2(1690, 122, 60, 18))


func _build_interiors() -> void:
	var configs := {
		"house": {
			"title": "Home",
			"texture": preload("res://assets/sprites/interior_house.png"),
			"inner": Rect2(12, 14, 121, 148),
			"door": Rect2(49, 0, 36, 0),
			"blockers": [
				Rect2(31, 14, 50, 52), Rect2(12, 14, 15, 145), Rect2(112, 48, 21, 112),
				Rect2(84, 14, 49, 32), Rect2(41, 98, 52, 46), Rect2(103, 135, 30, 27),
			],
			"spots": {"bed": Vector2(56, 72), "wake": Vector2(56, 84)},
		},
		"shop": {
			"title": "Seed Shop",
			"texture": preload("res://assets/sprites/interior_shop.png"),
			"inner": Rect2(13, 12, 122, 180),
			"door": Rect2(64, 0, 24, 0),
			"blockers": [
				Rect2(13, 12, 72, 75), Rect2(84, 12, 51, 50), Rect2(84, 80, 32, 36),
				Rect2(13, 95, 18, 97), Rect2(115, 115, 20, 77), Rect2(66, 132, 32, 30),
			],
			"spots": {"counter": Vector2(50, 96)},
			"npcs": [{"sprite": "shopkeeper", "at": Vector2(98, 76)}],
		},
		"barn": {
			"title": "Barn",
			"texture": preload("res://assets/sprites/interior_barn.png"),
			"inner": Rect2(11, 12, 118, 186),
			"door": Rect2(52, 0, 30, 0),
			"blockers": [
				Rect2(11, 12, 118, 26), Rect2(15, 38, 58, 42), Rect2(112, 38, 17, 72),
				Rect2(78, 113, 51, 32), Rect2(11, 140, 25, 58), Rect2(85, 166, 44, 32),
			],
			"spots": {"hay": Vector2(44, 86), "trough": Vector2(96, 100), "nest": Vector2(24, 136),
				"board": Vector2(104, 162)},
			"npcs": [{"sprite": "trough", "at": Vector2(96, 102)}, {"sprite": "nest_box", "at": Vector2(24, 138)},
				{"sprite": "signboard", "at": Vector2(104, 164)}],
			"pen": Rect2(36, 88, 72, 22),
		},
		"stable": {
			"title": "Stable",
			"texture": preload("res://assets/sprites/interior_stable.png"),
			"inner": Rect2(9, 14, 100, 174),
			"door": Rect2(40, 0, 34, 0),
			"blockers": [
				Rect2(9, 14, 100, 24), Rect2(9, 38, 28, 22), Rect2(73, 40, 36, 20),
				Rect2(9, 68, 32, 120), Rect2(73, 68, 36, 120),
			],
			"spots": {"stalls": Vector2(56, 64), "trough": Vector2(24, 66), "board": Vector2(56, 44)},
			"npcs": [{"sprite": "trough", "at": Vector2(24, 67)}, {"sprite": "signboard", "at": Vector2(56, 45)}],
			"pen": Rect2(50, 90, 14, 84),
		},
		"smithy": {
			"title": "Ronan's Forge",
			"texture": preload("res://assets/sprites/interior_smithy.png"),
			"inner": Rect2(20, 20, 115, 178),
			"door": Rect2(55, 0, 37, 0),
			"blockers": [
				Rect2(20, 20, 42, 73), Rect2(87, 20, 48, 73), Rect2(20, 93, 18, 27),
				Rect2(110, 80, 25, 53), Rect2(50, 115, 50, 28), Rect2(20, 143, 20, 55),
				Rect2(100, 143, 35, 55),
			],
			"spots": {"anvil": Vector2(75, 152)},
			"npcs": [{"sprite": "smith", "at": Vector2(75, 112)}],
		},
	}
	var i := 0
	for key in configs:
		var room := InteriorScript.new()
		room.position = Vector2(2000 + i * 1200, 0)
		add_child(room)
		room.build(configs[key])
		interiors[key] = room
		i += 1


func _physics_process(_delta: float) -> void:
	if location == "outside":
		if Input.is_action_pressed("move_up"):
			for key in doors:
				if player.global_position.distance_to(doors[key]) < 18.0:
					_enter(key)
					return
	elif interiors[location].is_exiting(player.global_position):
		_exit_building()
	_follow_player(false)


## Outdoors the camera follows the farmer, stopping at the edges of the map
## (the HUD bars hang over the screen's top and bottom).
func _follow_player(snap: bool) -> void:
	if location != "outside":
		return
	var size := Vector2(MAP_SIZE) * TILE
	var want := player.global_position - VIEW / 2.0
	want.x = clampf(want.x, 0.0, size.x - VIEW.x)
	want.y = clampf(want.y, -HUD_TOP, size.y - VIEW.y + HUD_BOTTOM)
	camera.position = want if snap else camera.position.lerp(want, 0.2)

func _enter(building: String, announce := true) -> void:
	# Horses only go inside the stable: anywhere else, you leave yours at the door.
	if player.riding():
		var horse: Dictionary = player.get_off()
		if building == "stable":
			horse.erase("outside")
		else:
			horse["outside"] = doors.get(building, player.global_position) + Vector2(34, 26)
			Game.notify("You tie up %s outside." % horse["name"])
		_refresh_animals()
	location = building
	var room = interiors[building]
	if announce:
		Game.notify(room.title)
	player.global_position = room.entry_point()
	player.facing = Vector2.UP
	player.knockback = Vector2.ZERO
	player.indoors = true
	camera.position = room.position
	camera.reset_smoothing()
	_update_tint()


func _exit_building() -> void:
	var door: Vector2 = doors.get(location, Vector2.ZERO)
	if location in construction.buildings:
		door = construction.buildings[location].base + Game.STRUCTURES[location]["door"]
	player.global_position = door + Vector2(0, 22)
	player.facing = Vector2.DOWN
	player.indoors = false
	location = "outside"
	_follow_player(true)
	_update_tint()


## Adds a sprite whose bottom-centre sits at `base` (so y-sorting uses its feet).
func _place(sprite_name: String, base: Vector2, scale_factor := 1.0) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/%s.png" % sprite_name)
	spr.offset = Vector2(0, -spr.texture.get_height() / 2.0)
	spr.position = base
	spr.scale = Vector2.ONE * scale_factor
	world.add_child(spr)
	return spr


func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.position = rect.get_center()
	body.add_child(shape)
	add_child(body)


func _process(delta: float) -> void:
	# The overworld clock is paused while inside a building.
	if location != "outside":
		return
	tick_timer += delta
	while tick_timer >= SECONDS_PER_TICK:
		tick_timer -= SECONDS_PER_TICK
		_advance_clock(10)


func _advance_clock(mins: int) -> void:
	Game.minutes += mins
	if raid_tonight and not raid_warned and Game.minutes >= RAID_WARNING:
		raid_warned = true
		Game.notify("You hear rustling in the woods... protect your crops tonight!")
	if raid_tonight and not raid_started and Game.minutes >= RAID_START:
		raid_started = true
		_start_raid()
	_update_tint()
	if Game.minutes >= Game.DAY_END:
		_end_day("It's midnight... you collapsed from exhaustion.")


func _update_tint() -> void:
	var hour := Game.minutes / 60.0
	var day_col := Color.WHITE
	var dusk := Color(1.0, 0.78, 0.6)
	var night := Color(0.3, 0.33, 0.58)
	if hour < 7.0:
		tint.color = dusk.lerp(day_col, hour - 6.0)
	elif hour < 17.0:
		tint.color = day_col
	elif hour < 19.0:
		tint.color = day_col.lerp(dusk, (hour - 17.0) / 2.0)
	else:
		tint.color = dusk.lerp(night, clampf((hour - 18.5) / 1.5, 0.0, 1.0))
	if location != "outside":
		# Lamps are lit indoors.
		tint.color = tint.color.lerp(Color(1.0, 0.95, 0.85), 0.7)


func _start_raid() -> void:
	var count := mini(2 + Game.day / 3, 8)
	var w := MAP_SIZE.x * TILE
	var h := MAP_SIZE.y * TILE
	for i in count:
		var pos: Vector2
		match rng.randi_range(0, 2):
			0:
				pos = Vector2(TILE + 20, rng.randf_range(250, 420))
			1:
				pos = Vector2(minf(w - TILE - 20, 1250.0), rng.randf_range(250, 400))
			_:
				pos = Vector2(rng.randf_range(300, 780), minf(h - TILE - 24, 860.0))
		var boar := EnemyScript.new()
		boar.farm = farm
		boar.player = player
		boar.position = pos
		boar.speed = 55.0 + Game.day * 2.0
		boar.max_hp = 3 + int((Game.day - 1) / 4.0)  # tougher thieves as the weeks go by
		world.add_child(boar)
	Game.notify("Hooded thieves are raiding the farm! Grab your sword (4)!")


func _on_interact(cell: Vector2i) -> void:
	var pos := player.global_position
	match location:
		"outside":
			if farm.is_ripe(cell):
				var crop: String = farm.harvest(cell)
				Game.produce[crop] += 1
				Game.notify("Harvested a %s! Put it in the shipping bin." % Game.crop_name(crop))
				return
			for key in doors:
				if pos.distance_to(doors[key]) < INTERACT_RANGE * 0.7:
					_enter(key)
					return
			if pos.distance_to(BIN.get_center()) < INTERACT_RANGE + 6:
				_ship_produce()
		"house":
			if pos.distance_to(interiors["house"].spot("bed")) < INTERACT_RANGE + 16:
				if get_tree().get_nodes_in_group("enemies").size() > 0:
					Game.notify("You can't sleep while thieves are on the farm!")
				else:
					_end_day("You slept soundly.")
		"shop":
			if pos.distance_to(interiors["shop"].spot("counter")) < INTERACT_RANGE + 16:
				open_seed_menu()
			else:
				Game.notify("Tessa: \"Come up to the counter if you want seeds!\"")
		"barn", "stable":
			_interact_livestock(location, pos)
		"smithy":
			if pos.distance_to(interiors["smithy"].spot("anvil")) < INTERACT_RANGE + 16:
				open_weapon_menu()
			else:
				Game.notify("Ronan: \"Step up to the anvil if you want to see my wares.\"")


## A barn or stable was finished (door: where it's entered) or wrecked (door: null).
func _on_door_changed(kind: String, door: Variant) -> void:
	if door == null:
		doors.erase(kind)
		if location == kind:
			_exit_building()
	else:
		doors[kind] = door


## E inside the barn or stable: tend the nearest animal, or use the catalog
## board, the trough, the nest box or the hay, whichever is closest.
func _interact_livestock(home: String, pos: Vector2) -> void:
	var room = interiors[home]
	var best := ""
	var best_d := INTERACT_RANGE + 16
	for key in ["board", "trough", "nest", "hay"]:
		if room.spots.has(key) and pos.distance_to(room.spot(key)) < best_d:
			best = key
			best_d = pos.distance_to(room.spot(key))
	var animal: Node = null
	for a in room.get_children():
		if a.is_in_group("animals") and pos.distance_to(a.global_position) < minf(best_d, 40.0):
			animal = a
			best_d = pos.distance_to(a.global_position)
	if animal:
		tend_animal(animal.data)
		return
	match best:
		"board":
			open_livestock_menu()
		"trough":
			feed_animals(home)
		"nest":
			incubate_egg()
		"hay":
			_rest_in_hay()


const ANIMAL_SOUNDS := {"chicken": "clucks", "cow": "moos", "horse": "nickers", "chick": "peeps"}


## E next to an animal: collects its egg or milk, and pets it (once a day
## counts toward its mood). Says how it's feeling.
func tend_animal(a: Dictionary) -> void:
	var parts: Array[String] = []
	if a["ready"] != "":
		var item: String = a["ready"]
		a["ready"] = ""
		Game.produce[item] += 1
		parts.append("Collected %s (%dG)." % [Game.item_name(item).to_lower(), Game.sell_price(item)])
	var sound: String = ANIMAL_SOUNDS[a["kind"] if a["adult"] else "chick"]
	if not a["petted"]:
		a["petted"] = true
		parts.append("You %s %s. It %s happily." % ["brush" if a["kind"] == "horse" else "pet", a["name"], sound])
		for node in get_tree().get_nodes_in_group("animals"):
			if node.data == a:
				node.show_heart()
	if not a["fed"]:
		parts.append("It looks hungry.")
	var level := Game.mood_level(a)
	parts.append("%s %s" % ["♥".repeat(level + 1) + "♡".repeat(Game.MOODS.size() - level - 1), Game.MOODS[level]])
	if not a["adult"]:
		parts.append("(%d fed days until grown)" % (Game.CHICK_GROW_DAYS - a["days"]))
	Game.notify("  ".join(parts))


## Fills the trough: one fodder for each animal here that hasn't eaten today.
func feed_animals(home: String) -> void:
	var hungry := Game.animals_in(home).filter(func(a): return not a["fed"])
	if Game.animals_in(home).is_empty():
		Game.notify("The trough is empty, and so is the %s. Buy animals from the catalog board." % home)
	elif hungry.is_empty():
		Game.notify("Everyone here has eaten today.")
	elif Game.fodder <= 0:
		Game.notify("You're out of fodder. Buy some from the catalog board.")
	else:
		var n := mini(hungry.size(), Game.fodder)
		for i in n:
			hungry[i]["fed"] = true
		Game.fodder -= n
		var left := hungry.size() - n
		Game.notify("Fed %d animal%s. (%d fodder left)%s" % [n, "s" if n > 1 else "", Game.fodder,
			"  %d still hungry!" % left if left > 0 else ""])


## Puts an egg from the basket in the nest box to hatch.
func incubate_egg() -> void:
	var egg := "egg" if Game.produce["egg"] > 0 else "egg_large"
	if Game.produce[egg] <= 0:
		var text := "Put an egg in the nest box and it hatches in %d nights." % Game.EGG_HATCH_DAYS
		if not Game.incubating.is_empty():
			text = "%d egg%s in the nest. The next hatches in %d night%s." % [Game.incubating.size(),
				"s" if Game.incubating.size() > 1 else "", Game.incubating.min(), "s" if Game.incubating.min() > 1 else ""]
		Game.notify(text)
	elif not Game.has_room("barn"):
		Game.notify("The barn is full: no room for another chick.")
	else:
		Game.produce[egg] -= 1
		Game.incubating.append(Game.EGG_HATCH_DAYS)
		Game.notify("You tuck an egg into the nest box. It hatches in %d nights." % Game.EGG_HATCH_DAYS)


## Rebuilds the animals wandering in the barn and stable from Game.animals.
func _refresh_animals() -> void:
	for home in ["barn", "stable"]:
		var room = interiors[home]
		for child in room.get_children():
			if child.is_in_group("animals"):
				room.remove_child(child)
				child.queue_free()
		for a in Game.animals_in(home):
			if a.has("outside") or a == player.mount:
				continue
			var node := AnimalScript.new()
			node.data = a
			node.pen = room.pen_px
			node.player = player
			room.add_child(node)


	# Horses left outside graze on the spot where you got off.
	for child in world.get_children():
		if child.is_in_group("animals"):
			world.remove_child(child)
			child.queue_free()
	for a in Game.animals_in("stable"):
		if a.has("outside") and a != player.mount:
			var node := AnimalScript.new()
			node.data = a
			node.pen = Rect2(a["outside"] - Vector2(8, 3), Vector2(16, 6))
			node.player = player
			world.add_child(node)


## F: get on the nearest horse (in the stable, or one left outside), or get off.
func toggle_ride() -> void:
	if player.riding():
		var horse: Dictionary = player.get_off()
		if location == "outside":
			horse["outside"] = player.global_position
			Game.notify("You get off %s. It grazes here until you come back (F)." % horse["name"])
		else:
			horse.erase("outside")
			Game.notify("You put %s back in its stall." % horse["name"])
		_refresh_animals()
		return
	if location != "outside" and location != "stable":
		return
	var best: Node = null
	var best_d := 44.0
	var nodes: Array = world.get_children() if location == "outside" else interiors["stable"].get_children()
	for node in nodes:
		if node.is_in_group("animals") and node.data["kind"] == "horse":
			var d := player.global_position.distance_to(node.global_position)
			if d < best_d:
				best = node
				best_d = d
	if best == null:
		Game.notify("Stand next to a horse to ride it (F)." if location == "stable" or Game.animals_in("stable").size() > 0
			else "You don't have a horse. Buy one from the catalog board in the stable.")
		return
	var horse: Dictionary = best.data
	if Game.mood_level(horse) == 0:
		Game.notify("%s is too miserable to be ridden. Feed it and brush it (E)." % horse["name"])
		return
	horse.erase("outside")
	player.get_on(horse)
	_refresh_animals()
	Game.notify("You ride %s. Twice as fast! (F to get off)" % horse["name"])


## Overnight every horse goes back to the stable.
func _stable_horses() -> void:
	if player.riding():
		player.get_off()
	for a in Game.animals_in("stable"):
		a.erase("outside")


func open_livestock_menu() -> void:
	player.frozen = true
	hud.livestock_menu.homes = {"barn": doors.has("barn"), "stable": doors.has("stable")}
	hud.livestock_menu.open()


func open_seed_menu() -> void:
	player.frozen = true
	hud.seed_menu.open()


func open_weapon_menu() -> void:
	player.frozen = true
	hud.weapon_menu.open()


func _rest_in_hay() -> void:
	if rested_today:
		Game.notify("You already had a rest in the hay today.")
	elif Game.health >= Game.max_health:
		Game.notify("The hay looks comfy. Come back when you need a breather.")
	else:
		rested_today = true
		Game.health = Game.max_health
		Game.notify("You rest in the soft hay. Health restored!")


func _ship_produce() -> void:
	if Game.produce_count() == 0:
		Game.notify("Shipping bin: put crops, eggs and milk here. They sell overnight.")
		return
	var value := 0
	for crop in Game.produce:
		value += Game.produce[crop] * Game.sell_price(crop)
		Game.produce[crop] = 0
	Game.shipped_value += value
	Game.notify("Shipped goods worth %dG. Payment arrives tomorrow morning." % value)


func _on_player_died() -> void:
	var lost := Game.gold / 5
	Game.gold -= lost
	_end_day("You were knocked out! Someone carried you home. Lost %dG." % lost)


func _end_day(reason: String) -> void:
	# Raiders still around overnight each eat one crop before leaving.
	var boars := get_tree().get_nodes_in_group("enemies")
	var eaten := 0
	for boar in boars:
		var cell: Variant = farm.nearest_crop(boar.global_position)
		if cell != null:
			farm.destroy_crop(cell)
			eaten += 1
		boar.queue_free()

	farm.advance_day()
	woodland.new_day(_tree_spot_blocked)
	quarry.new_day(_tree_spot_blocked)
	_stable_horses()
	var herd := Game.animals_new_day(raid_started)
	_refresh_animals()
	Game.day += 1
	Game.minutes = Game.DAY_START
	Game.health = Game.max_health
	var earned := Game.shipped_value
	Game.gold += earned
	Game.shipped_value = 0
	tick_timer = 0.0
	rested_today = false
	_enter("house", false)
	player.global_position = interiors["house"].spot("wake")
	player.facing = Vector2.DOWN

	raid_tonight = Game.day >= 2 and (Game.day % 3 == 0 or rng.randf() < 0.3)
	raid_warned = false
	raid_started = false
	_update_tint()

	var text := "%s Day %d." % [reason, Game.day]
	if earned > 0:
		text += " Shipping earned %dG." % earned
	if eaten > 0:
		text += " Thieves stole %d crop(s) overnight." % eaten
	if herd["made"] > 0:
		text += " Your animals left %d egg(s)/milk to collect." % herd["made"]
	if herd["hatched"] > 0:
		text += " %d chick(s) hatched!" % herd["hatched"]
	if herd["grown"] > 0:
		text += " %d chick(s) grew up." % herd["grown"]
	if herd["hungry"] > 0:
		text += " %d animal(s) went hungry." % herd["hungry"]
	if herd["upset"] > 0:
		text += " %d animal(s) are too upset to give anything." % herd["upset"]
	Game.notify(text)


## A sapling can't sprout under a fence or building, or on top of the farmer.
func _tree_spot_blocked(spot: Vector2) -> bool:
	var cell := Vector2i((spot - Vector2(0, 1)) / TILE)
	var tilled: bool = farm.tiles.has(cell) and farm.tiles[cell]["tilled"]
	return tilled or fences.has_fence(cell) or construction.structure_at(spot) != null or (location == "outside" and player.global_position.distance_to(spot) < 24.0)


func _draw() -> void:
	var size := Vector2(MAP_SIZE) * TILE
	draw_texture_rect(GRASS, Rect2(Vector2.ZERO, size), true)
	for path in PATHS:
		draw_texture_rect(DIRT, path, true)
