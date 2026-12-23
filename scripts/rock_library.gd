extends RefCounted
## ENV-002 natural rocks (R1, approved): reads the library's manifests and
## builds rocks for the rock validation scene. Nothing in the playable game
## uses these yet.
## The approved library is Revision 2 as supplied by ChatGPT, plus the final
## acceptance clean-up (a 2 px speck removed from debris_01 and its atlas, and
## loose tuft fragments removed from the five tuft-free variants). The files
## before that clean-up are in art/source/env/env002_r1_rev2/before_final_cleanup/,
## and R1 itself in art/source/env/env002_r1/superseded_r1/.
##
## Each manifest entry gives the sprite file, its rectangle in a category
## atlas, and its origin: the point at the middle of the rock's base, one
## pixel below the lowest opaque row. A placed rock's node sits at that
## origin, so Y-sorting compares rocks and characters by where they touch the
## ground.
##
## Collision: everything except debris blocks, with a footprint worked out
## here from the sprite's base (the manifest leaves footprints to review in
## Godot). It's a horizontal capsule whose bottom edge is the base line, so a
## character walking up from below stops in front of the rock and one coming
## from above stops behind it.

const DIR := "res://assets/env/env002/rocks/"
## Collision layer the game uses for solid things (rock.gd, trees, fences).
const SOLID_LAYER := 1

## The supplied files, byte for byte (MD5), so a changed file is noticed.
const SUPPLIED_MD5 := {
	"sprites/boulder_01.png": "774188be930650f1cda5cab02eaca737",
	"sprites/boulder_02.png": "cc81693c9e0ca8d6f9251d7c25b85668",
	"sprites/boulder_03.png": "b2cfd0004d502711296c504060bc0382",
	"sprites/boulder_04.png": "f9c372a040e4840f2b7cbd92d77cdbc7",
	"sprites/cluster_01.png": "be9e2bb6e8b0dcc96dce62436adfb899",
	"sprites/cluster_02.png": "5614f5afd1e94cf76bb898a1598ca1e8",
	"sprites/cluster_03.png": "2771649d915a925e1b73d88686c17bed",
	"sprites/cluster_04.png": "5722f24491c4bf64af8a7a62b2446f59",
	"sprites/cluster_05.png": "a50d824e9cae20ecc6933d58217ab07c",
	"sprites/cluster_06.png": "7cd368960351dfccb13a72ff76985b29",
	"sprites/debris_01.png": "d4be7d8e9ed1dd91eda84fa55a49f503",
	"sprites/debris_02.png": "d74e14b2c5ef622d0c9f04a29af144dd",
	"sprites/debris_03.png": "3e2d2acf6687b7a9b30be612769161bb",
	"sprites/debris_04.png": "536e5b4fd79d9068dbaa02c82cfc220d",
	"sprites/debris_05.png": "9110e09f57675003100ade23adc9d981",
	"sprites/debris_06.png": "464039106791bea07d4ca65442b5483d",
	"sprites/debris_07.png": "a2a704c7d6801ca62184886d1af9663e",
	"sprites/debris_08.png": "394808e0e715a0379b390289c92ea89e",
	"sprites/large_01.png": "8b9256b906236bfb6844fbf2b51bd272",
	"sprites/large_02.png": "3046afd1552e9d1dd8ba8fbdb5526ba7",
	"sprites/large_03.png": "106410d5b081b64ce58742fac75d2e1e",
	"sprites/large_04.png": "e5120ea845a909eeb5d53b3895f7d324",
	"sprites/large_05.png": "ae8b5d05b9cd356a9dd3f96fb77932c6",
	"sprites/medium_01.png": "4231404b4dccfce2af5c6091fe0d79ed",
	"sprites/medium_02.png": "7c46cfdf3dddd60949946169489b7803",
	"sprites/medium_03.png": "8e21d72f44a23835eac14f6d548ffc70",
	"sprites/medium_04.png": "e5dd339c6ae5c1a9ffb90e18e9e9977e",
	"sprites/medium_05.png": "d5697db6177d25c4fe476bc67c0be992",
	"sprites/medium_06.png": "f275b8a6bc17b39583751022fb8e64fd",
	"sprites/medium_07.png": "e34e5987c71b3f7603891f1910d8ff9f",
	"sprites/medium_08.png": "3da8984a97df953404646f5750b7e544",
	"sprites/mossy_01.png": "9397429805c0af6c5edf034142d7000d",
	"sprites/mossy_02.png": "43932e5cfddca431ddb76a11dda95bab",
	"sprites/mossy_03.png": "235b4a24723cd2c025340ae8ef705b79",
	"sprites/mossy_04.png": "51ff817a45de9106f37c72a61900e72d",
	"sprites/mossy_05.png": "e0287e49955760af687168e2b9920891",
	"sprites/mossy_06.png": "41f1a8d085d2ab1d0ec732e81e950c42",
	"sprites/small_01.png": "d19ee1b8fe71423b6c91a7b3470b0da9",
	"sprites/small_02.png": "b50dc51efc4f5b90fb7aad7d5ca1887a",
	"sprites/small_03.png": "2e0161f196bbd7c76005d80f0a13f19a",
	"sprites/small_04.png": "8db7a19457d5bd7d6022c2c223b24f03",
	"sprites/small_05.png": "0b5ef9a8a35270a347a249370c42ed76",
	"sprites/small_06.png": "06335d1c641f8ec42855b3fd1ecba1af",
	"sprites/small_07.png": "f3321217811c4c019695581c4f3177ac",
	"sprites/small_08.png": "10cc5270c322d873cdcc4c8ffd8a820f",
	"atlases/boulder.png": "51887817ff0eab1c5186ea7f990c645d",
	"atlases/cluster.png": "20a575f89b50b6708a9c42e3588e0eaf",
	"atlases/debris.png": "51bbff44d196200c42350c56f3c606e0",
	"atlases/large.png": "7236169f8544fe0f4e98e2f926a5009c",
	"atlases/medium.png": "1defec811345e3d580722cdc6716b392",
	"atlases/mossy.png": "e48cd977754df166f028eb2c162a7173",
	"atlases/small.png": "223f26e3207a39e6f02104b16dc4b0ba",
	"shadows/boulder_01.png": "760862b5be716ccc9d123c0e08b0e169",
	"shadows/boulder_02.png": "aba98983a4bb7063a5e3c125195fd03c",
	"shadows/boulder_03.png": "eb3bded7f32e502532e747875ce74c39",
	"shadows/boulder_04.png": "83c5c6416e15bbd6c1763128c71f99b1",
	"shadows/cluster_01.png": "84d663fa0fb69dcf27d13f7723978555",
	"shadows/cluster_02.png": "e85811f011725d5160baa71a5220c1d6",
	"shadows/cluster_03.png": "96df0d904672e37fc491c25f1c7aac5c",
	"shadows/cluster_04.png": "e2046ae746161bce21eceee4900727b8",
	"shadows/cluster_05.png": "e7f7e58103c51307f0258a12e7a0d245",
	"shadows/cluster_06.png": "52579972d5dfc1204bebd8eee3b8108f",
	"shadows/debris_01.png": "cd77c8141db232f27fda00941e6cbd96",
	"shadows/debris_02.png": "f51355d64700989afc6c14105be42458",
	"shadows/debris_03.png": "6abac232e921f24a5199b59d02a16191",
	"shadows/debris_04.png": "f51355d64700989afc6c14105be42458",
	"shadows/debris_05.png": "cd77c8141db232f27fda00941e6cbd96",
	"shadows/debris_06.png": "cd77c8141db232f27fda00941e6cbd96",
	"shadows/debris_07.png": "01c9d9e617ebe3bd993969b3256edb55",
	"shadows/debris_08.png": "aca1435a511e1984c86d714b262c0931",
	"shadows/large_01.png": "43e79b908fa2bb137a8675389c97a116",
	"shadows/large_02.png": "96df0d904672e37fc491c25f1c7aac5c",
	"shadows/large_03.png": "84d663fa0fb69dcf27d13f7723978555",
	"shadows/large_04.png": "e85811f011725d5160baa71a5220c1d6",
	"shadows/large_05.png": "2345826579081c91ccfe7baf12c4f44b",
	"shadows/medium_01.png": "563f17ebb60b138f3ddf71d8254d831d",
	"shadows/medium_02.png": "f51355d64700989afc6c14105be42458",
	"shadows/medium_03.png": "f51355d64700989afc6c14105be42458",
	"shadows/medium_04.png": "f51355d64700989afc6c14105be42458",
	"shadows/medium_05.png": "6abac232e921f24a5199b59d02a16191",
	"shadows/medium_06.png": "f51355d64700989afc6c14105be42458",
	"shadows/medium_07.png": "f51355d64700989afc6c14105be42458",
	"shadows/medium_08.png": "563f17ebb60b138f3ddf71d8254d831d",
	"shadows/mossy_01.png": "43e79b908fa2bb137a8675389c97a116",
	"shadows/mossy_02.png": "96df0d904672e37fc491c25f1c7aac5c",
	"shadows/mossy_03.png": "84d663fa0fb69dcf27d13f7723978555",
	"shadows/mossy_04.png": "e85811f011725d5160baa71a5220c1d6",
	"shadows/mossy_05.png": "2345826579081c91ccfe7baf12c4f44b",
	"shadows/mossy_06.png": "3d537f0fe576efbf5db3aae06a0a2a7f",
	"shadows/small_01.png": "f0cdf4c3abe94c0d9912dcd1fc42690a",
	"shadows/small_02.png": "01c9d9e617ebe3bd993969b3256edb55",
	"shadows/small_03.png": "94c1fadf1851f2e3adcbddad1a7a0215",
	"shadows/small_04.png": "01c9d9e617ebe3bd993969b3256edb55",
	"shadows/small_05.png": "f0cdf4c3abe94c0d9912dcd1fc42690a",
	"shadows/small_06.png": "01c9d9e617ebe3bd993969b3256edb55",
	"shadows/small_07.png": "044fae067b3f48c394b8775fa80fe8d2",
	"shadows/small_08.png": "7094868e4ef18d589c6f35c810f7ac5e",
	"tuft_free/cluster_05.png": "47f71b5f3647d31b6e95f7d71fd60d6b",
	"tuft_free/cluster_06.png": "7e876969fdb6155779bca0633a1e9595",
	"tuft_free/debris_06.png": "21fa5663860e99619cc081d6bd1061c0",
	"tuft_free/debris_07.png": "4168a2e423dbb2ea8ab9a75e701c248e",
	"tuft_free/debris_08.png": "fba9c10c232fa9509c7b18fa3bfd6de4",
	"manifest.json": "72af967eddee13160b86d602824b8b73",
	"shadow_manifest.json": "2ec301358f5c0f9586a55bc0bf03ef95",
}

## Experimental tuft-free alternatives supplied with Revision 2.
const TUFT_FREE := ["cluster_05", "cluster_06", "debris_06", "debris_07", "debris_08"]

static var _entries: Array = []
static var _shadows := {}
static var _by_id := {}
static var _footprints := {}


## The manifest's entries, in its order (small, medium, large, boulder, mossy,
## cluster, debris).
static func entries() -> Array:
	if _entries.is_empty():
		var f := FileAccess.open(DIR + "manifest.json", FileAccess.READ)
		_entries = JSON.parse_string(f.get_as_text())
		for e in _entries:
			_by_id[e["id"]] = e
	return _entries


static func entry(id: String) -> Dictionary:
	entries()
	return _by_id[id]


static func category(id: String) -> String:
	return id.split("_")[0]


static func ids(cat := "") -> Array:
	var out := []
	for e in entries():
		if cat == "" or category(e["id"]) == cat:
			out.append(e["id"])
	return out


static func categories() -> Array:
	var out := []
	for e in entries():
		if not category(e["id"]) in out:
			out.append(category(e["id"]))
	return out


## The individual sprite file (or its tuft-free alternative).
static func texture(id: String, tuft_free := false) -> Texture2D:
	if tuft_free and id in TUFT_FREE:
		return load(DIR + "tuft_free/%s.png" % id)
	return load(DIR + entry(id)["file"])


## The contact shadow (shadow_manifest.json): its texture and where its
## top-left corner goes relative to the rock's origin.
static func shadow_entry(id: String) -> Dictionary:
	if _shadows.is_empty():
		var f := FileAccess.open(DIR + "shadow_manifest.json", FileAccess.READ)
		_shadows = JSON.parse_string(f.get_as_text())
	return _shadows.get(id, {})


static func shadow_texture(id: String) -> Texture2D:
	return load(DIR + shadow_entry(id)["file"])


static func shadow_offset(id: String) -> Vector2:
	var o: Array = shadow_entry(id)["offset_from_origin"]
	return Vector2(o[0], o[1])


## The shadow as a plain sprite placed at the rock's base. It goes on a
## layer drawn under everything Y-sorted, and has no collision, so it never
## changes what blocks or what's drawn in front.
static func make_shadow(id: String, base: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.name = id + "_shadow"
	spr.texture = shadow_texture(id)
	spr.centered = false
	spr.position = base + shadow_offset(id)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return spr


## The same sprite taken from its category atlas.
static func atlas_texture(id: String) -> AtlasTexture:
	var e := entry(id)
	var t := AtlasTexture.new()
	t.atlas = load(DIR + e["atlas"])
	var r: Array = e["rect"]
	t.region = Rect2(r[0], r[1], r[2], r[3])
	return t


static func origin(id: String) -> Vector2:
	var o: Array = entry(id)["origin"]
	return Vector2(o[0], o[1])


static func blocks(id: String) -> bool:
	return entry(id)["collision"] != "none"


## The collision footprint, relative to the origin: the width of the rock's
## base (its opaque span over the bottom third of the silhouette, 2 px in on
## each side), and a depth of 45% of that width, kept between 6 px and that
## bottom third. Its bottom edge is the base line. Empty for debris.
static func footprint(id: String) -> Rect2:
	if _footprints.has(id):
		return _footprints[id]
	var r := Rect2()
	if blocks(id):
		var img := texture(id).get_image()
		img.convert(Image.FORMAT_RGBA8)
		var top := img.get_height()
		var bottom := -1
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.0:
					top = mini(top, y)
					bottom = maxi(bottom, y)
		var band := maxi(4, int(round((bottom - top + 1) * 0.35)))
		var x0 := img.get_width()
		var x1 := -1
		for y in range(bottom - band + 1, bottom + 1):
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.0:
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
		var w := maxf(8.0, float(x1 - x0 + 1) - 4.0)
		var h := clampf(round(w * 0.45), 6.0, maxf(6.0, float(band)))
		var o := origin(id)
		var cx := (x0 + x1 + 1) / 2.0 - o.x
		r = Rect2(cx - w / 2.0, -h, w, h)
	_footprints[id] = r
	return r


## A placed rock: a StaticBody2D (or a plain Node2D for debris) at the
## origin, with the sprite drawn so its origin sits on the node.
static func make(id: String, use_atlas := false, tuft_free := false) -> Node2D:
	var node: Node2D
	if blocks(id):
		var body := StaticBody2D.new()
		body.collision_layer = SOLID_LAYER
		body.collision_mask = 0
		var fp := footprint(id)
		var cs := CollisionShape2D.new()
		var cap := CapsuleShape2D.new()
		# A capsule lying on its side: height runs along x once rotated.
		cap.radius = fp.size.y / 2.0
		cap.height = maxf(fp.size.x, fp.size.y)
		cs.shape = cap
		cs.rotation = PI / 2.0
		cs.position = fp.get_center()
		body.add_child(cs)
		node = body
	else:
		node = Node2D.new()
	node.name = id
	node.set_meta("rock_id", id)
	var spr := Sprite2D.new()
	spr.name = "Sprite"
	spr.texture = atlas_texture(id) if use_atlas and not (tuft_free and id in TUFT_FREE) else texture(id, tuft_free)
	spr.centered = false
	spr.offset = -origin(id)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.add_child(spr)
	return node
