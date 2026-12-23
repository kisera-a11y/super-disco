extends RefCounted
## ENV-002 R3-A / R3-A2 / R3-A3: destruction stages for 17 of the approved R1 natural rocks.
## R3-A3 is the approved production set: the farm's rocks (rock.gd) draw
## its frames, always naming the set. The others stay for the validation
## scene (scenes/r3a_test.tscn) and archive. R2 deposits don't use this.
##
## Each rock is one sheet of five 112 x 112 cells: intact, cracked, heavily
## cracked, breaking, rubble, all sharing the origin (56, 104). The intact cell
## is the R1 sprite unchanged, so the R1 footprint and shadow fit every stage.

const Rocks := preload("res://scripts/rock_library.gd")

const STATES := ["intact", "cracked", "heavily_cracked", "breaking", "rubble"]
const RUBBLE := 4

## The rubble's contact shadow: the R1 shadow shrunk and faded (provisional,
## as the package README asks; no rubble shadow art was supplied).
const RUBBLE_SHADOW_SCALE := 0.6
const RUBBLE_SHADOW_ALPHA := 0.6

## The candidate sets, each installed exactly as supplied in its own
## directory: R3-A (first candidate, superseded), R3-A2 (its replacement,
## superseded) and R3-A3 (R3-A2 with 23 pixels cleaned up by
## tools/r3a3_cleanup.py). All share the manifest layout.
const SETS := {
	"r3a": {
		"dir": "res://assets/env/env002/r3a/",
		"md5": {
			"manifest.json": "323d82f027d1cf74db18514fdff5ff78",
			"sheets/boulder_01.png": "731355720af5e5fe9e83545ad3b0dfcf",
			"sheets/boulder_02.png": "a19afd23f437320cb75266d4a57bdf4c",
			"sheets/cluster_01.png": "b11b933a679c2aa880acf685459e8ffb",
			"sheets/cluster_02.png": "aa163aebb663dedb85da95de06131eb1",
			"sheets/cluster_03.png": "b526dad7049038aa6728f888c65b74b9",
			"sheets/cluster_04.png": "3af6bea5f0baff7242d32d2491024d67",
			"sheets/debris_04.png": "8ef1a928565244ba9f8cd0c041d4342b",
			"sheets/large_01.png": "32ffeb6dbd94cbe903c3565be0d2917d",
			"sheets/large_02.png": "6751ad840259c98fa0e359c63c658bd2",
			"sheets/medium_01.png": "f8c03fd374a6fb50a420bb700522fa02",
			"sheets/medium_02.png": "0b13494d5041faf82bf63c4f7967649d",
			"sheets/medium_03.png": "2891a52c3b26fcfac3fc67c670f7bbfd",
			"sheets/medium_04.png": "fa43c17a111c2041999ee35ca78b21ec",
			"sheets/mossy_01.png": "7d138e1aac1d151b1e8e0e0cffcb3853",
			"sheets/mossy_02.png": "70ea4a880fe7c4a696dff2a3dd846049",
			"sheets/small_01.png": "6696ca30ee4b45c8f73d4d38dfab85d2",
			"sheets/small_02.png": "c3ad29307142dd3b990a93a9ab5f81c0",
		},
	},
	"r3a2": {
		"dir": "res://assets/env/env002/r3a2/",
		"md5": {
			"manifest.json": "323d82f027d1cf74db18514fdff5ff78",
			"sheets/boulder_01.png": "46ea7b54cc3047d0be142a0b814a2d2f",
			"sheets/boulder_02.png": "9de9cee052f64dcfd2407d86741335ae",
			"sheets/cluster_01.png": "39664f45a588e18dd499f0cdf77a21e3",
			"sheets/cluster_02.png": "577a94f86457db31b5e354523848f85e",
			"sheets/cluster_03.png": "bab03fabecf71da529c8c64c411c40b7",
			"sheets/cluster_04.png": "3126de8af3d6d4becb41aa98ff551b4f",
			"sheets/debris_04.png": "ff02a3be08b0c77be678e3cdc841781d",
			"sheets/large_01.png": "8903ee09f6363eb7f0e5772f844b8b68",
			"sheets/large_02.png": "f925438ea4ca39cf3cc8c7490eea428d",
			"sheets/medium_01.png": "792c2b809438822bcfc7a4875fd393b5",
			"sheets/medium_02.png": "79fb86435048e104709a96caa833cd55",
			"sheets/medium_03.png": "e0bd71e290e7395dccde6768c7232f17",
			"sheets/medium_04.png": "a033963fe27e5641bf0ced8831393a08",
			"sheets/mossy_01.png": "0f9f98d96b9b771e8d3a2db31c73c878",
			"sheets/mossy_02.png": "b375deceb5b3378e96c42e6518eaae06",
			"sheets/small_01.png": "4b54dc5e6e938de5f563adf11a003837",
			"sheets/small_02.png": "f9b92991c52bfb542d43c132741a0565",
		},
	},
	"r3a3": {
		"dir": "res://assets/env/env002/r3a3/",
		"md5": {
			"manifest.json": "2969021867b5a9e53b04b63f298a2e14",
			"sheets/small_01.png": "8485c28d1f3c8d2a33b1d5b8f364fd52",
			"sheets/small_02.png": "339ff04d65decd8e427b122ba03238a3",
			"sheets/medium_01.png": "fbb7565341f6d536e29537b76d0bcfca",
			"sheets/medium_02.png": "925c56fa0b761d423c0c3aa95f43c942",
			"sheets/medium_03.png": "97638e421a6c42820c818a289a0f3a1c",
			"sheets/medium_04.png": "ea888f4391e3feae0a4dfeb8fcb943ee",
			"sheets/large_01.png": "3ac1288d31e0bfd155cfa2517e5f2c5e",
			"sheets/large_02.png": "e9787a7eff7e7c92ab037e2fcadeb430",
			"sheets/boulder_01.png": "d9befc83e1d33b07b9b52964cd1cd968",
			"sheets/boulder_02.png": "e66c0ee7958ad62147fbd816946d77a7",
			"sheets/mossy_01.png": "1e03b363e68939941690dff437fccd19",
			"sheets/mossy_02.png": "694f7398f1814557ea63f837b09af11e",
			"sheets/cluster_01.png": "39664f45a588e18dd499f0cdf77a21e3",
			"sheets/cluster_02.png": "577a94f86457db31b5e354523848f85e",
			"sheets/cluster_03.png": "bab03fabecf71da529c8c64c411c40b7",
			"sheets/cluster_04.png": "91896956314e2d0728cbb84114c1afdc",
			"sheets/debris_04.png": "ff02a3be08b0c77be678e3cdc841781d",
		},
	},
}

## The set in use; the validation scene picks it with R3A_SET.
static var current := "r3a3"


static func use(set_name: String) -> void:
	assert(SETS.has(set_name))
	current = set_name


static func dir() -> String:
	return SETS[current]["dir"]


static func supplied_md5() -> Dictionary:
	return SETS[current]["md5"]


static var _manifests := {}


static func manifest(set_name := "") -> Array:
	var s := set_name if set_name != "" else current
	if not _manifests.has(s):
		_manifests[s] = JSON.parse_string(FileAccess.get_file_as_string(SETS[s]["dir"] + "manifest.json"))
	return _manifests[s]


static func ids() -> Array:
	return manifest().map(func(e): return e["id"])


static func entry(id: String, set_name := "") -> Dictionary:
	for e in manifest(set_name):
		if e["id"] == id:
			return e
	return {}


static func sheet_path(id: String, set_name := "") -> String:
	var s := set_name if set_name != "" else current
	return SETS[s]["dir"] + "sheets/" + entry(id, s)["file"]


static func origin(id: String, set_name := "") -> Vector2:
	var o: Array = entry(id, set_name)["origin"]
	return Vector2(o[0], o[1])


static func frame(id: String, state: int, set_name := "") -> AtlasTexture:
	var r: Array = entry(id, set_name)["rects"][state]
	var t := AtlasTexture.new()
	t.atlas = load(sheet_path(id, set_name))
	t.region = Rect2(r[0], r[1], r[2], r[3])
	return t


## The raw pixels of one cell, read from the PNG itself.
static func frame_image(id: String, state: int) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(sheet_path(id)))
	img.convert(Image.FORMAT_RGBA8)
	var r: Array = entry(id)["rects"][state]
	return img.get_region(Rect2i(r[0], r[1], r[2], r[3]))


## A placed rock in the given stage: the R1 body and footprint (debris has
## none), with the stage's frame drawn at the shared origin.
static func make(id: String, state := 0) -> Node2D:
	var node := Rocks.make(id)
	node.set_meta("r3a_id", id)
	set_state(node, state)
	return node


## Shows a stage. Rubble switches collision off so it can be walked over.
static func set_state(node: Node2D, state: int) -> void:
	var id: String = node.get_meta("r3a_id")
	node.set_meta("r3a_state", state)
	var spr: Sprite2D = node.get_node("Sprite")
	spr.texture = frame(id, state)
	spr.offset = -origin(id)
	if node is CollisionObject2D:
		var rubble := state >= RUBBLE
		node.collision_layer = 0 if rubble else Rocks.SOLID_LAYER
		for c in node.get_children():
			if c is CollisionShape2D:
				c.set_deferred("disabled", rubble)


## The R1 contact shadow for a stage: unchanged until rubble, then shrunk
## about the base and faded.
static func make_shadow(id: String, base: Vector2, state := 0) -> Sprite2D:
	var s := Rocks.make_shadow(id, base)
	if state >= RUBBLE:
		s.scale = Vector2.ONE * RUBBLE_SHADOW_SCALE
		var off := Rocks.shadow_offset(id)
		var size: Vector2 = s.texture.get_size()
		# Keep the shadow centred under the base as it shrinks.
		var centre := off + size / 2.0
		s.position = base + centre - size * RUBBLE_SHADOW_SCALE / 2.0
		s.modulate.a = RUBBLE_SHADOW_ALPHA
	return s
