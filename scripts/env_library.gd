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
## Hand-delivered production art, one folder per batch, used exactly as
## supplied (never regenerated): <DIR><batch>/<name>_<batch>.png. Anything a
## batch doesn't include falls back to the art cut from the reference sheets.
const BATCHES := ["spring"]
## Checksums of the supplied files, so a test can prove they're untouched.
## Grass, dirt and dirt blend: ENV-001 Revision 4 (approved preview). Soil:
## the first spring batch.
const SUPPLIED_MD5 := {
	"spring/ground_maintained_spring.png": "bfce74d75cfc19510ac547ae6ce7c32f",
	"spring/ground_dirt_spring.png": "8d5c8e40083afd4d498efcdbf264aa78",
	"spring/blend_dirt_spring.png": "9df9f0b04bc17cab45efdeff37756d44",
	"spring/soil_dry_spring.png": "0c5f792173dd21ea3830aa82a8d46541",
	"spring/soil_wet_spring.png": "8fc786762d141014fe8ecabe9f2cadc0",
	# Batch 2 Revision 2: meadow, shaded, wild, flowered, with transitions.
	# Flowered: the targeted correction (column x 123 / local x 27 repaired).
	"spring/ground_meadow_spring.png": "89421878b0f11bad0888aa22b27d5c06",
	"spring/ground_shaded_spring.png": "1c60a7f42194786e2b59e9d9611f6e25",
	"spring/ground_wild_spring.png": "a526a30a3d7a76d64622143f7fba59e1",
	"spring/ground_flowered_spring.png": "dafb57e1de7775d44e9d5a168f3035f2",
	"spring/blend_meadow_spring.png": "de9b1b1f7dd77d8c9796c2f184c2ab92",
	"spring/blend_shaded_spring.png": "84019ae34b74310ea515667dec086e36",
	"spring/blend_wild_spring.png": "dfaed82d2cf3dcc0cb61ffc915345b2f",
	"spring/blend_flowered_spring.png": "46e34db8f5ff78eee854c6725863bc44",
}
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
## (Halved from the first trial, which was too busy.)
const DECOR := {
	"maintained": [0.04, ["sprout_a", "sprout_b", "sprout_c", "grass_low", "tuft_clump_c"]],
	"meadow": [0.16, ["flowers_white", "flowers_daisy", "flowers_buttercup", "sprout_a", "tuft_fern", "grass_low"]],
	"flowered": [0.14, ["flowers_pink", "flowers_yellow", "flowers_marigold", "flowers_blue", "lavender"]],
	"wild": [0.22, ["tuft_tall_a", "tuft_tall_b", "grass_blades_a", "grass_blades_b", "tuft_fern"]],
	"shaded": [0.06, ["tuft_fern", "sprout_b", "shrub_low"]],
	"rocky": [0.14, ["pebbles", "rock_flowers", "tuft_clump_a", "grass_low"]],
	"mossy": [0.12, ["shrub_low", "sprout_c", "tuft_fern"]],
	"worn": [0.03, ["pebbles", "grass_low"]],
}
## Decorations on materials whose art is supplied: the supplied tiles carry
## their own flowers and tufts, so only a light sprinkle (none on flowered).
const SUPPLIED_DECOR := {
	"maintained": [0.04, ["sprout_a", "sprout_b", "sprout_c", "grass_low", "tuft_clump_c"]],
	"meadow": [0.05, ["sprout_a", "tuft_fern", "grass_low"]],
	"flowered": [0.0, []],
	"wild": [0.08, ["tuft_tall_a", "tuft_tall_b", "tuft_fern"]],
	"shaded": [0.04, ["tuft_fern", "shrub_low"]],
}
## Extra tufts along path edges, so the grass looks like it grows over them.
const PATH_EDGE_DECOR := [0.12, ["tuft_clump_a", "tuft_clump_b", "grass_low", "sprout_a"]]


## The file for `name` (e.g. "ground_maintained"): the batch's supplied file
## if it has one, else the cut-from-reference one.
static func art(name: String, batch := "") -> String:
	if batch != "":
		var supplied := DIR + "%s/%s_%s.png" % [batch, name, batch]
		if ResourceLoader.exists(supplied):
			return supplied
	return DIR + "%s.png" % name


static func ground(material: String, batch := "") -> String:
	return art("ground_" + material, batch)


static func blend(material: String, batch := "") -> String:
	return art("blend_" + material, batch)


static func soil(kind: String, batch := "") -> String:
	return art(kind, batch)


static func overlay(name: String) -> String:
	return DIR + "overlay_%s.png" % name


## A stable pseudo-random number for a tile (the same every frame, every run
## and after loading a save), in 0..2^31.
static func cell_hash(x: int, y: int, salt: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return h & 0x7fffffff
