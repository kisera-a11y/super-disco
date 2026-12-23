extends RefCounted
## ENV-002 R2 (staging, supplied by ChatGPT): finds the regions of the seven
## destructible-rock atlases in their manifest. The atlases are installed
## exactly as delivered; nothing is cut out of them on disk.
##
## Region keys are "<atlas>/<id>", because the same id can appear in two
## atlases (crystal_01..05 is both a gem deposit and a drop).

const Data := preload("res://scripts/mineral_data.gd")
const DIR := "res://assets/env/env002/r2/"

## The five deposit atlases: each row is one family, its columns the five
## states (intact, cracked, heavy, breaking, broken).
const DEPOSIT_ATLASES := ["rocks_small_medium", "rocks_large_boulders", "rocks_moss_clusters", "ores_metals", "ores_gems"]

## The supplied files, byte for byte (checked by the tests).
const SUPPLIED_MD5 := {
	"atlases/drops.png": "6b1839c61871889c38e9730925e258c0",
	"atlases/effects.png": "aa6370a14b1f393d754141876ea79d21",
	"atlases/ores_gems.png": "8372a869ff2e32c901b3170bb66be42f",
	"atlases/ores_metals.png": "0b4c06c21eb38ec44a0d475f61401a7c",
	"atlases/rocks_large_boulders.png": "3427e184b11903ba41ce87f251fd16fd",
	"atlases/rocks_moss_clusters.png": "faa6b23b19b601355ed8302e5f5f71f2",
	"atlases/rocks_small_medium.png": "7dbeb53fc0cc002327a3d260758d2377",
	"manifest.json": "5f4997335ef04bf5cb053905cb8a44a6",
}

static var _manifest := {}
static var _regions := {}
static var _families: Array = []
static var _family_atlas := {}
static var _textures := {}
static var _footprints := {}


static func manifest() -> Dictionary:
	if _manifest.is_empty():
		var f := FileAccess.open(DIR + "manifest.json", FileAccess.READ)
		_manifest = JSON.parse_string(f.get_as_text())
		for atlas in _manifest:
			for e in _manifest[atlas]["entries"]:
				_regions["%s/%s" % [atlas, e["id"]]] = e
	return _manifest


## One manifest entry ({id, rect, origin}) by "<atlas>/<id>".
static func region(key: String) -> Dictionary:
	manifest()
	return _regions.get(key, {})


static func region_keys() -> Array:
	manifest()
	return _regions.keys()


static func atlas_path(atlas: String) -> String:
	return DIR + "atlases/" + manifest()[atlas]["file"]


## Every deposit family, in atlas order ("small_a", ..., "copper", ...).
static func families() -> Array:
	if _families.is_empty():
		for atlas in DEPOSIT_ATLASES:
			for e in manifest()[atlas]["entries"]:
				var id: String = e["id"]
				var fam := id.substr(0, id.rfind("_"))
				if not fam in _families:
					_families.append(fam)
					_family_atlas[fam] = atlas
	return _families


static func family_atlas(family: String) -> String:
	families()
	return _family_atlas.get(family, "")


## The texture of one manifest region.
static func texture(key: String) -> AtlasTexture:
	if not _textures.has(key):
		var e := region(key)
		var t := AtlasTexture.new()
		t.atlas = load(atlas_path(key.get_slice("/", 0)))
		var r: Array = e["rect"]
		t.region = Rect2(r[0], r[1], r[2], r[3])
		_textures[key] = t
	return _textures[key]


## A family's frame for state 0..4.
static func frame_key(family: String, state: int) -> String:
	return "%s/%s_%02d" % [family_atlas(family), family, state + 1]


static func frame(family: String, state: int) -> AtlasTexture:
	return texture(frame_key(family, state))


## The ground anchor of a region (where its base meets the ground).
static func origin(key: String) -> Vector2:
	var o: Array = region(key)["origin"]
	return Vector2(o[0], o[1])


## The seven frames of an effect: "spark", "dust" or "fragments".
static func effect_frames(effect: String) -> Array:
	var out := []
	for e in manifest()["effects"]["entries"]:
		if e["id"].begins_with(effect + "_"):
			out.append(texture("effects/" + e["id"]))
	return out


## A drops.png region ("" -> null: no art supplied).
static func drop_texture(id: String) -> AtlasTexture:
	if id == "" or region("drops/" + id).is_empty():
		return null
	return texture("drops/" + id)


## A mineral's or stone's provisional drop icon (null if none was supplied).
static func item_icon(item: String) -> AtlasTexture:
	if item == "stone":
		return drop_texture(Data.STONE_DROP)
	if Data.MINERALS.has(item):
		return drop_texture(Data.MINERALS[item]["icon"])
	return null


## The region as delivered (not the imported texture, whose importer can
## change the colour of fully transparent pixels).
static func region_image(key: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(atlas_path(key.get_slice("/", 0))))
	img.convert(Image.FORMAT_RGBA8)
	var r: Array = region(key)["rect"]
	return img.get_region(Rect2i(r[0], r[1], r[2], r[3]))


## Where a family blocks, in source pixels relative to its origin: a capsule
## along the base of its intact frame (the same method as the approved R1
## rocks): as wide as the bottom third of the rock less 2 px each side, and
## 45% of that deep (at least 6 px), its bottom edge on the base line.
static func footprint(family: String) -> Rect2:
	if _footprints.has(family):
		return _footprints[family]
	var key := frame_key(family, 0)
	var img := region_image(key)
	var used := img.get_used_rect()
	var bottom := used.end.y - 1
	var band := maxi(4, roundi(used.size.y * 0.35))
	var x0 := img.get_width()
	var x1 := -1
	for y in range(bottom - band + 1, bottom + 1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
	var w := maxf(8.0, float(x1 - x0 + 1) - 4.0)
	var h := clampf(roundf(w * 0.45), 6.0, maxf(6.0, float(band)))
	var o := origin(key)
	var cx := (x0 + x1 + 1) / 2.0 - o.x
	var r := Rect2(cx - w / 2.0, (bottom + 1 - o.y) - h, w, h)
	_footprints[family] = r
	return r
