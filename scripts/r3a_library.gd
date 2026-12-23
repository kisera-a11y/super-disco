extends RefCounted
## ENV-002 R3-A: destruction stages for 17 of the approved R1 natural rocks.
## Validation only (scenes/r3a_test.tscn). The playable farm, the R1 library,
## R2 deposits, mining, drops and the economy don't use this.
##
## Each rock is one sheet of five 112 x 112 cells: intact, cracked, heavily
## cracked, breaking, rubble, all sharing the origin (56, 104). The intact cell
## is the R1 sprite unchanged, so the R1 footprint and shadow fit every stage.

const Rocks := preload("res://scripts/rock_library.gd")

const DIR := "res://assets/env/env002/r3a/"
const STATES := ["intact", "cracked", "heavily_cracked", "breaking", "rubble"]
const RUBBLE := 4

## The rubble's contact shadow: the R1 shadow shrunk and faded (provisional,
## as the package README asks; no rubble shadow art was supplied).
const RUBBLE_SHADOW_SCALE := 0.6
const RUBBLE_SHADOW_ALPHA := 0.6

## The files exactly as supplied.
const SUPPLIED_MD5 := {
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
}

static var _manifest: Array = []


static func manifest() -> Array:
	if _manifest.is_empty():
		_manifest = JSON.parse_string(FileAccess.get_file_as_string(DIR + "manifest.json"))
	return _manifest


static func ids() -> Array:
	return manifest().map(func(e): return e["id"])


static func entry(id: String) -> Dictionary:
	for e in manifest():
		if e["id"] == id:
			return e
	return {}


static func sheet_path(id: String) -> String:
	return DIR + "sheets/" + entry(id)["file"]


static func origin(id: String) -> Vector2:
	var o: Array = entry(id)["origin"]
	return Vector2(o[0], o[1])


static func frame(id: String, state: int) -> AtlasTexture:
	var r: Array = entry(id)["rects"][state]
	var t := AtlasTexture.new()
	t.atlas = load(sheet_path(id))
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
