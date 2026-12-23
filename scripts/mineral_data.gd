extends RefCounted
## ENV-002 R2: the editable data for destructible rocks and mineral deposits.
## Every number here is provisional, to tune: health, tool levels, drops,
## values, rarity and respawn are NOT a final economy. No deposit is placed
## on the playable farm; only the ENV-002 test scene uses this yet.
##
## Tool: the game's rock-breaking tool is the mallet (it plays the role of a
## pickaxe). Its upgrade level (Game.tool_level("mallet"): 0 basic, 1 iron,
## 2 gold) sets the damage of one swing (Game.TOOL_POWER) and which deposits
## it can break (`tool_level` below).

## Five visual states, in the atlas column order. "broken" (rubble) is the
## final one: it no longer blocks.
const STATES := ["intact", "cracked", "heavy", "breaking", "broken"]

## How much damage (as a share of health) moves a deposit to the next state.
## Below the first threshold it's intact; at full damage it breaks.
const STATE_AT := [0.0, 0.33, 0.66]

## How long the "breaking" frame shows before the rubble, in seconds.
const BREAKING_TIME := 0.18

## How far in front of the farmer's body a swing reaches, and how close to a
## deposit's footprint that point must be, in pixels: REACH_PAD along the
## swing, and the body's radius across it (the farmer can stand a little
## above or below the rock's base and still hit it).
const REACH := 18.0
const REACH_PAD := 6.0
const REACH_ACROSS := 8.0

## Shared settings per category: how big it's drawn (`scale`, so the supplied
## 58 px wide art matches the approved R1 rock sizes), health, required mallet
## level, what it drops (item: [min, max]) and how many days its rubble takes
## to grow back into a full rock (0 = never).
const CATEGORIES := {
	"small": {"scale": 0.5, "hp": 2, "tool_level": 0, "drops": {"stone": [1, 1]}, "respawn_days": 7},
	"medium": {"scale": 0.5, "hp": 4, "tool_level": 0, "drops": {"stone": [2, 2]}, "respawn_days": 7},
	"large": {"scale": 0.75, "hp": 6, "tool_level": 0, "drops": {"stone": [3, 4]}, "respawn_days": 10},
	"boulder": {"scale": 1.0, "hp": 10, "tool_level": 1, "drops": {"stone": [5, 6]}, "respawn_days": 0},
	"mossy": {"scale": 0.75, "hp": 6, "tool_level": 0, "drops": {"stone": [3, 4]}, "respawn_days": 10},
	"cluster": {"scale": 0.85, "hp": 6, "tool_level": 0, "drops": {"stone": [3, 4]}, "respawn_days": 10},
	"debris": {"scale": 0.5, "hp": 1, "tool_level": 0, "drops": {"stone": [1, 1]}, "respawn_days": 5},
	"ore": {"scale": 0.75, "hp": 8, "tool_level": 0, "drops": {"stone": [1, 1]}, "respawn_days": 0},
}

## Minerals: what each deposit gives, and what the item is worth. `rarity` is
## a label for planning only (nothing spawns deposits yet). `tool_level` and
## `hp` override the "ore" category. `icon` is the provisional drops.png
## region shown for the item ("" = no drop art supplied: reported missing).
const MINERALS := {
	"copper": {"name": "Copper Ore", "value": 15, "rarity": "common", "tool_level": 0, "hp": 6, "icon": "stone_ore_03"},
	"tin": {"name": "Tin Ore", "value": 15, "rarity": "common", "tool_level": 0, "hp": 6, "icon": "stone_ore_05"},
	"iron": {"name": "Iron Ore", "value": 30, "rarity": "uncommon", "tool_level": 1, "hp": 8, "icon": "stone_ore_04"},
	"silver": {"name": "Silver Ore", "value": 45, "rarity": "uncommon", "tool_level": 1, "hp": 8, "icon": ""},
	"gold": {"name": "Gold Ore", "value": 70, "rarity": "rare", "tool_level": 1, "hp": 10, "icon": "stone_ore_06"},
	"platinum": {"name": "Platinum Ore", "value": 110, "rarity": "rare", "tool_level": 2, "hp": 12, "icon": "ore_gem_04"},
	"mythril": {"name": "Mythril Ore", "value": 160, "rarity": "very rare", "tool_level": 2, "hp": 14, "icon": "crystal_02"},
	"crystal": {"name": "Crystal", "value": 60, "rarity": "uncommon", "tool_level": 1, "hp": 8, "icon": "crystal_04"},
	"ruby": {"name": "Ruby", "value": 120, "rarity": "rare", "tool_level": 2, "hp": 12, "icon": "ore_gem_07"},
	"sapphire": {"name": "Sapphire", "value": 120, "rarity": "rare", "tool_level": 2, "hp": 12, "icon": "ore_gem_05"},
	"emerald": {"name": "Emerald", "value": 120, "rarity": "rare", "tool_level": 2, "hp": 12, "icon": "ore_gem_08"},
	"obsidian": {"name": "Obsidian", "value": 90, "rarity": "rare", "tool_level": 2, "hp": 14, "icon": ""},
}

## How many of the mineral itself one deposit gives.
const MINERAL_YIELD := [1, 2]

## Icon for stone in the drop pop-up (provisional drops.png region).
const STONE_DROP := "stone_ore_01"

## Effects (effects.png): seven frames each, played at this rate.
const EFFECT_FPS := 20.0


## The category of a family id: "small_a" -> "small", "copper" -> "ore".
static func category(family: String) -> String:
	if MINERALS.has(family):
		return "ore"
	return family.get_slice("_", 0)


## Everything about one family, with the mineral's overrides applied.
static func family_info(family: String) -> Dictionary:
	var cat := category(family)
	var info: Dictionary = CATEGORIES[cat].duplicate(true)
	info["category"] = cat
	info["family"] = family
	if cat == "ore":
		var m: Dictionary = MINERALS[family]
		info["hp"] = m["hp"]
		info["tool_level"] = m["tool_level"]
		info["drops"] = {family: MINERAL_YIELD, "stone": [1, 1]}
	return info


## An inventory item's display name (stone or a mineral).
static func item_name(id: String) -> String:
	if MINERALS.has(id):
		return MINERALS[id]["name"]
	return id.capitalize()
