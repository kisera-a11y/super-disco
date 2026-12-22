extends RefCounted
## Data for the turn-based battles (JRPG style): who can fight on your side,
## the foes, the skills, and the food you can eat mid-battle. Everything here
## is plain data, so it can be tuned or added to without touching battle.gd.

## Party members. The farmer is always there; story comrades join through the
## story's "join" effect (see story_data.gd) once they're added here.
## Each stat is [value at level 1, gain per level].
##   gear: true = the forge's weapon and shield add to this member's stats
##   skills: skill ids from SKILLS ("weapon" = the equipped weapon's skill)
##   portrait: sprite shown in the party box
const COMRADES := {
	"farmer": {"name": "You", "portrait": "portrait_player", "gear": true,
		"hp": [28, 7], "sp": [8, 2], "atk": [5, 2], "def": [2, 1], "spd": [5, 1],
		"skills": ["weapon", "first_aid"]},
	# Example of a story comrade (uncomment and give them a portrait):
	# "lila": {"name": "Lila", "portrait": "portrait_lila", "gear": false,
	# 	"hp": [22, 5], "sp": [14, 3], "atk": [4, 1], "def": [2, 1], "spd": [8, 1],
	# 	"skills": ["first_aid", "sweep"]},
}

const MAX_LEVEL := 30

## Experience needed to reach `level` (total, from level 1).
static func xp_for_level(level: int) -> int:
	return 12 * (level - 1) * level


## Skills, used from the battle's Skill menu.
##   target: "one" foe, "all" foes, "self", or "ally" (a party member)
##   power: damage (or healing, for heal) as a multiple of attack
##   hits: how many times it strikes; pierce: ignores the foe's defence
##   heal: fraction of max HP restored
const SKILLS := {
	"sweep": {"name": "Sweeping Slash", "sp": 4, "target": "all", "power": 0.8,
		"desc": "A wide swing that hits every foe."},
	"twin": {"name": "Twin Strike", "sp": 3, "target": "one", "power": 0.7, "hits": 2,
		"desc": "Two quick stabs."},
	"pierce": {"name": "Pierce", "sp": 4, "target": "one", "power": 1.5, "pierce": true,
		"desc": "A thrust that goes straight through armour."},
	"arrow_rain": {"name": "Arrow Rain", "sp": 4, "target": "all", "power": 0.7,
		"desc": "A volley of arrows on every foe."},
	"cleave": {"name": "Cleave", "sp": 5, "target": "one", "power": 1.9,
		"desc": "One huge, crushing blow."},
	"first_aid": {"name": "First Aid", "sp": 5, "target": "ally", "heal": 0.45,
		"desc": "Patch up wounds: restores almost half of max HP."},
}

## The skill each weapon gives (the "weapon" skill above).
const WEAPON_SKILLS := {
	"rusty_sword": "sweep", "steel_sword": "sweep", "greatsword": "sweep",
	"dagger": "twin", "spear": "pierce", "bow": "arrow_rain", "axe": "cleave",
}

## Battle attack added by each weapon, and defence and block chance by each shield.
const WEAPON_ATTACK := {"rusty_sword": 3, "dagger": 4, "steel_sword": 7, "spear": 8, "bow": 6,
	"axe": 10, "greatsword": 13}
const SHIELD_DEFENCE := {"buckler": 2, "kite": 4, "knight": 6, "warden": 8}
const SHIELD_BLOCK := {"buckler": 0.08, "kite": 0.12, "knight": 0.16, "warden": 0.2}

## Farm food you can eat in battle (taken from your basket, Game.produce).
const FOOD := {
	"turnip": {"hp": 10}, "carrot": {"hp": 12}, "potato": {"hp": 16}, "strawberry": {"hp": 10, "sp": 2},
	"tomato": {"hp": 14, "sp": 1}, "corn": {"hp": 18}, "cabbage": {"hp": 20},
	"egg": {"hp": 18}, "egg_large": {"hp": 30}, "milk": {"hp": 8, "sp": 4}, "milk_rich": {"hp": 16, "sp": 8},
}
const FOOD_NAMES := {"egg": "Egg", "egg_large": "Large Egg", "milk": "Milk", "milk_rich": "Rich Milk"}

## Foes. sprite: under assets/sprites/; scale: size on the battle screen.
##   skill: an occasional special attack {name, chance, power, hits, all}
##   (all: hits the whole party).
const FOES := {
	"bandit_scout": {"name": "Bandit Scout", "sprite": "raider_down", "scale": 3.2, "tint": Color(0.85, 0.95, 1.0),
		"hp": 22, "atk": 8, "def": 2, "spd": 7, "xp": 10, "gold": 12,
		"skill": {"name": "Dirty Trick", "chance": 0.25, "power": 1.4}},
	"bandit": {"name": "Bandit", "sprite": "raider_down", "scale": 3.4, "tint": Color(1.0, 0.8, 0.8),
		"hp": 34, "atk": 10, "def": 4, "spd": 5, "xp": 18, "gold": 20,
		"skill": {"name": "Heavy Swing", "chance": 0.25, "power": 1.6}},
	"thornling": {"name": "Thornling", "sprite": "foes/thornling", "scale": 3.0,
		"hp": 14, "atk": 6, "def": 1, "spd": 4, "xp": 5, "gold": 4,
		"skill": {"name": "Thorn Spray", "chance": 0.2, "power": 0.7, "all": true}},
	"mudling": {"name": "Mudling", "sprite": "foes/mudling", "scale": 3.0,
		"hp": 24, "atk": 7, "def": 4, "spd": 2, "xp": 8, "gold": 6},
	"dusk_crow": {"name": "Dusk Crow", "sprite": "foes/dusk_crow", "scale": 3.0,
		"hp": 12, "atk": 7, "def": 1, "spd": 10, "xp": 7, "gold": 5,
		"skill": {"name": "Peck Flurry", "chance": 0.3, "power": 0.6, "hits": 2}},
}

## The groups you meet in the wilds: [the foe you see walking about, the
## group that fights you when you touch it].
const WILD_GROUPS := [
	["thornling", ["thornling", "thornling"]],
	["mudling", ["mudling"]],
	["dusk_crow", ["dusk_crow", "thornling"]],
	["mudling", ["mudling", "thornling", "thornling"]],
	["dusk_crow", ["dusk_crow", "dusk_crow"]],
	["thornling", ["thornling", "mudling"]],
]
