extends RefCounted
## The environmental asset library: which art each ground material,
## decoration and soil uses, and which visual layer it's drawn on. Gameplay
## code never names an art file: swap a file here (or regenerate it with
## tools/make_env001.py) and nothing else changes.
##
## Layers, bottom to top (see ground_layers.gd):
##   1 base ground        the maintained grass, 4 variations per tile
##   2 ground variations  meadow, shaded, wild, flowered, rocky, mossy, worn
##   3 terrain transitions dirt and cobblestone paths over the grass
##   4 decorations        tufts, flowers, pebbles (no collision)
##   (5+ elevation, water, buildings, canopies, shadows and interactive
##    objects stay where they are for now: farm_terrain.gd, main.gd.)

const DIR := "res://assets/env/env001/"
const TILE := 32
## Variations per ground material (all share one border, so any can touch any).
const VARIANTS := 4

## Map characters for each ground material.
const LEGEND := {
	".": "maintained", "m": "meadow", "h": "shaded", "w": "wild", "f": "flowered",
	"r": "rocky", "g": "mossy", "n": "worn", "d": "dirt", "c": "cobble",
	"s": "soil_dry", "S": "soil_wet",
}
## Ground variations and paths, in drawing order (later ones cover earlier).
const BLENDS := ["worn", "meadow", "flowered", "rocky", "mossy", "shaded", "wild", "dirt", "cobble"]
const PATHS := ["dirt", "cobble"]
const SOIL := ["soil_dry", "soil_wet"]

## Decorations scattered over each material: chance per tile, and which ones.
const DECOR := {
	"maintained": [0.08, ["sprout_a", "sprout_b", "sprout_c", "grass_low", "tuft_clump_c"]],
	"meadow": [0.35, ["flowers_white", "flowers_daisy", "flowers_buttercup", "sprout_a", "tuft_fern", "grass_low"]],
	"flowered": [0.28, ["flowers_pink", "flowers_yellow", "flowers_marigold", "flowers_blue", "lavender"]],
	"wild": [0.45, ["tuft_tall_a", "tuft_tall_b", "grass_blades_a", "grass_blades_b", "tuft_fern"]],
	"shaded": [0.12, ["tuft_fern", "sprout_b", "shrub_low"]],
	"rocky": [0.3, ["pebbles", "rock_flowers", "tuft_clump_a", "grass_low"]],
	"mossy": [0.25, ["shrub_low", "sprout_c", "tuft_fern"]],
	"worn": [0.06, ["pebbles", "grass_low"]],
}
## Extra tufts along path edges, so the grass looks like it grows over them.
const PATH_EDGE_DECOR := [0.3, ["tuft_clump_a", "tuft_clump_b", "grass_low", "sprout_a"]]


static func ground(material: String) -> String:
	return DIR + "ground_%s.png" % material


static func blend(material: String) -> String:
	return DIR + "blend_%s.png" % material


static func soil(kind: String) -> String:
	return DIR + "%s.png" % kind


static func overlay(name: String) -> String:
	return DIR + "overlay_%s.png" % name


## A stable pseudo-random number for a tile (the same every frame, every run
## and after loading a save), in 0..2^31.
static func cell_hash(x: int, y: int, salt: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return h & 0x7fffffff
