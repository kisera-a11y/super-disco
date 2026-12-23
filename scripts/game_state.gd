extends Node
## Global game state (autoloaded as `Game`): calendar, money, inventory, health.

signal message(text: String)
## The player switched between keyboard and controller (hints change to match).
signal input_device_changed

## Crops, cheapest first. `stages` = number of growth sprites (crop_<id>_<n>.png),
## from seed to ripe. `days` = watered days until ripe.
## `seasons`: when a crop can be planted and grow. Out of season it withers.
const CROPS := {
	"turnip": {"name": "Turnip", "seed_cost": 20, "sell": 60, "days": 3, "stages": 5, "seasons": ["spring", "fall"]},
	"carrot": {"name": "Carrot", "seed_cost": 30, "sell": 85, "days": 4, "stages": 5, "seasons": ["fall"]},
	"potato": {"name": "Potato", "seed_cost": 35, "sell": 110, "days": 5, "stages": 5, "seasons": ["spring"]},
	"strawberry": {"name": "Strawberry", "seed_cost": 50, "sell": 150, "days": 6, "stages": 4, "seasons": ["spring", "summer"]},
	"tomato": {"name": "Tomato", "seed_cost": 55, "sell": 175, "days": 7, "stages": 5, "seasons": ["summer"]},
	"corn": {"name": "Corn", "seed_cost": 60, "sell": 220, "days": 8, "stages": 5, "seasons": ["summer", "fall"]},
	"cabbage": {"name": "Cabbage", "seed_cost": 80, "sell": 270, "days": 9, "stages": 5, "seasons": ["spring", "fall"]},
}

## The year runs spring, summer, fall, winter. Nothing grows in winter.
const SEASONS := ["spring", "summer", "fall", "winter"]
const DAYS_PER_SEASON := 28
## Stand-in look until there's seasonal art: grass and plants get a shader
## (tint, colour drained, snowy wash). Drop art in
## assets/sprites/seasons/<season>/<sprite>.png (e.g. grass.png, tree_round.png)
## and it's used instead.
const SEASON_LOOK := {
	"spring": {"tint": Color(1, 1, 1), "desaturate": 0.0, "snow": 0.0},
	"summer": {"tint": Color(1.06, 1.04, 0.82), "desaturate": 0.0, "snow": 0.0},
	"fall": {"tint": Color(1.35, 0.9, 0.5), "desaturate": 0.3, "snow": 0.0},
	"winter": {"tint": Color(0.95, 1.0, 1.12), "desaturate": 0.75, "snow": 0.5},
}
const SEASON_SHADER := preload("res://shaders/season.gdshader")
## Shared by every seasonal sprite without its own art; updated each season.
var season_material: ShaderMaterial
const CROP_ORDER := ["turnip", "carrot", "potato", "strawberry", "tomato", "corn", "cabbage"]

## Weapons sold at Ronan's forge. kind: "slash" (arc swing), "thrust" (narrow,
## long reach) or "bow" (fires arrows; reach is the arrow's range).
## arc is the half-angle of the hit cone in radians.
const WEAPONS := {
	"rusty_sword": {"name": "Rusty Sword", "price": 0, "kind": "slash", "damage": 1, "cooldown": 0.32,
		"reach": 36.0, "arc": 1.1, "knockback": 340.0, "desc": "Your trusty old blade."},
	"dagger": {"name": "Dagger", "price": 150, "kind": "slash", "damage": 1, "cooldown": 0.14,
		"reach": 30.0, "arc": 0.8, "knockback": 220.0, "desc": "Short reach, but lightning fast."},
	"steel_sword": {"name": "Steel Sword", "price": 400, "kind": "slash", "damage": 2, "cooldown": 0.3,
		"reach": 38.0, "arc": 1.1, "knockback": 360.0, "desc": "A solid, reliable all-rounder."},
	"spear": {"name": "Spear", "price": 500, "kind": "thrust", "damage": 2, "cooldown": 0.42,
		"reach": 60.0, "arc": 0.4, "knockback": 420.0, "desc": "Long reach, straight ahead. Keep thieves at bay."},
	"bow": {"name": "Bow", "price": 600, "kind": "bow", "damage": 1, "cooldown": 0.45,
		"reach": 320.0, "arc": 0.0, "knockback": 200.0, "desc": "Shoots arrows. Pick off thieves from afar."},
	"axe": {"name": "Battle Axe", "price": 700, "kind": "slash", "damage": 3, "cooldown": 0.5,
		"reach": 36.0, "arc": 1.2, "knockback": 520.0, "desc": "Heavy blows that send thieves flying."},
	"greatsword": {"name": "Greatsword", "price": 1200, "kind": "slash", "damage": 4, "cooldown": 0.65,
		"reach": 48.0, "arc": 1.5, "knockback": 480.0, "desc": "Huge, slow, devastating sweeps."},
}
const WEAPON_ORDER := ["rusty_sword", "dagger", "steel_sword", "spear", "bow", "axe", "greatsword"]

## Shields, also sold at the forge. Hold Block to raise one: hits from within
## `guard` degrees of where you face are stopped and the attacker is shoved back
## with `bash` force. `passive` is the chance to stop a frontal hit even when the
## shield is lowered.
const SHIELDS := {
	"buckler": {"name": "Blue Buckler", "price": 250, "guard": 60.0, "passive": 0.0, "bash": 250.0,
		"desc": "A light shield. Raise it to stop hits from the front."},
	"kite": {"name": "Kite Shield", "price": 500, "guard": 80.0, "passive": 0.15, "bash": 350.0,
		"desc": "Covers more of you, and sometimes blocks even when lowered."},
	"knight": {"name": "Knight's Shield", "price": 900, "guard": 100.0, "passive": 0.25, "bash": 450.0,
		"desc": "Sturdy steel. Thieves bounce right off it."},
	"warden": {"name": "Warden's Shield", "price": 1400, "guard": 130.0, "passive": 0.35, "bash": 550.0,
		"desc": "Guards nearly all around, and often blocks on its own."},
}
const SHIELD_ORDER := ["buckler", "kite", "knight", "warden"]

## Things the Build tool can place. `hp` = hits a thief needs to break through.
## The farm map, in 32px tiles. (Building interiors sit to the right of it, from x=2000.)
const MAP_SIZE := Vector2i(60, 40)


## Tiles you can build on: everything inside the tree line.
func build_area() -> Rect2i:
	return Rect2i(1, 1, MAP_SIZE.x - 2, MAP_SIZE.y - 2)


## `wood` / `stone`: what one piece costs. `tool`: what takes it down (for a refund).
const BUILDABLES := {
	"fence": {"name": "Fence", "wood": 2, "stone": 0, "hp": 4, "tool": "axe"},
	"gate": {"name": "Gate", "wood": 4, "stone": 0, "hp": 6, "tool": "axe"},
	"wall": {"name": "Stone Wall", "wood": 0, "stone": 3, "hp": 12, "tool": "mallet"},
}
## Rocks break in three stages with the mallet: big -> medium -> small -> gone.
## `hits` to break each stage, `stone` it gives when it breaks.
## Tool upgrades at Ronan's forge. Each tool goes basic -> iron -> gold.
## cost[i] is the price of reaching level i + 1.
const TOOL_ORDER := ["hoe", "can", "axe", "mallet", "scythe"]
const TOOL_TIER_NAMES := ["", "Iron", "Gold"]
const TOOL_UPGRADES := {
	"hoe": {"name": "Hoe", "cost": [{"gold": 300, "stone": 10}, {"gold": 900, "stone": 25}],
		"effect": ["Tills one tile", "Tills 3 tiles across", "Tills 3 x 3 tiles"]},
	"can": {"name": "Watering Can", "cost": [{"gold": 300, "stone": 10}, {"gold": 900, "stone": 25}],
		"effect": ["Waters one tile", "Waters 3 tiles across", "Waters 3 x 3 tiles"]},
	"axe": {"name": "Axe", "cost": [{"gold": 400, "stone": 15}, {"gold": 1100, "stone": 30}],
		"effect": ["Fells trees in 4 blows", "Fells trees in 2 blows", "Fells trees in 1 blow"]},
	"mallet": {"name": "Mallet", "cost": [{"gold": 400, "stone": 15}, {"gold": 1100, "stone": 30}],
		"effect": ["Boulders in 6 blows", "Boulders in 4 blows", "Boulders in 3 blows"]},
	"scythe": {"name": "Scythe", "cost": [{"gold": 250, "stone": 8}, {"gold": 800, "stone": 20}],
		"effect": ["Reaps one tile", "Reaps 3 tiles across", "Reaps 3 x 3 tiles"]},
}
## How hard each level of the axe and mallet hits (blows' worth per swing).
const TOOL_POWER := [1, 2, 4]

const ROCK_STAGES := {
	"big": {"hits": 3, "stone": 2, "next": "mid"},
	"mid": {"hits": 2, "stone": 2, "next": "small"},
	"small": {"hits": 1, "stone": 1, "next": ""},
}
## Wood from felling a tree and from digging out its stump.
## Buildings you construct with wood. Placing one lays out a construction site
## (paying the wood); hammer it with the Build tool `work` times to finish it.
## `tiles`: footprint (the building's base sits at the bottom-centre).
## `wall`: solid part, relative to the base. `door`: entrance, relative to the base.
const STRUCTURES := {
	"barn": {"name": "Barn", "wood": 40, "work": 20, "hp": 30, "sprite": "barn",
		"tiles": Vector2i(4, 5), "wall": Rect2(-56, -150, 112, 130), "door": Vector2(0, -14),
		"desc": "Shelter for livestock. Rest in the hay once a day."},
	"stable": {"name": "Stable", "wood": 30, "work": 15, "hp": 24, "sprite": "stable",
		"tiles": Vector2i(4, 5), "wall": Rect2(-50, -168, 100, 112), "door": Vector2(0, -48),
		"desc": "Stalls for horses."},
	# Town buildings: standing from the start. Bandits can wreck them; hammer a
	# ruin to rebuild it (paying a share of `wood`) and the town pays `reward`.
	# Their art is cut from the painted town (tools/build_town.py), and their
	# walls and doors come from town_layout.gd.
	"cottage_west": {"name": "West Cottage", "wood": 30, "work": 16, "hp": 10, "town": true, "reward": 80},
	"cottage_east": {"name": "East Cottage", "wood": 30, "work": 16, "hp": 10, "town": true, "reward": 80},
	"farmhouse_east": {"name": "East Farmhouse", "wood": 40, "work": 18, "hp": 12, "town": true, "reward": 100},
	"farmhouse_hill": {"name": "Hilltop Farmhouse", "wood": 40, "work": 18, "hp": 12, "town": true, "reward": 100},
	"inn": {"name": "Inn", "wood": 50, "work": 24, "hp": 16, "town": true, "reward": 150},
	"church": {"name": "Chapel", "wood": 60, "work": 28, "hp": 20, "town": true, "reward": 180},
	"windmill": {"name": "Windmill", "wood": 50, "work": 24, "hp": 16, "town": true, "reward": 150},
}
## The farmhouse, expanded one level at a time with the Build tool.
## Level 0 is the cottage you start with. `wing`: height of the extension wing
## (0 = none). Placeholder art until the real house art arrives.
const HOUSE_LEVELS := [
	{"name": "Cottage", "wood": 0, "work": 0, "max_health": 10, "wing": 0},
	{"name": "Farmhouse", "wood": 30, "work": 15, "max_health": 12, "wing": 140},
	{"name": "Manor", "wood": 60, "work": 25, "max_health": 14, "wing": 170},
]
## What the Build tool cycles through with Q.
const BUILD_ORDER := ["fence", "gate", "wall", "barn", "stable", "house"]
## Wood needed to rebuild a ruined building, as a share of its cost.
const REBUILD_SHARE := 0.5

## Livestock, bought from the catalog board inside the barn or stable.
## Fed animals give `product` overnight (collect it by pressing E next to them);
## "" for none (horses are for riding, later).
## `sell`: what an adult fetches if you sell it whole (0: not for sale).
const ANIMALS := {
	"chicken": {"name": "Chicken", "price": 150, "home": "barn", "product": "egg", "sell": 90},
	"cow": {"name": "Cow", "price": 600, "home": "barn", "product": "milk", "sell": 0},
	"horse": {"name": "Horse", "price": 1200, "home": "stable", "product": "", "sell": 0},
}
## Moods, from 0 to 100. Each night: fed +2, petted +8, not petted -3, hungry -20,
## a raid on the farm -10. Below MOOD_SULK an animal gives nothing; at MOOD_BEST
## and up its product is the better kind.
const MOODS := ["Miserable", "Unhappy", "Content", "Happy", "Overjoyed"]
const MOOD_START := 50
const MOOD_SULK := 20
const MOOD_BEST := 80
const MOOD_FED := 2
const MOOD_PETTED := 8
const MOOD_IGNORED := -3
const MOOD_HUNGRY := -20
const MOOD_RAID := -10
## Product a happiest-mood animal gives instead.
const BEST_PRODUCT := {"egg": "egg_large", "milk": "milk_rich"}
## How many animals each building holds (eggs in the nest box count for the barn).
const HOME_CAPACITY := {"barn": 8, "stable": 2}
## Animal goods and what the shipping bin pays for them.
const PRODUCTS := {
	"egg": {"name": "Egg", "sell": 30}, "egg_large": {"name": "Large Egg", "sell": 50},
	"milk": {"name": "Milk", "sell": 110}, "milk_rich": {"name": "Rich Milk", "sell": 170},
}
## Fish you can catch with the rod. spots: "pond" (the farm ponds), "river"
## (under the town's waterfall) and "sea" (off the town docks). hours: the
## clock hours they bite in [from, to). weight: how often they bite compared
## with the others there. window: seconds you have to hook it once it bites.
const FISH := {
	"bluegill": {"name": "Bluegill", "sell": 40, "spots": ["pond"], "seasons": ["spring", "summer"],
		"hours": [6, 24], "weight": 5.0, "window": 0.9},
	"carp": {"name": "Carp", "sell": 35, "spots": ["pond", "river"], "seasons": ["spring", "summer", "fall", "winter"],
		"hours": [6, 24], "weight": 4.0, "window": 0.9},
	"catfish": {"name": "Catfish", "sell": 120, "spots": ["pond", "river"], "seasons": ["summer", "fall"],
		"hours": [17, 24], "weight": 2.0, "window": 0.6},
	"perch": {"name": "Perch", "sell": 60, "spots": ["pond"], "seasons": ["fall", "winter"],
		"hours": [6, 24], "weight": 4.0, "window": 0.8},
	"trout": {"name": "Trout", "sell": 80, "spots": ["river"], "seasons": ["spring", "fall", "winter"],
		"hours": [6, 18], "weight": 4.0, "window": 0.7},
	"salmon": {"name": "Salmon", "sell": 150, "spots": ["river"], "seasons": ["fall"],
		"hours": [6, 24], "weight": 2.0, "window": 0.55},
	"sardine": {"name": "Sardine", "sell": 30, "spots": ["sea"], "seasons": ["spring", "summer", "fall", "winter"],
		"hours": [6, 24], "weight": 5.0, "window": 0.9},
	"sea_bass": {"name": "Sea Bass", "sell": 90, "spots": ["sea"], "seasons": ["spring", "summer", "fall"],
		"hours": [6, 24], "weight": 3.0, "window": 0.7},
	"squid": {"name": "Squid", "sell": 110, "spots": ["sea"], "seasons": ["winter"],
		"hours": [17, 24], "weight": 3.0, "window": 0.6},
	"golden_koi": {"name": "Golden Koi", "sell": 500, "spots": ["pond", "river"],
		"seasons": ["spring", "summer", "fall", "winter"], "hours": [6, 24], "weight": 0.3, "window": 0.45},
}
## Seconds you wait for a bite: at least the first, at most the second.
const FISH_WAIT := [1.5, 5.0]

const FODDER_PRICE := 10
## Nights an egg spends in the nest box before it hatches, and fed nights a chick needs to grow up.
const EGG_HATCH_DAYS := 3
const CHICK_GROW_DAYS := 4

const TREE_WOOD := 4
const STUMP_WOOD := 1

## Town raids are scripted events, never random. Each happens once: on its
## `day`, or with day 0, only when a story beat (story_data.gd, effect
## "town_raid") or other code calls main.trigger_town_raid with it.
##   bandits: how many come.  hp: their health (0 = the usual for that day).
##   foe: what they are in the turn-based battle you fight when you meet them
##   (a key of BattleData.FOES in battle_data.gd).
##   targets: buildings they go for first (empty = whatever's nearest).
##   warning: said at 16:00.  arrive: said when they turn up at 19:00.
## Placeholder events, both set off by the sample story.
const TOWN_RAIDS := [
	{"id": "bandit_scouts", "day": 0, "bandits": 2, "hp": 0, "targets": [], "foe": "bandit_scout",
		"warning": "A messenger runs up: bandit scouts were seen on the road. They'll test the town tonight!",
		"arrive": "Bandit scouts are prowling the town! Drive them off before they wreck the houses!"},
	{"id": "bandit_gang", "day": 0, "bandits": 4, "hp": 0, "targets": ["inn", "windmill"], "foe": "bandit",
		"warning": "Ronan sends word: a bandit gang is coming for the inn and the windmill tonight!",
		"arrive": "The bandit gang is in town, heading for the inn and the windmill!"},
]

const BattleData := preload("res://scripts/battle_data.gd")

const DAY_START := 6 * 60
const DAY_END := 24 * 60

var day := 1
var minutes := DAY_START
var gold := 200
var max_health := 10
var health := 10
var selected_crop := "turnip"
var seeds := {"turnip": 6, "carrot": 0, "potato": 0, "strawberry": 0, "tomato": 0, "corn": 0, "cabbage": 0}
## Your basket: harvested crops and animal goods, shipped from the bin.
var produce := {"turnip": 0, "carrot": 0, "potato": 0, "strawberry": 0, "tomato": 0, "corn": 0, "cabbage": 0,
	"egg": 0, "egg_large": 0, "milk": 0, "milk_rich": 0}
## How many of each fish you've ever caught.
var fish_caught := {}
## Upgrade level of each farm tool: 0 basic, 1 iron, 2 gold (Ronan's forge).
var tool_levels := {"hoe": 0, "can": 0, "axe": 0, "mallet": 0, "scythe": 0}
var weapon := "rusty_sword"
var owned_weapons := ["rusty_sword"]
## Equipped shield id, or "" for none.
var shield := ""
var owned_shields := []
## Wood from chopping trees; spent on fences and gates (and buildings later).
var wood := 10
## Stone from breaking rocks with the mallet; spent on stone walls.
var stone := 0
## Ores and gems from mineral deposits (ENV-002 R2): id -> count. See
## mineral_data.gd for what they are; nothing uses them yet.
var minerals := {}
## What the Build tool places: "fence" or "gate".
var build_item := "fence"
var house_level := 0
## Your livestock: [{id, kind, name, adult, days, fed, petted, mood, ready}].
##   adult: false for a chick. days: fed nights as a chick. fed / petted: today.
##   mood: 0-100 (see MOODS). ready: product waiting to be collected ("" if none).
var animals: Array[Dictionary] = []
var next_animal_id := 1
## Fodder in storage: one feeds one animal for a day.
var fodder := 0
## Eggs in the barn's nest box: nights left until each hatches.
var incubating: Array[int] = []
## Value of goods put in the shipping bin today; paid out the next morning.
var shipped_value := 0
## Ids of town raid events that have already happened.
var events_done: Array[String] = []
## The last day bandits came into town (0 = never).
var last_town_raid_day := 0

## Friendship with each townsperson: 0-1000 points, 100 per heart.
var friendship := {}
## Who you've talked to / given a gift to today.
var talked_today: Array[String] = []
var gifted_today: Array[String] = []
var met: Array[String] = []
## Heart events seen, and whether one has played today (one a day at most).
var heart_events_done: Array[String] = []
var heart_event_today := false

## The main story (see story_data.gd): beats played (id -> the day they played),
## flags set by them, and the current goal shown under the top bar.
var story_done := {}
var flags: Array[String] = []
var objective := ""
## All the gold ever earned from the shipping bin.
var shipped_total := 0
## Town raid events driven off before the night was out.
var raids_beaten: Array[String] = []
## Turn-based battles: who's in your party (ids in BattleData.COMRADES), their
## levels and experience, and the HP and SP they have left (restored by a
## night's sleep or the inn).
var party: Array[String] = ["farmer"]
var levels := {"farmer": 1}
var xp := {"farmer": 0}
var party_hp := {"farmer": 28}
var party_sp := {"farmer": 8}
## Wild foes beaten today (their spawn numbers): they're back tomorrow.
var foes_beaten: Array[int] = []


## Everything about the player's progress that goes into a save file.
const SAVED_VARS := ["day", "minutes", "gold", "max_health", "health", "selected_crop", "seeds", "produce",
	"weapon", "owned_weapons", "shield", "owned_shields", "wood", "stone", "build_item", "house_level",
	"animals", "next_animal_id", "fodder", "incubating", "shipped_value", "events_done", "last_town_raid_day",
	"friendship", "talked_today", "gifted_today", "met", "heart_events_done", "heart_event_today",
	"story_done", "flags", "objective", "shipped_total", "raids_beaten", "fish_caught", "tool_levels",
	"party", "levels", "xp", "party_hp", "party_sp", "foes_beaten", "minerals"]

## The save slot being played (1-3; 0 = none, e.g. when the game scene is run
## on its own). Saves go here.
var current_slot := 0
## A save read on the title screen, for the game scene to rebuild its world from.
var pending_load := {}
## A new game's starting values, kept so a new game can start clean.
var _defaults := {}


func _ready() -> void:
	# Keeps noticing keyboard / controller while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	setup_input()
	_load_settings()
	# Know the controller's kind as soon as it's plugged in (and at start), so
	# its very first press already uses its own layout.
	Input.joy_connection_changed.connect(func(device: int, connected: bool):
		if connected:
			_detect_pad(device))
	for device in Input.get_connected_joypads():
		_detect_pad(device)
	apply_face_buttons()
	for v in SAVED_VARS:
		_defaults[v] = _copy(get(v))


## ---- Battle stats ----

## A party member's stat (hp, sp, atk, def, spd) at their level, with gear.
func stat(member: String, key: String) -> int:
	var c: Dictionary = BattleData.COMRADES[member]
	var lv := int(levels.get(member, 1))
	var base: Array = c[key]
	var value := int(base[0]) + int(base[1]) * (lv - 1)
	if c.get("gear", false):
		if key == "atk":
			value += int(BattleData.WEAPON_ATTACK.get(weapon, 0))
		elif key == "def" and shield != "":
			value += int(BattleData.SHIELD_DEFENCE.get(shield, 0))
	return value


## Chance a member's shield blocks a blow outright.
func block_chance(member: String) -> float:
	if not BattleData.COMRADES[member].get("gear", false) or shield == "":
		return 0.0
	return float(BattleData.SHIELD_BLOCK.get(shield, 0.0))


## A member's skills (the weapon skill swapped for the equipped weapon's).
func skills_of(member: String) -> Array[String]:
	var out: Array[String] = []
	for s in BattleData.COMRADES[member]["skills"]:
		out.append(BattleData.WEAPON_SKILLS.get(weapon, "sweep") if s == "weapon" else s)
	return out


## Adds experience. Returns a line per level gained ("" if none).
func gain_xp(member: String, amount: int) -> Array[String]:
	var lines: Array[String] = []
	xp[member] = int(xp.get(member, 0)) + amount
	while int(levels[member]) < BattleData.MAX_LEVEL and xp[member] >= BattleData.xp_for_level(int(levels[member]) + 1):
		var old_hp := stat(member, "hp")
		var old_sp := stat(member, "sp")
		levels[member] = int(levels[member]) + 1
		# A level up gives the new HP and SP straight away.
		party_hp[member] = int(party_hp[member]) + stat(member, "hp") - old_hp
		party_sp[member] = int(party_sp[member]) + stat(member, "sp") - old_sp
		lines.append("%s reached level %d!" % [member_name(member), levels[member]])
	return lines


func member_name(member: String) -> String:
	return BattleData.COMRADES[member]["name"]


## Experience still needed for a member's next level (0 at the top).
func xp_to_next(member: String) -> int:
	var lv := int(levels[member])
	if lv >= BattleData.MAX_LEVEL:
		return 0
	return BattleData.xp_for_level(lv + 1) - int(xp[member])


## Everyone back to full HP and SP.
func restore_party() -> void:
	for m in party:
		party_hp[m] = stat(m, "hp")
		party_sp[m] = stat(m, "sp")


## A story comrade joins (at the farmer's level if they're new).
func join_party(member: String) -> bool:
	if member in party or not BattleData.COMRADES.has(member):
		return false
	party.append(member)
	if not levels.has(member):
		levels[member] = levels["farmer"]
		xp[member] = BattleData.xp_for_level(int(levels[member]))
	party_hp[member] = stat(member, "hp")
	party_sp[member] = stat(member, "sp")
	return true


## A short status line for the pause menu.
func party_status() -> String:
	var parts: Array[String] = []
	for m in party:
		parts.append("%s  Lv %d  HP %d/%d  SP %d/%d" % [member_name(m), levels[m], party_hp[m], stat(m, "hp"),
			party_sp[m], stat(m, "sp")])
	return "\n".join(parts) + "\nNext level in %d XP" % xp_to_next("farmer")


func tool_level(tool_id: String) -> int:
	return int(tool_levels.get(tool_id, 0))


## "Iron Axe", "Gold Hoe", or just "Axe".
func tool_name(tool_id: String, level := -1) -> String:
	var lv := tool_level(tool_id) if level < 0 else level
	var base: String = TOOL_UPGRADES[tool_id]["name"]
	return base if lv == 0 else "%s %s" % [TOOL_TIER_NAMES[lv], base]


## The icon for a tool at its current level (or a given one).
func tool_icon(tool_id: String, level := -1) -> Texture2D:
	var lv := tool_level(tool_id) if level < 0 else level
	if lv == 0:
		return load("res://assets/sprites/tool_%s.png" % tool_id)
	return load("res://assets/sprites/tool_%s_%s.png" % [tool_id, ["", "iron", "gold"][lv]])


## Why the next upgrade of a tool can't be bought, or "" if it can.
func upgrade_problem(tool_id: String) -> String:
	var lv := tool_level(tool_id)
	if lv >= 2:
		return "Your %s is as good as it gets." % tool_name(tool_id)
	var cost: Dictionary = TOOL_UPGRADES[tool_id]["cost"][lv]
	if gold < cost["gold"] or stone < cost["stone"]:
		return "Ronan: \"I'll need %dG and %d stone for that.\"" % [cost["gold"], cost["stone"]]
	return ""


## Pays for and applies the next upgrade. Returns true if it happened.
func upgrade_tool(tool_id: String) -> bool:
	if upgrade_problem(tool_id) != "":
		return false
	var cost: Dictionary = TOOL_UPGRADES[tool_id]["cost"][tool_level(tool_id)]
	gold -= cost["gold"]
	stone -= cost["stone"]
	tool_levels[tool_id] = tool_level(tool_id) + 1
	return true


## Back to a brand new game's values.
func reset() -> void:
	for v in SAVED_VARS:
		_put(v, _defaults[v])


## The saved variables, as plain data.
func export_state() -> Dictionary:
	var out := {}
	for v in SAVED_VARS:
		out[v] = _copy(get(v))
	return out


## Loads variables from export_state() data (missing ones keep a new game's value).
func import_state(data: Dictionary) -> void:
	reset()
	for v in SAVED_VARS:
		if data.has(v):
			_put(v, data[v])


func _copy(value: Variant) -> Variant:
	if value is Array or value is Dictionary:
		return value.duplicate(true)
	return value


## Typed arrays and dictionaries are filled in place, so they keep their type.
func _put(v: String, value: Variant) -> void:
	var cur: Variant = get(v)
	if cur is Array:
		cur.clear()
		cur.assign(_copy(value))
	elif cur is Dictionary:
		cur.clear()
		cur.merge(_copy(value))
	else:
		set(v, value)


## Key bindings (kept here so the title screen has them too).
## Controller buttons for each action (any controller). A number is a button;
## [axis, direction] is a stick or trigger. Menus also take the d-pad, A to
## pick and B to go back (Godot's ui_* actions). Seeds and weapons are picked
## on the inventory page (Back/Select) rather than with buttons of their own.
const PAD_BINDINGS := {
	"move_left": [JOY_BUTTON_DPAD_LEFT, [JOY_AXIS_LEFT_X, -1.0]],
	"move_right": [JOY_BUTTON_DPAD_RIGHT, [JOY_AXIS_LEFT_X, 1.0]],
	"move_up": [JOY_BUTTON_DPAD_UP, [JOY_AXIS_LEFT_Y, -1.0]],
	"move_down": [JOY_BUTTON_DPAD_DOWN, [JOY_AXIS_LEFT_Y, 1.0]],
	"use": [JOY_BUTTON_X],
	"interact": [JOY_BUTTON_A],
	"roll": [JOY_BUTTON_B],
	"ride": [JOY_BUTTON_Y],
	"tool_prev": [JOY_BUTTON_LEFT_SHOULDER],
	"tool_next": [JOY_BUTTON_RIGHT_SHOULDER],
	"block": [[JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"run": [[JOY_AXIS_TRIGGER_RIGHT, 1.0], JOY_BUTTON_LEFT_STICK],
	"menu": [JOY_BUTTON_START],
	"inventory": [JOY_BUTTON_BACK],
	"page_prev": [JOY_BUTTON_LEFT_SHOULDER],
	"page_next": [JOY_BUTTON_RIGHT_SHOULDER],
	"buy_more": [JOY_BUTTON_Y],
	"cycle_seed": [[JOY_AXIS_RIGHT_X, 1.0], [JOY_AXIS_RIGHT_X, -1.0]],
	"cycle_weapon": [[JOY_AXIS_RIGHT_Y, 1.0], [JOY_AXIS_RIGHT_Y, -1.0]],
}

## True when the last thing pressed was on a controller: hints then name
## controller buttons instead of keys.
var using_pad := false

## What each control is called on screen, on the keyboard and on a controller.
## Besides the input actions: "move", "choose" (up/down in menus), "tabs"
## (left/right in menus), "pick", "leave" (close a shop or chat), "back"
## (a step back in the pause menu), "tools" (the hotbar).
const KEY_NAMES := {
	"use": "Space", "interact": "E", "menu": "Esc", "inventory": "I", "cycle_seed": "Q", "cycle_weapon": "R",
	"block": "Shift", "run": "C", "roll": "V", "ride": "F", "tool_next": "Tab", "tool_prev": "Tab",
	"page_prev": "Q", "page_next": "R", "page": "Q / R", "buy_more": "R",
	"move": "WASD", "choose": "W/S", "tabs": "A/D", "pick": "E", "leave": "Esc", "back": "Esc", "tools": "1-9",
}
## Controller names are written with Xbox labels; BUTTON_LABELS renames them
## for the controller in use. (Plain words, not symbols: the game's font has
## no PlayStation shapes or arrows.)
const PAD_NAMES := {
	"use": "X", "interact": "A", "menu": "Start", "inventory": "Back", "cycle_seed": "RS left/right",
	"cycle_weapon": "RS up/down", "block": "LT", "run": "RT", "roll": "B", "ride": "Y", "tool_next": "RB",
	"tool_prev": "LB", "page_prev": "LB", "page_next": "RB", "page": "LB / RB", "buy_more": "Y",
	"move": "Left stick", "choose": "Up/Down", "tabs": "Left/Right", "pick": "A", "leave": "B", "back": "B",
	"tools": "LB / RB",
}
## What each Xbox label is called on other controllers. Buttons are matched by
## where they sit: the bottom face button is A on Xbox, Cross on PlayStation
## and B on Switch.
const BUTTON_LABELS := {
	"xbox": {},
	"playstation": {"A": "Cross", "B": "Circle", "X": "Square", "Y": "Triangle", "LB": "L1", "RB": "R1",
		"LT": "L2", "RT": "R2", "Start": "Options", "Back": "Share", "RS": "R-stick"},
	"switch": {"A": "B", "B": "A", "X": "Y", "Y": "X", "LB": "L", "RB": "R", "LT": "ZL", "RT": "ZR",
		"Start": "(+)", "Back": "(-)", "RS": "R-stick"},
}
## On Switch controllers, as in Nintendo's own games, the right face button
## (labelled A) confirms and interacts, and the bottom one (labelled B) goes
## back and rolls: the reverse of Xbox and PlayStation. These are the Xbox
## positions those controls move to on Switch.
const SWITCH_SWAP := {"interact": "B", "pick": "B", "roll": "A", "leave": "A", "back": "A"}
const PAD_STYLES := ["auto", "xbox", "playstation", "switch"]
const PAD_STYLE_NAMES := {"auto": "Automatic", "xbox": "Xbox", "playstation": "PlayStation", "switch": "Switch"}
const SETTINGS_PATH := "user://settings.cfg"
## Button names to show: "auto" (from the controller's name), or a fixed
## "xbox", "playstation" or "switch" (pause menu > Controller buttons).
var pad_style_setting := "auto"
## The kind of controller last used (from its name), for "auto".
var detected_pad := "xbox"


## The on-screen name of a control for the device in use: btn("use") is
## "Space" on the keyboard and "X" on a controller.
func btn(control: String) -> String:
	if not using_pad:
		return KEY_NAMES.get(control, control)
	var labels: Dictionary = BUTTON_LABELS[pad_style()]
	var name: String = PAD_NAMES.get(control, control)
	# On Switch, confirm and back trade places (see apply_face_buttons).
	if pad_style() == "switch" and SWITCH_SWAP.has(control):
		name = SWITCH_SWAP[control]
	var words: PackedStringArray = name.split(" ")
	for i in words.size():
		words[i] = labels.get(words[i], words[i])
	return " ".join(words)


## Which controller's button names to show: "xbox", "playstation" or "switch".
func pad_style() -> String:
	return detected_pad if pad_style_setting == "auto" else pad_style_setting


## The kind of controller a device name belongs to.
static func pad_style_for(device_name: String) -> String:
	var n := device_name.to_lower()
	for word in ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5"]:
		if n.contains(word):
			return "playstation"
	for word in ["nintendo", "switch", "pro controller", "joy-con", "joycon"]:
		if n.contains(word):
			return "switch"
	return "xbox"


## Sets the button names to show ("auto", "xbox", "playstation", "switch") and
## remembers the choice.
func set_pad_style(style: String) -> void:
	pad_style_setting = style
	apply_face_buttons()
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("controls", "button_names", style)
	cfg.save(SETTINGS_PATH)
	input_device_changed.emit()


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var style: String = cfg.get_value("controls", "button_names", "auto")
		pad_style_setting = style if style in PAD_STYLES else "auto"


func _input(event: InputEvent) -> void:
	var pad := using_pad
	var style := detected_pad
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true
		style = pad_style_for(Input.get_joy_name(event.device))
	elif (event is InputEventKey and event.pressed) or event is InputEventMouseButton:
		pad = false
	if style != detected_pad:
		detected_pad = style
		apply_face_buttons()
		if pad == using_pad and using_pad:
			input_device_changed.emit()
	if pad != using_pad:
		set_using_pad(pad)


func _detect_pad(device: int) -> void:
	var style := pad_style_for(Input.get_joy_name(device))
	if style != detected_pad:
		detected_pad = style
		apply_face_buttons()
		input_device_changed.emit()


## Puts confirm / interact and back / roll on the bottom and right face
## buttons the way the controller in use expects: bottom confirms on Xbox and
## PlayStation, right confirms on Switch. Covers the game's own actions and
## Godot's menu ones (ui_accept, ui_cancel).
func apply_face_buttons() -> void:
	var nintendo := pad_style() == "switch"
	var confirm := JOY_BUTTON_B if nintendo else JOY_BUTTON_A
	var cancel := JOY_BUTTON_A if nintendo else JOY_BUTTON_B
	for pair in [["interact", confirm], ["ui_accept", confirm], ["roll", cancel], ["ui_cancel", cancel]]:
		var action: String = pair[0]
		if not InputMap.has_action(action):
			continue
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton and ev.button_index in [JOY_BUTTON_A, JOY_BUTTON_B]:
				InputMap.action_erase_event(action, ev)
		var button := InputEventJoypadButton.new()
		button.button_index = pair[1]
		button.device = -1
		InputMap.action_add_event(action, button)


## The joypad face button (JOY_BUTTON_A or _B) an action is on right now.
func face_button(action: String) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and ev.button_index in [JOY_BUTTON_A, JOY_BUTTON_B]:
			return ev.button_index
	return -1


## " (4)": a hotbar slot's number to put after a tool's name, or "" on a
## controller (which steps through the hotbar with LB / RB instead).
func slot_hint(slot: int) -> String:
	return "" if using_pad else " (%d)" % slot


func set_using_pad(on: bool) -> void:
	if on == using_pad:
		return
	using_pad = on
	input_device_changed.emit()


func setup_input() -> void:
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
		"tool_9": [KEY_9],
		"tool_next": [KEY_TAB],
		"tool_prev": [],
		"cycle_seed": [KEY_Q],
		"cycle_weapon": [KEY_R],
		"block": [KEY_SHIFT, KEY_L],
		"ride": [KEY_F],
		"run": [KEY_C],
		"roll": [KEY_V],
		"menu": [KEY_ESCAPE, KEY_P],
		"inventory": [KEY_I],
		"page_prev": [KEY_Q],
		"page_next": [KEY_R],
		"buy_more": [KEY_R],
	}
	for action in bindings:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.4)
		for key in bindings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		for pad in PAD_BINDINGS.get(action, []):
			var ev: InputEvent
			if pad is Array:
				var motion := InputEventJoypadMotion.new()
				motion.axis = pad[0]
				motion.axis_value = pad[1]
				ev = motion
			else:
				var button := InputEventJoypadButton.new()
				button.button_index = pad
				ev = button
			ev.device = -1
			InputMap.action_add_event(action, ev)


## A TOWN_RAIDS event by id, or {}.
func town_raid_event(id: String) -> Dictionary:
	for e in TOWN_RAIDS:
		if e["id"] == id:
			return e
	return {}


func notify(text: String) -> void:
	message.emit(text)


func clock_text() -> String:
	var h := int(minutes / 60.0)
	return "%02d:%02d" % [h % 24, minutes % 60]


func season() -> String:
	return SEASONS[((day - 1) / DAYS_PER_SEASON) % SEASONS.size()]


func day_of_season() -> int:
	return (day - 1) % DAYS_PER_SEASON + 1


func year() -> int:
	return (day - 1) / (DAYS_PER_SEASON * SEASONS.size()) + 1


## "Spring 3, Year 1".
func date_text() -> String:
	return "%s %d, Year %d" % [season().capitalize(), day_of_season(), year()]


func in_season(crop: String, when := "") -> bool:
	return (when if when != "" else season()) in CROPS[crop]["seasons"]


## "spring and fall", for messages.
func crop_seasons_text(crop: String) -> String:
	var names: Array = CROPS[crop]["seasons"]
	return " and ".join(names)


## The seasonal version of a sprite if there's art for it, else the usual one.
func season_texture(sprite_name: String) -> Texture2D:
	var path := "res://assets/sprites/seasons/%s/%s.png" % [season(), sprite_name]
	if ResourceLoader.exists(path):
		return load(path)
	return load("res://assets/sprites/%s.png" % sprite_name)


## Material for a seasonal sprite: the stand-in season shader, or null when
## the sprite has its own art for this season.
func season_material_for(sprite_name: String) -> Material:
	if ResourceLoader.exists("res://assets/sprites/seasons/%s/%s.png" % [season(), sprite_name]):
		return null
	if season_material == null:
		season_material = ShaderMaterial.new()
		season_material.shader = SEASON_SHADER
	var look: Dictionary = SEASON_LOOK[season()]
	season_material.set_shader_parameter("tint", look["tint"])
	season_material.set_shader_parameter("desaturate", look["desaturate"])
	season_material.set_shader_parameter("snow", look["snow"])
	return season_material


## Friendship points for chatting (once a day) and for gifts.
const FRIEND_TALK := 10
const FRIEND_GIFT := {"love": 80, "like": 45, "neutral": 20, "dislike": -20}
const FRIEND_MAX := 1000
## Everyone in town is grateful when you drive off a raid.
const FRIEND_DEFENDED := 30


func hearts(person: String) -> int:
	return friendship.get(person, 0) / 100


func add_friendship(person: String, points: int) -> void:
	friendship[person] = clampi(friendship.get(person, 0) + points, 0, FRIEND_MAX)


## A chat: friendship goes up the first time each day. Returns true if it counted.
func chat(person: String) -> bool:
	if person in talked_today:
		return false
	talked_today.append(person)
	add_friendship(person, FRIEND_TALK)
	return true


## How `person` feels about `item`: "love", "like", "neutral" or "dislike".
func gift_reaction(person: String, item: String, people: Dictionary) -> String:
	var who: Dictionary = people[person]
	if item in who["loves"]:
		return "love"
	if item in who["likes"]:
		return "like"
	if item in who["dislikes"]:
		return "dislike"
	return "neutral"


## Gives one `item` from the basket. Returns the reaction, or "" if it can't
## be given (already gave a gift today, or none in the basket).
func give_gift(person: String, item: String, people: Dictionary) -> String:
	if person in gifted_today or produce.get(item, 0) <= 0:
		return ""
	produce[item] -= 1
	gifted_today.append(person)
	var reaction := gift_reaction(person, item, people)
	add_friendship(person, FRIEND_GIFT[reaction])
	return reaction


func crop_name(crop: String) -> String:
	return CROPS[crop]["name"]


## Growth sprite index for a crop planted `age` watered days ago.
func crop_stage(crop: String, age: int) -> int:
	var data: Dictionary = CROPS[crop]
	var last: int = data["stages"] - 1
	if age <= 0:
		return 0
	if age >= data["days"]:
		return last
	# Spread the in-between stages across the growing days.
	return clampi(1 + int(float(age - 1) * (last - 1) / maxf(data["days"] - 1, 1)), 1, last - 1)


## Switches to the next seed type you have packets of (or the next one, if none).
func cycle_crop() -> void:
	var i := CROP_ORDER.find(selected_crop)
	for step in range(1, CROP_ORDER.size() + 1):
		var crop: String = CROP_ORDER[(i + step) % CROP_ORDER.size()]
		if seeds[crop] > 0:
			selected_crop = crop
			return
	selected_crop = CROP_ORDER[(i + 1) % CROP_ORDER.size()]


func produce_count() -> int:
	var total := 0
	for c in produce:
		total += produce[c]
	return total


## Sale price of anything in the basket (crop or animal product).
func sell_price(item: String) -> int:
	if FISH.has(item):
		return FISH[item]["sell"]
	return CROPS[item]["sell"] if CROPS.has(item) else PRODUCTS[item]["sell"]


func item_name(item: String) -> String:
	if FISH.has(item):
		return FISH[item]["name"]
	return CROPS[item]["name"] if CROPS.has(item) else PRODUCTS[item]["name"]


## The fish biting at `spot` right now (season and hour), to pick from by weight.
func fish_here(spot: String) -> Array[String]:
	var out: Array[String] = []
	var hour := minutes / 60
	for f in FISH:
		var data: Dictionary = FISH[f]
		if spot in data["spots"] and season() in data["seasons"] and hour >= data["hours"][0] and hour < data["hours"][1]:
			out.append(f)
	return out


## Picks the fish that bites at `spot`, weighted. "" if nothing bites there now.
func pick_fish(spot: String, rng: RandomNumberGenerator) -> String:
	var options := fish_here(spot)
	var total := 0.0
	for f in options:
		total += FISH[f]["weight"]
	var roll := rng.randf() * total
	for f in options:
		roll -= FISH[f]["weight"]
		if roll <= 0.0:
			return f
	return options.back() if not options.is_empty() else ""


## True for the blues of painted water (ponds, the river, the sea).
func is_water_color(c: Color) -> bool:
	return c.a > 0.5 and c.b8 > c.r8 + 50 and c.b8 > c.g8 + 20 and c.b8 > 80


## Puts a caught fish in your basket.
func add_fish(fish: String) -> void:
	produce[fish] = produce.get(fish, 0) + 1
	fish_caught[fish] = fish_caught.get(fish, 0) + 1


func animals_in(home: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a in animals:
		if ANIMALS[a["kind"]]["home"] == home:
			out.append(a)
	return out


## Places taken in a building (eggs in the nest box count for the barn).
func home_used(home: String) -> int:
	return animals_in(home).size() + (incubating.size() if home == "barn" else 0)


func has_room(home: String) -> bool:
	return home_used(home) < HOME_CAPACITY[home]


func add_animal(kind: String, adult := true) -> Dictionary:
	var count := 1
	for a in animals:
		if a["kind"] == kind:
			count += 1
	var a := {"id": next_animal_id, "kind": kind, "name": "%s %d" % [ANIMALS[kind]["name"], count],
		"adult": adult, "days": 0, "fed": false, "petted": false, "mood": MOOD_START, "ready": ""}
	next_animal_id += 1
	animals.append(a)
	return a


## Overnight: fed adults make their product, fed chicks grow, eggs in the nest
## box hatch. Returns counts for the morning message.
func animals_new_day(raided := false) -> Dictionary:
	var report := {"made": 0, "grown": 0, "hatched": 0, "hungry": 0, "upset": 0}
	for a in animals:
		var change: int = (MOOD_FED if a["fed"] else MOOD_HUNGRY) + (MOOD_PETTED if a["petted"] else MOOD_IGNORED)
		if raided:
			change += MOOD_RAID
		a["mood"] = clampi(a["mood"] + change, 0, 100)
		var product: String = ANIMALS[a["kind"]]["product"]
		if not a["fed"]:
			report["hungry"] += 1
		elif not a["adult"]:
			a["days"] += 1
			if a["days"] >= CHICK_GROW_DAYS:
				a["adult"] = true
				report["grown"] += 1
		elif product != "" and a["ready"] == "":
			if a["mood"] < MOOD_SULK:
				report["upset"] += 1
			else:
				a["ready"] = BEST_PRODUCT[product] if a["mood"] >= MOOD_BEST else product
				report["made"] += 1
		a["fed"] = false
		a["petted"] = false
	var still: Array[int] = []
	for nights in incubating:
		if nights <= 1:
			add_animal("chicken", false)
			report["hatched"] += 1
		else:
			still.append(nights - 1)
	incubating = still
	return report


## Mood name of an animal (index into MOODS: 0 miserable .. 4 overjoyed).
func mood_level(a: Dictionary) -> int:
	return clampi(int(a["mood"] / 20.0), 0, MOODS.size() - 1)


func weapon_data() -> Dictionary:
	return WEAPONS[weapon]


func shield_data() -> Dictionary:
	return SHIELDS.get(shield, {})


func cycle_weapon() -> void:
	var owned := WEAPON_ORDER.filter(func(w): return w in owned_weapons)
	weapon = owned[(owned.find(weapon) + 1) % owned.size()]


static func speed_label(cooldown: float) -> String:
	if cooldown < 0.2:
		return "Very fast"
	if cooldown < 0.35:
		return "Fast"
	if cooldown < 0.5:
		return "Medium"
	return "Slow"


func cycle_build_item() -> void:
	build_item = BUILD_ORDER[(BUILD_ORDER.find(build_item) + 1) % BUILD_ORDER.size()]


## Short cost label for the hotbar ("2w", "3s"), or "max" for a fully grown house.
func build_cost_short(item: String) -> String:
	if BUILDABLES.has(item) and BUILDABLES[item]["stone"] > 0:
		return "%ds" % BUILDABLES[item]["stone"]
	var cost := build_cost(item)
	return "%dw" % cost if cost >= 0 else "max"


## Cost of the selected Build item in words ("3 stone, have 5").
func build_cost_text(item: String) -> String:
	if BUILDABLES.has(item) and BUILDABLES[item]["stone"] > 0:
		return "%d stone, have %d" % [BUILDABLES[item]["stone"], stone]
	return "%d wood, have %d" % [build_cost(item), wood]


## Wood cost of the selected Build item (for the house: its next level; -1 if maxed out).
func build_cost(item: String) -> int:
	if BUILDABLES.has(item):
		return BUILDABLES[item]["wood"]
	if STRUCTURES.has(item):
		return STRUCTURES[item]["wood"]
	if house_level + 1 < HOUSE_LEVELS.size():
		return HOUSE_LEVELS[house_level + 1]["wood"]
	return -1


func build_name(item: String) -> String:
	if BUILDABLES.has(item):
		return BUILDABLES[item]["name"]
	if STRUCTURES.has(item):
		return STRUCTURES[item]["name"]
	return "House"
