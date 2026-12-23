extends RefCounted
## ENV-002 natural rocks (R1, supplied by ChatGPT): reads the package's
## manifest and builds rocks for the rock validation scene. Nothing in the
## playable game uses these yet.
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
	"sprites/boulder_01.png": "74a36ca89e95c9ad8a7b55886267a59d",
	"sprites/boulder_02.png": "fd6db73999457d695ac1a3fef16fa379",
	"sprites/boulder_03.png": "9f08c3eefd5ab5be112b387e28243d55",
	"sprites/boulder_04.png": "a965dee6d072d8d57e5f6965010df619",
	"sprites/cluster_01.png": "6b1fa34e42b9838e0fc019ab06e1ed21",
	"sprites/cluster_02.png": "e0e258e076dff64634db23858c39205a",
	"sprites/cluster_03.png": "c03647ec3835b0eab403a185c29b877a",
	"sprites/cluster_04.png": "1dd4184b0375f8b837bff2483b1746bd",
	"sprites/cluster_05.png": "67ad2caeb105dbc9a6c365eb397c9d88",
	"sprites/cluster_06.png": "24120ecf93705200fa705866210fa802",
	"sprites/debris_01.png": "4ecc669baa3b7846107549035f28fba3",
	"sprites/debris_02.png": "d74e14b2c5ef622d0c9f04a29af144dd",
	"sprites/debris_03.png": "2cc643ae573d52c9505d76bcc127278a",
	"sprites/debris_04.png": "536e5b4fd79d9068dbaa02c82cfc220d",
	"sprites/debris_05.png": "de37210ce2512a3478067a02feea12b2",
	"sprites/debris_06.png": "8a99544722edc0b97e6413654eb53aea",
	"sprites/debris_07.png": "55977e2472d5a3692448409257629ecc",
	"sprites/debris_08.png": "b1bcf9e1bc5330050723e850250fa854",
	"sprites/large_01.png": "e3f3d563fe8116829bd58bdeddf648be",
	"sprites/large_02.png": "28a28225ab57cd610e8891a1a7cfb620",
	"sprites/large_03.png": "1cc6fcac1fcefd2f851bb40dd87bf77c",
	"sprites/large_04.png": "493f5b43f9ce149b743b282c18da2d06",
	"sprites/large_05.png": "0427e0220c5e3a34895048638e055134",
	"sprites/medium_01.png": "304aa6da5140f8931333e2010015e5d3",
	"sprites/medium_02.png": "d77de89060acffd732b06aec5141c196",
	"sprites/medium_03.png": "b8ce051f9be0c22ad3986ef409131c9c",
	"sprites/medium_04.png": "f61a6165338c13da2cad60280e6a9619",
	"sprites/medium_05.png": "08f4f6122f58ec45bc1a7f977e63681c",
	"sprites/medium_06.png": "a007628ad014ba1500f5314ed917d187",
	"sprites/medium_07.png": "7a079c615adf36f22348b89adb83bddd",
	"sprites/medium_08.png": "e662ec512d3b12be1e1e735d79e1c56b",
	"sprites/mossy_01.png": "2aa01e9d62f98918f458d49c5a3915c4",
	"sprites/mossy_02.png": "97ca409581e68def273cdb3b71fee60a",
	"sprites/mossy_03.png": "209e49c665df7fd047ee2a759007f3aa",
	"sprites/mossy_04.png": "ffcf5afc68de1c9f3f9296f0d1a7d769",
	"sprites/mossy_05.png": "3e6497451d1e0f7ad827d0fb7a627615",
	"sprites/mossy_06.png": "e3913277d5d7f2f1037134e0bff93b74",
	"sprites/small_01.png": "a1e7633beec7f26b6492a92f5f5d5a2b",
	"sprites/small_02.png": "7d6a2157bb5b337d531214f61c7edcfe",
	"sprites/small_03.png": "dbd052e04c797822799cdc61d1884329",
	"sprites/small_04.png": "f9828a0191465c2b0635802f68f6921c",
	"sprites/small_05.png": "0b55963b9bd16f02d9219bcd0813b15c",
	"sprites/small_06.png": "25bd528f739deed20497a653c5b691d9",
	"sprites/small_07.png": "f3321217811c4c019695581c4f3177ac",
	"sprites/small_08.png": "dfa9db9734867f05984830db2652b78b",
	"atlases/boulder.png": "96b26da0a08099949be7378ae0a42d10",
	"atlases/cluster.png": "f260bf777b5a6d430d3cf14a11f3978d",
	"atlases/debris.png": "cebcc24bd3b9285ff6abcd5b779ff857",
	"atlases/large.png": "2fbef0337123ae3a47c121b1e3ae1b8a",
	"atlases/medium.png": "38027783812228f871c5609a33d02fa8",
	"atlases/mossy.png": "b76706a3268feb8c8962b48c2cc46c32",
	"atlases/small.png": "de50f3e98a649c21bf9e3c7d5f269337",
	"manifest.json": "f0e753a5d64bc8cad8a02aeba7b88d32",
}

static var _entries: Array = []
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


## The individual sprite file.
static func texture(id: String) -> Texture2D:
	return load(DIR + entry(id)["file"])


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
static func make(id: String, use_atlas := false) -> Node2D:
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
	spr.texture = atlas_texture(id) if use_atlas else texture(id)
	spr.centered = false
	spr.offset = -origin(id)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.add_child(spr)
	return node
