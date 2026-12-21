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
const INTERACT_RANGE := 44.0
## Dirt roads: the lane past the house (east to the town road) and the road south.
const PATHS := [Rect2(110, 198, 1810, 24), Rect2(1000, 222, 24, 960), Rect2(1024, 1158, 500, 24)]
## The farm's east edge opens onto the road to town between these heights.
const FARM_EXIT := Vector2(170, 250)

## The town: its own map, laid out below the farm in world space (the screen
## changes when you walk off the farm's east road).
const TOWN_ORIGIN := Vector2(0, 1700)
const TOWN_SIZE := Vector2i(40, 28)
## Town roads and the cobbled square, relative to TOWN_ORIGIN.
const TOWN_PATHS := [Rect2(0, 404, 1280, 28), Rect2(628, 552, 24, 168), Rect2(96, 720, 1088, 24)]
const TOWN_SQUARE := Rect2(560, 432, 160, 120)
## The road comes in from the farm on the town's west edge, between these heights.
const TOWN_GATE := Vector2(384, 452)
## Bottom-centre of each town building that bandits can wreck, relative to TOWN_ORIGIN.
const TOWN_BUILDINGS := {
	"inn": Vector2(520, 400), "church": Vector2(800, 400), "windmill": Vector2(980, 400),
	"cottage_west": Vector2(300, 716), "cottage_east": Vector2(980, 716),
}
const SHOP_BASE := TOWN_ORIGIN + Vector2(330, 400)
const SHOP := Rect2(SHOP_BASE + Vector2(-58, -150), Vector2(116, 128))
const SHOP_DOOR := SHOP_BASE + Vector2(-4, -16)
const SMITHY_BASE := TOWN_ORIGIN + Vector2(150, 400)
const SMITHY := Rect2(SMITHY_BASE + Vector2(-46, -136), Vector2(94, 112))
const SMITHY_DOOR := SMITHY_BASE + Vector2(14, -14)
const INN_PRICE := 30
## The seed shop and the forge close at 18:00 (their keepers live upstairs).
const SHOP_CLOSE := 18 * 60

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
const TownsfolkScript := preload("res://scripts/townsfolk.gd")
const StoryScript := preload("res://scripts/story.gd")
const StoryData := preload("res://scripts/story_data.gd")
const TownsfolkData := preload("res://scripts/townsfolk_data.gd")
const GRASS := preload("res://assets/sprites/grass.png")
const COBBLE := preload("res://assets/sprites/cobble.png")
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
## Tonight's scripted town raid (an entry of Game.TOWN_RAIDS), or {} for none.
var town_raid: Dictionary = {}
var town_raid_warned := false
var town_raid_started := false
## Set once the bandits of tonight's raid have all been driven off.
var town_raid_cleared := false
var townsfolk: Node
var story: Node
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
## This season's grass (loaded outside _draw so it's ready to draw), drawn by
## its own layer so the season shader only touches the grass, not the roads.
var grass_tex: Texture2D = GRASS
var grass_layer: Node2D


func _ready() -> void:
	rng.randomize()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	_setup_input()

	grass_layer = Node2D.new()
	grass_layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	grass_layer.draw.connect(_draw_grass)
	add_child(grass_layer)
	var roads := Node2D.new()
	roads.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	roads.draw.connect(_draw_roads.bind(roads))
	add_child(roads)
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
	for kind in TOWN_BUILDINGS:
		var b: Node = construction.add_town_building(kind, TOWN_ORIGIN + TOWN_BUILDINGS[kind])
		doors[kind] = b.door_position()
	townsfolk = TownsfolkScript.new()
	add_child(townsfolk)
	townsfolk.setup(self)
	story = StoryScript.new()
	add_child(story)
	story.setup(self)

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
	hud.dialogue.closed.connect(func(): player.frozen = false)
	hud.livestock_menu.animals_changed.connect(_refresh_animals)

	_enter("house", false)
	player.global_position = interiors["house"].spot("wake")
	player.facing = Vector2.DOWN
	_update_tint()
	_apply_season()
	Game.notify.call_deferred("Day 1. Till soil, plant and water daily. Shops are in town: follow the lane east. Sleep in bed with E.")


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
	# The east edge has a gap where the road leaves for town.
	_add_wall(Rect2(w - TILE, 0, TILE, FARM_EXIT.x))
	_add_wall(Rect2(w - TILE, FARM_EXIT.y, TILE, h - FARM_EXIT.y))

	_place("crate", BIN_BASE, 1.3)
	_add_wall(BIN)
	_place("barrel", Vector2(546, 190))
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
		if y < FARM_EXIT.x - 10 or y > FARM_EXIT.y + 70:
			_place("tree_pine_small" if (y / 44) % 3 == 0 else "tree_round", Vector2(w - 14, y))
		y += 44
	_build_east_and_south()
	_place("signboard", Vector2(1860, 196))
	_build_town()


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


## The town map: shops, the inn, chapel, windmill and cottages around a square.
## (The buildings bandits can wreck are added in _ready, once construction exists.)
func _build_town() -> void:
	var o := TOWN_ORIGIN
	var w := TOWN_SIZE.x * TILE
	var h := TOWN_SIZE.y * TILE
	_add_wall(Rect2(o.x, o.y, w, TILE))
	_add_wall(Rect2(o.x, o.y + h - TILE, w, TILE))
	_add_wall(Rect2(o.x + w - TILE, o.y, TILE, h))
	_add_wall(Rect2(o.x, o.y, TILE, TOWN_GATE.x))
	_add_wall(Rect2(o.x, o.y + TOWN_GATE.y, TILE, h - TOWN_GATE.y))
	var x := 10
	while x < w:
		_place("tree_pine_small" if (x / 40) % 2 == 0 else "tree_round", o + Vector2(x, 34))
		_place("tree_round" if (x / 44) % 2 == 0 else "tree_small", o + Vector2(x + 10, h))
		x += 42
	var y := 80
	while y < h:
		if y < TOWN_GATE.x - 10 or y > TOWN_GATE.y + 60:
			_place("tree_pine_small", o + Vector2(14, y))
		_place("tree_pine_small" if (y / 44) % 3 == 0 else "tree_round", o + Vector2(w - 14, y))
		y += 44

	_place("shop", SHOP_BASE)
	_add_wall(SHOP)
	_place("blacksmith", SMITHY_BASE)
	_add_wall(SMITHY)
	_place("signboard", o + Vector2(60, 470))
	_place("well", o + Vector2(640, 530))
	_add_wall(Rect2(o + Vector2(620, 508), Vector2(40, 24)))
	_place("signboard", o + Vector2(700, 470))
	for lx in [240, 440, 600, 700, 880, 1080]:
		_place("lamp", o + Vector2(lx, 468))
	for p in [Vector2(410, 704), Vector2(860, 706), Vector2(1110, 400), Vector2(1160, 704), Vector2(200, 560)]:
		_place("barrel" if int(p.x) % 3 == 0 else "crate", o + p)
	var flowers := [Vector2(120, 600), Vector2(470, 600), Vector2(800, 600), Vector2(1100, 560),
		Vector2(220, 820), Vector2(640, 820), Vector2(1050, 820), Vector2(1180, 200)]
	for i in flowers.size():
		_place(["flowers_a", "flowers_b", "flower_bush"][i % 3], o + flowers[i])
	for p in [Vector2(1150, 300), Vector2(90, 760), Vector2(500, 830), Vector2(760, 830), Vector2(1200, 600)]:
		_place("bush" if int(p.x) % 2 == 0 else "bush_round", o + p)
	_place("tree_big", o + Vector2(1170, 520))
	_add_wall(Rect2(o + Vector2(1158, 502), Vector2(24, 18)))
	# Trees behind the north row and along the south edge (decoration only).
	var trees := [Vector2(240, 190), Vector2(660, 150), Vector2(1080, 170), Vector2(1200, 120), Vector2(90, 150),
		Vector2(420, 120), Vector2(170, 860), Vector2(400, 880), Vector2(860, 870), Vector2(1130, 860), Vector2(1220, 760)]
	for i in trees.size():
		_place(["tree_round", "tree_pine", "tree_small"][i % 3], o + trees[i])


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
		},
		"inn": {
			"title": "The Inn",
			"texture": preload("res://assets/sprites/interior_inn.png"),
			"inner": Rect2(10, 8, 116, 192),
			"door": Rect2(52, 0, 38, 0),
			"blockers": [
				Rect2(10, 8, 116, 62), Rect2(36, 100, 64, 58), Rect2(10, 162, 36, 38),
				Rect2(98, 162, 28, 38), Rect2(112, 92, 14, 46),
			],
			"spots": {"bed": Vector2(68, 76)},
		},
		"church": {
			"title": "Chapel",
			"texture": preload("res://assets/sprites/interior_church.png"),
			"inner": Rect2(10, 15, 103, 185),
			"door": Rect2(45, 0, 36, 0),
			"blockers": [
				Rect2(10, 15, 103, 82), Rect2(12, 108, 36, 22), Rect2(76, 108, 36, 22),
				Rect2(12, 143, 36, 22), Rect2(76, 143, 36, 22),
			],
			"spots": {"altar": Vector2(61, 104)},
		},
		"windmill": {
			"title": "Windmill",
			"texture": preload("res://assets/sprites/interior_mill.png"),
			"inner": Rect2(10, 8, 94, 182),
			"door": Rect2(38, 0, 37, 0),
			"blockers": [
				Rect2(10, 8, 94, 50), Rect2(10, 58, 28, 38), Rect2(10, 100, 40, 36),
				Rect2(76, 58, 28, 74), Rect2(64, 108, 26, 26), Rect2(10, 150, 30, 26),
				Rect2(73, 150, 31, 26),
			],
			"spots": {"oven": Vector2(30, 64)},
		},
	}
	for kind in ["cottage_west", "cottage_east"]:
		configs[kind] = {
			"title": Game.STRUCTURES[kind]["name"],
			"texture": preload("res://assets/sprites/interior_cottage.png"),
			"inner": Rect2(10, 8, 121, 170),
			"door": Rect2(57, 0, 36, 0),
			"blockers": [
				Rect2(10, 8, 121, 26), Rect2(10, 8, 40, 62), Rect2(98, 8, 33, 42),
				Rect2(52, 88, 54, 36), Rect2(110, 62, 21, 64), Rect2(10, 105, 20, 30),
				Rect2(10, 150, 30, 28), Rect2(99, 150, 32, 28),
			],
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
	if location == "outside" and player.global_position.x > MAP_SIZE.x * TILE - 12:
		go_to_town()
	elif location == "town" and player.global_position.x < TOWN_ORIGIN.x + 12:
		go_to_farm()
	if outdoors():
		if Input.is_action_pressed("move_up"):
			for key in doors:
				if player.global_position.distance_to(doors[key]) < 18.0:
					_enter(key)
					return
	elif interiors[location].is_exiting(player.global_position):
		_exit_building()
	_follow_player(false)


## True on the farm or in town (not inside a building).
func outdoors() -> bool:
	return location == "outside" or location == "town"


## Walks off the farm's east road into town (a horse you're riding comes too).
func go_to_town() -> void:
	location = "town"
	player.area = "town"
	player.global_position = TOWN_ORIGIN + Vector2(44, (TOWN_GATE.x + TOWN_GATE.y) / 2.0)
	player.facing = Vector2.RIGHT
	player.knockback = Vector2.ZERO
	_follow_player(true)
	camera.reset_smoothing()
	Game.notify("Town")
	_check_scenes()


## Walks back down the west road to the farm.
func go_to_farm() -> void:
	location = "outside"
	player.area = "farm"
	player.global_position = Vector2(MAP_SIZE.x * TILE - 44, (FARM_EXIT.x + FARM_EXIT.y) / 2.0)
	player.facing = Vector2.LEFT
	player.knockback = Vector2.ZERO
	_follow_player(true)
	camera.reset_smoothing()
	Game.notify("Your farm")
	_check_scenes()


## Outdoors the camera follows the farmer, stopping at the edges of the farm or
## town map (the HUD bars hang over the screen's top and bottom).
func _follow_player(snap: bool) -> void:
	if not outdoors():
		return
	var top_left := Vector2.ZERO
	var size := Vector2(MAP_SIZE) * TILE
	if location == "town":
		top_left = TOWN_ORIGIN
		size = Vector2(TOWN_SIZE) * TILE
	var want := player.global_position - VIEW / 2.0
	want.x = clampf(want.x, top_left.x, top_left.x + size.x - VIEW.x)
	want.y = clampf(want.y, top_left.y - HUD_TOP, top_left.y + size.y - VIEW.y + HUD_BOTTOM)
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
	_check_scenes()


func _exit_building() -> void:
	var door: Vector2 = doors.get(location, Vector2.ZERO)
	if location in construction.buildings:
		door = construction.buildings[location].base + Game.STRUCTURES[location]["door"]
	player.global_position = door + Vector2(0, 22)
	player.facing = Vector2.DOWN
	player.indoors = false
	location = "town" if door.y >= TOWN_ORIGIN.y else "outside"
	player.area = "town" if location == "town" else "farm"
	_follow_player(true)
	_update_tint()
	_check_scenes()


## Adds a sprite whose bottom-centre sits at `base` (so y-sorting uses its feet).
func _place(sprite_name: String, base: Vector2, scale_factor := 1.0) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/%s.png" % sprite_name)
	spr.offset = Vector2(0, -spr.texture.get_height() / 2.0)
	spr.position = base
	spr.scale = Vector2.ONE * scale_factor
	# Trees, bushes and flowers change with the seasons.
	if sprite_name.begins_with("tree_") or sprite_name.begins_with("bush") or sprite_name.begins_with("flower"):
		spr.add_to_group("seasonal")
		spr.set_meta("sprite", sprite_name)
		spr.texture = Game.season_texture(sprite_name)
		spr.material = Game.season_material_for(sprite_name)
	world.add_child(spr)
	return spr


## Updates the grass, trees, bushes and flowers for the current season.
func _apply_season() -> void:
	for spr in get_tree().get_nodes_in_group("seasonal"):
		var sprite_name: String = spr.get_meta("sprite")
		spr.texture = Game.season_texture(sprite_name)
		spr.material = Game.season_material_for(sprite_name)
	for t in get_tree().get_nodes_in_group("trees"):
		t.refresh_look()
	grass_tex = Game.season_texture("grass")
	grass_layer.material = Game.season_material_for("grass")
	grass_layer.queue_redraw()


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
	# The overworld clock is paused while inside a building, and while talking.
	if not outdoors() or hud.dialogue.visible:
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
	if not town_raid.is_empty() and not town_raid_warned and Game.minutes >= RAID_WARNING:
		town_raid_warned = true
		Game.notify(town_raid["warning"])
	if not town_raid.is_empty() and not town_raid_started and Game.minutes >= RAID_START:
		town_raid_started = true
		_start_town_raid()
	if outdoors():
		_check_scenes()
	if town_raid_started and not town_raid_cleared and not townsfolk.raid_on():
		town_raid_cleared = true
		if town_raid.has("id"):
			Game.raids_beaten.append(town_raid["id"])
		townsfolk.thank_defender()
		Game.notify("The bandits are gone! The town is safe, and the townsfolk are grateful.")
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
	if not outdoors():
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


## Sets up a town raid event for tonight (story code can call this; the
## TOWN_RAIDS table schedules the rest by day). Returns false if it can't:
## it already happened, or it's too late tonight.
func trigger_town_raid(event: Dictionary) -> bool:
	if event["id"] in Game.events_done or Game.minutes >= RAID_START:
		return false
	town_raid = event
	town_raid_warned = false
	town_raid_started = false
	town_raid_cleared = false
	# The farm is left alone on a night the town is hit.
	raid_tonight = false
	if Game.minutes >= RAID_WARNING:
		town_raid_warned = true
		Game.notify(event["warning"])
	return true


## The town raid event scheduled for `day`, or {}.
func _town_raid_on(day: int) -> Dictionary:
	for event in Game.TOWN_RAIDS:
		if event["day"] > 0 and event["day"] == day and not event["id"] in Game.events_done:
			return event
	return {}


## Bandits come into town from the west road, the east side and the south.
func _start_town_raid() -> void:
	Game.events_done.append(town_raid["id"])
	Game.last_town_raid_day = Game.day
	var count: int = town_raid["bandits"]
	var o := TOWN_ORIGIN
	var w := TOWN_SIZE.x * TILE
	var h := TOWN_SIZE.y * TILE
	for i in count:
		var pos: Vector2
		match rng.randi_range(0, 2):
			0:
				pos = o + Vector2(TILE + 20, rng.randf_range(TOWN_GATE.x + 10, TOWN_GATE.y - 10))
			1:
				pos = o + Vector2(w - TILE - 30, rng.randf_range(430, 520))
			_:
				pos = o + Vector2(rng.randf_range(200, 1080), h - TILE - 30)
		var bandit := EnemyScript.new()
		bandit.mode = "town"
		bandit.farm = farm
		bandit.player = player
		bandit.position = pos
		bandit.speed = 55.0 + Game.day * 2.0
		bandit.max_hp = town_raid["hp"] if town_raid["hp"] > 0 else 3 + int((Game.day - 1) / 4.0)
		bandit.targets = town_raid["targets"]
		world.add_child(bandit)
	Game.notify(town_raid["arrive"])


func _on_interact(cell: Vector2i) -> void:
	var pos := player.global_position
	# Shopkeepers are behind their counters: talk to them from the counter.
	if location == "shop" and pos.distance_to(interiors["shop"].spot("counter")) < INTERACT_RANGE + 16:
		if townsfolk.at_place("tessa", "shop_counter") and Game.minutes < SHOP_CLOSE:
			talk("tessa")
		else:
			Game.notify("The shop is closed. Tessa opens it from 6:00 to 18:00.")
		return
	if location == "smithy" and pos.distance_to(interiors["smithy"].spot("anvil")) < INTERACT_RANGE + 16:
		if townsfolk.at_place("ronan", "forge") and Game.minutes < SHOP_CLOSE:
			talk("ronan")
		else:
			Game.notify("The forge is cold. Ronan works here from 6:00 to 18:00.")
		return
	var person: Node2D = townsfolk.person_near(pos, 44.0 if outdoors() else 64.0)
	if person:
		talk(person.id)
		return
	match location:
		"outside", "town":
			if location == "outside" and farm.is_ripe(cell):
				var crop: String = farm.harvest(cell)
				Game.produce[crop] += 1
				Game.notify("Harvested a %s! Put it in the shipping bin." % Game.crop_name(crop))
				return
			for key in doors:
				if pos.distance_to(doors[key]) < INTERACT_RANGE * 0.7:
					_enter(key)
					return
			if location == "outside" and pos.distance_to(BIN.get_center()) < INTERACT_RANGE + 6:
				_ship_produce()
		"house":
			if pos.distance_to(interiors["house"].spot("bed")) < INTERACT_RANGE + 16:
				if get_tree().get_nodes_in_group("enemies").size() > 0:
					Game.notify("You can't sleep while thieves are about!")
				else:
					_end_day("You slept soundly.")
		"shop":
			Game.notify("Come up to the counter to buy seeds.")
		"barn", "stable":
			_interact_livestock(location, pos)
		"smithy":
			Game.notify("Step up to the anvil to see Ronan's wares.")
		"inn":
			if pos.distance_to(interiors["inn"].spot("bed")) < INTERACT_RANGE + 20:
				_rest_at_inn()
			else:
				Game.notify("The inn smells of stew. The beds are along the back wall (%dG to rest)." % INN_PRICE)
		"church":
			Game.notify("The chapel is quiet. You sit a moment, and feel a little calmer.")
		"windmill":
			Game.notify("Flour dust hangs in the air, and the oven is still warm. Nobody's working today.")
		"cottage_west":
			Game.notify("Lila's cottage. Herb pots line every shelf.")
		"cottage_east":
			Game.notify("The east cottage is empty. Maybe someone will move in one day.")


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
		if outdoors():
			horse["outside"] = player.global_position
			Game.notify("You get off %s. It grazes here until you come back (F)." % horse["name"])
		else:
			horse.erase("outside")
			Game.notify("You put %s back in its stall." % horse["name"])
		_refresh_animals()
		return
	if not outdoors() and location != "stable":
		return
	var best: Node = null
	var best_d := 44.0
	var nodes: Array = world.get_children() if outdoors() else interiors["stable"].get_children()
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


## Talks to a townsperson: their line for today (counts toward friendship
## once a day), then choices: give a gift, shop (when at their counter), leave.
func talk(id: String) -> void:
	var npc: Node2D = townsfolk.people[id]
	npc.face(player.global_position)
	var line: String = townsfolk.line_for(id)
	if not id in Game.met:
		Game.met.append(id)
	Game.chat(id)
	player.frozen = true
	_show_talk_page(id, line)


func _show_talk_page(id: String, text: String) -> void:
	var who: Dictionary = TownsfolkData.PEOPLE[id]
	var opts: Array = []
	if not id in Game.gifted_today:
		opts.append({"label": "Give a gift", "action": _show_gift_page.bind(id)})
	if who["work"] == "seeds" and townsfolk.at_place(id, "shop_counter") and Game.minutes < SHOP_CLOSE:
		opts.append({"label": "Buy seeds", "action": func(): hud.dialogue.close(); open_seed_menu()})
	if who["work"] == "weapons" and townsfolk.at_place(id, "forge") and Game.minutes < SHOP_CLOSE:
		opts.append({"label": "See weapons", "action": func(): hud.dialogue.close(); open_weapon_menu()})
	opts.append({"label": "Goodbye", "action": hud.dialogue.close})
	hud.dialogue.show_page(_page(id, text, opts))


func _page(id: String, text: String, opts: Array) -> Dictionary:
	return {"name": TownsfolkData.PEOPLE[id]["name"], "portrait": load("res://assets/sprites/portrait_%s.png" % id),
		"hearts": Game.hearts(id), "text": text, "options": opts}


## Choose something from the basket to give.
func _show_gift_page(id: String) -> void:
	var opts: Array = []
	for item in Game.produce:
		if Game.produce[item] > 0 and opts.size() < 6:
			opts.append({"label": "%s (%d)" % [Game.item_name(item), Game.produce[item]], "action": give_gift.bind(id, item)})
	var text := "What would you like to give %s?" % TownsfolkData.PEOPLE[id]["name"]
	if opts.is_empty():
		text = "Your basket is empty. Harvest crops or collect eggs and milk to give as gifts."
	opts.append({"label": "Back", "action": _show_talk_page.bind(id, townsfolk.line_for(id))})
	hud.dialogue.show_page(_page(id, text, opts))


func give_gift(id: String, item: String) -> void:
	var reaction := Game.give_gift(id, item, TownsfolkData.PEOPLE)
	if reaction == "":
		return
	hud.dialogue.show_page(_page(id, townsfolk.gift_line(id, reaction),
		[{"label": "Goodbye", "action": hud.dialogue.close}]))


## Starts a heart event if one is ready here (and nothing else is on screen).
func _check_scenes() -> void:
	if hud.dialogue.visible or hud.seed_menu.visible or hud.weapon_menu.visible or hud.livestock_menu.visible:
		return
	# The main story comes first; heart events wait for a quieter moment.
	var beat: Dictionary = story.ready_beat(location, player.global_position)
	if not beat.is_empty():
		play_story_beat(beat)
		return
	var ev: Dictionary = townsfolk.heart_event_for(location, player.global_position)
	if not ev.is_empty():
		play_heart_event(ev)


## Plays a heart event: its lines one page at a time, then the choice, then
## their reply (and any reward).
func play_heart_event(ev: Dictionary) -> void:
	Game.heart_event_today = true
	Game.notify("%s ♥ %d" % [TownsfolkData.PEOPLE[ev["person"]]["name"], ev["hearts"]])
	play_scene({"lines": ev["lines"], "choice": ev["choice"], "person": ev["person"],
		"reply_by": ev["person"], "finish": _finish_heart_event.bind(ev)})


func _finish_heart_event(choice: Array, ev: Dictionary) -> String:
	Game.heart_events_done.append(ev["id"])
	Game.add_friendship(ev["person"], choice[2])
	var text: String = choice[1]
	if ev.has("reward"):
		text += "\n\n" + _give_reward(ev["reward"])
	return text


## Plays a story beat from story_data.gd. It counts as played once the scene
## ends (leaving with Esc halfway lets it play again later).
func play_story_beat(beat: Dictionary) -> void:
	var reply_by: String = beat.get("reply_by", "")
	if reply_by == "":
		for line in beat["lines"]:
			if line[0] != "you":
				reply_by = line[0]
	var person: String = beat.get("when", {}).get("present", "")
	play_scene({"lines": beat["lines"], "choice": beat.get("choice", []), "person": person,
		"reply_by": reply_by, "finish": _finish_story_beat.bind(beat)})


func _finish_story_beat(choice: Array, beat: Dictionary) -> String:
	Game.story_done[beat["id"]] = Game.day
	var text: String = choice[1] if not choice.is_empty() else ""
	var results: Array[String] = []
	for effects in [beat.get("effects", {}), choice[2] if not choice.is_empty() else {}]:
		var r := apply_story_effects(effects)
		if r != "":
			results.append(r)
	if not results.is_empty():
		text += ("\n\n" if text != "" else "") + "\n".join(results)
	return text


## Applies a story beat's effects. Returns a line describing what changed
## for the player ("" if nothing worth showing).
func apply_story_effects(effects: Dictionary) -> String:
	var shown: Array[String] = []
	for f in effects.get("flags", []):
		if not f in Game.flags:
			Game.flags.append(f)
	for person in effects.get("friendship", {}):
		Game.add_friendship(person, effects["friendship"][person])
	if effects.has("town_raid"):
		var event := Game.town_raid_event(effects["town_raid"])
		if not event.is_empty():
			trigger_town_raid(event)
	var reward := {}
	for key in ["gold", "heal", "seeds", "weapon", "shield"]:
		if effects.has(key):
			reward[key] = effects[key]
	if not reward.is_empty():
		shown.append(_give_reward(reward))
	if effects.has("objective"):
		Game.objective = effects["objective"]
		if Game.objective != "":
			shown.append("New goal: " + Game.objective)
	return "\n".join(shown)


## Plays a scene: lines one page at a time (E for the next), then an optional
## choice. scene: {lines, choice, person (who turns to face you), reply_by,
## finish: Callable(choice: Array) -> String (text for the last page)}.
func play_scene(scene: Dictionary) -> void:
	player.frozen = true
	var person: String = scene.get("person", "")
	if person != "":
		townsfolk.people[person].face(player.global_position)
	_scene_page(scene, 0)


func _scene_page(scene: Dictionary, i: int) -> void:
	var lines: Array = scene["lines"]
	var opts: Array = []
	if i < lines.size() - 1:
		opts.append({"label": "Next", "action": _scene_page.bind(scene, i + 1)})
	elif not scene.get("choice", []).is_empty():
		for c in scene["choice"]:
			opts.append({"label": c[0], "action": _scene_end.bind(scene, c)})
	else:
		opts.append({"label": "Next", "action": _scene_end.bind(scene, [])})
	hud.dialogue.show_page(_speaker_page(lines[i][0], scene.get("person", ""), lines[i][1], opts))


func _scene_end(scene: Dictionary, choice: Array) -> void:
	var finish: Callable = scene["finish"]
	var text: String = finish.call(choice)
	if text == "":
		hud.dialogue.close()
		return
	var speaker: String = scene.get("reply_by", "") if not choice.is_empty() else "narrator"
	hud.dialogue.show_page(_speaker_page(speaker if speaker != "" else "narrator", "", text,
		[{"label": "Goodbye" if not choice.is_empty() else "Close", "action": hud.dialogue.close}]))


func _speaker_page(speaker: String, person: String, text: String, opts: Array) -> Dictionary:
	if speaker == "":
		speaker = person
	if speaker == "you":
		return {"name": "You", "portrait": load("res://assets/sprites/portrait_player.png"), "hearts": -1,
			"text": text, "options": opts}
	if StoryData.SPEAKERS.has(speaker):
		var sp: Dictionary = StoryData.SPEAKERS[speaker]
		var tex: Texture2D = load(sp["portrait"]) if sp["portrait"] != "" else null
		return {"name": sp["name"], "portrait": tex, "hearts": -1, "text": text, "options": opts}
	return _page(speaker, text, opts)


## Hands over a heart event's reward. Returns what you got, for the chat box.
func _give_reward(reward: Dictionary) -> String:
	var got: Array[String] = []
	if reward.has("gold"):
		Game.gold += reward["gold"]
		got.append("%dG" % reward["gold"])
	if reward.get("heal", false):
		Game.health = Game.max_health
		got.append("your health restored")
	if reward.has("seeds"):
		for crop in reward["seeds"]:
			Game.seeds[crop] += reward["seeds"][crop]
		got.append("seeds (" + ", ".join(reward["seeds"].keys().map(
			func(c): return "%d %s" % [reward["seeds"][c], Game.crop_name(c)])) + ")")
	if reward.has("weapon"):
		var w: String = reward["weapon"]
		if w in Game.owned_weapons:
			Game.gold += 300
			got.append("300G (you already had a %s)" % Game.WEAPONS[w]["name"])
		else:
			Game.owned_weapons.append(w)
			Game.weapon = w
			got.append("a %s (equipped)" % Game.WEAPONS[w]["name"])
	if reward.has("shield"):
		var sh: String = reward["shield"]
		if sh in Game.owned_shields:
			Game.gold += 500
			got.append("500G (you already had a %s)" % Game.SHIELDS[sh]["name"])
		else:
			Game.owned_shields.append(sh)
			Game.shield = sh
			got.append("a %s (equipped)" % Game.SHIELDS[sh]["name"])
	return "You received " + ", ".join(got) + "!"


## Pay to rest in one of the inn's beds: health restored (the day goes on).
func _rest_at_inn() -> void:
	if Game.health >= Game.max_health:
		Game.notify("You're not tired. Come back when you need a rest (%dG)." % INN_PRICE)
	elif Game.gold < INN_PRICE:
		Game.notify("A rest at the inn costs %dG (you have %dG)." % [INN_PRICE, Game.gold])
	else:
		Game.gold -= INN_PRICE
		Game.health = Game.max_health
		Game.notify("You rest in a soft inn bed. Health restored! (-%dG)" % INN_PRICE)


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
	# Bandits still in town each wreck a building on their way out.
	var boars := get_tree().get_nodes_in_group("enemies")
	var eaten := 0
	var wrecked := 0
	for boar in boars:
		if boar.mode == "town":
			var b: Node = boar.nearest_building(boar.global_position)
			if b:
				b.damage(b.hp)
				wrecked += 1
		else:
			var cell: Variant = farm.nearest_crop(boar.global_position)
			if cell != null:
				farm.destroy_crop(cell)
				eaten += 1
		boar.remove_from_group("enemies")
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
	Game.shipped_total += earned
	Game.shipped_value = 0
	tick_timer = 0.0
	rested_today = false
	Game.talked_today.clear()
	Game.gifted_today.clear()
	Game.heart_event_today = false
	_enter("house", false)
	player.global_position = interiors["house"].spot("wake")
	player.facing = Vector2.DOWN

	raid_tonight = Game.day >= 2 and (Game.day % 3 == 0 or rng.randf() < 0.3)
	raid_warned = false
	raid_started = false
	town_raid = {}
	town_raid_cleared = false
	var event := _town_raid_on(Game.day)
	if not event.is_empty():
		trigger_town_raid(event)
	townsfolk.place_everyone()
	_update_tint()

	var text := "%s %s." % [reason, Game.date_text()]
	if Game.day_of_season() == 1:
		var withered: int = farm.wither_out_of_season()
		_apply_season()
		text = "%s has arrived! %s" % [Game.season().capitalize(), text]
		if Game.season() == "winter":
			text += " Nothing grows in winter."
		if withered > 0:
			text += " %d out-of-season crop(s) withered." % withered
	if earned > 0:
		text += " Shipping earned %dG." % earned
	if eaten > 0:
		text += " Thieves stole %d crop(s) overnight." % eaten
	if wrecked > 0:
		text += " Bandits wrecked %d building(s) in town overnight." % wrecked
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


func _draw_grass() -> void:
	grass_layer.draw_texture_rect(grass_tex, Rect2(Vector2.ZERO, Vector2(MAP_SIZE) * TILE), true)
	grass_layer.draw_texture_rect(grass_tex, Rect2(TOWN_ORIGIN, Vector2(TOWN_SIZE) * TILE), true)


func _draw_roads(layer: Node2D) -> void:
	for path in PATHS:
		layer.draw_texture_rect(DIRT, path, true)
	for path in TOWN_PATHS:
		layer.draw_texture_rect(DIRT, Rect2(TOWN_ORIGIN + path.position, path.size), true)
	layer.draw_texture_rect(COBBLE, Rect2(TOWN_ORIGIN + TOWN_SQUARE.position, TOWN_SQUARE.size), true)
