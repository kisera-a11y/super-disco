extends Node2D
## Environmental test area (Stage A.1): one gameplay screen (30 x 20 tiles,
## 960 x 640) of the ENV-001 ground art, with the farmer, a tree, a crate and
## tilled soil for scale. Nothing here is part of the game.
##
## It draws the supplied spring batch (assets/env/env001/spring/) where there
## is one, and the art cut from the reference sheets for the rest. The dirt
## dots and blocks in the bottom-left corner put every one of the 16 path
## shapes on screen.
##
## ENV_SCENE=lab shows the original material lab (MAP, used by the tests);
## the default is the designed garden scene (GARDEN). ENV_PLAIN=<material>
## fills the screen with one material and nothing on it (ENV_FARMER=1 keeps
## the farmer, centred); ENV_CUT=meadow,shaded,... draws those materials from
## the reference cuts instead of the supplied art, for comparisons.
##
## Run it from the editor, or for a screenshot:
##   ENV_SHOT=out.png [ENV_BATCH=cut (only the cut-from-reference art)]
##   [ENV_OLD=1 (the farm's previous art)] [ENV_ZOOM=x,y,w,h (a close-up, scaled up)]
##   godot --path . res://scenes/env_test.tscn

const GroundLayers := preload("res://scripts/ground_layers.gd")
const Lib := preload("res://scripts/env_library.gd")
const FRAMES := preload("res://scripts/player_frames.gd")

## . maintained  m meadow  h shaded  w wild  f flowered  r rocky  g mossy
## n worn  d dirt path  c cobblestone  s tilled soil  S watered soil
const MAP := [
	"hhhhhh....................wwww",
	"hhhhh.......mmmm..........wwww",
	"hhh.......mmmmmmm.........www.",
	"cccccccccccccccccccccccc..ww..",
	"cccccccccccccccccccccccc......",
	"......nnn.dd....mmmmm.........",
	".......n..dd...mmffffmm.......",
	"..........dd...mffffffm....ww.",
	"..........ddn..mmffffmm...www.",
	"..........ddd...mmmmmm....www.",
	"....ssssss.ddd...........gggw.",
	"....SSSsss..ddd.........ggrrr.",
	"....SSSsss...ddd........grrrr.",
	"....ssssss....dd.........rrr..",
	".....dd.......dd..............",
	".d.d..........dd......hhh.....",
	"..d...........dd.....hhhhh....",
	".....dd.......dd....hhhhhhh..w",
	"mm...d..d.....dd.....hhhhh..ww",
	"mmmm...dd.....dd............ww",
]

## The designed scene: a farmhouse, its tilled plot and
## well on maintained grass; a dirt track east and south through open meadow;
## a forest edge along the top right (shaded under the trees, wild grass at
## its edge); a lone tree with its shade; an overgrown corner bottom right;
## small flower patches by the well, the fork and the track.
const GARDEN := [
	"mmmmmmmmmmmmmmwwhhhhhhhhhhhhhh",
	"mm.......mmmmwwhhhhhhhhhhhhhhh",
	"m..........mmmwwhhhhhhhhhhhhhh",
	"m...........mmwwwhhhhhhhhhhhhw",
	"m.............mwwwwhhhwwhhhwww",
	"m..............mwwwwwwwmwwwwmm",
	"m.......ff......mmmwwmmmmmmmmm",
	"m.......f........mmmmmmmmmmmmm",
	"mm..ddddddddddddddmmmmmmmmmmmm",
	"mm..ddddddddddddddddmmmmmmmmmm",
	"mm....dd........ffddddmmmhhmmm",
	"mm....dd.........mmmdddmhhhhmm",
	"mm.ssss.........mmmmmmddmhhmmm",
	"mm.sSSs.......mmmmmmmmfddmmmmm",
	"mm.ssss.....mmmmmmmmmmmdddmmww",
	"mmm.......mmmmmmmmmmmmmmmddwww",
	"mmmm...mmmmmmmmmmmmmmmmmmfddwh",
	"mmmmmmmmmmmmmmmmmmmmmmmwwwddhh",
	"mmmmmmmmmmmmmmmmmmmmmmmwwhddhh",
	"mmmmmmmmmmmmmmmmmmmmmmwwhhhddh",
]

## Puts all 15 transition shapes of a material on screen (X = the material):
## single spots, diagonal pairs both ways, strips, an L, a bay and a ring.
const SAMPLER := [
	".............",
	".X...XX......",
	"..X..XXX.....",
	".....X....X..",
	".XX......X...",
	"......XXX....",
	"..X.X.X.X....",
	"......XXX....",
	".............",
]
## An organic patch with outside corners, inside corners and a notch.
const BLOB := [
	"..............",
	"....XXXX......",
	"...XXXXXXX....",
	"..XXXXXXXXX...",
	"..XXXX..XXXX..",
	"...XXX...XXX..",
	"....XXXXXXX...",
	"......XXX.....",
	"..............",
]

var ground: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var plain := OS.get_environment("ENV_PLAIN")
	var lab := OS.get_environment("ENV_SCENE") == "lab"
	var rows: Array = MAP if lab else GARDEN
	var scene := OS.get_environment("ENV_SCENE")
	if scene == "shapes" or scene == "blobs":
		# Four quadrants on maintained grass: meadow, shaded / wild, flowered.
		var pattern: Array = SAMPLER if scene == "shapes" else BLOB
		rows = []
		for y in 20:
			rows.append(".".repeat(30))
		var quads := [["m", 1, 1], ["h", 16, 1], ["w", 1, 11], ["f", 16, 11]]
		for q in quads:
			for py in pattern.size():
				var row: String = rows[q[2] + py]
				for px in pattern[py].length():
					if pattern[py][px] == "X":
						row = row.substr(0, q[1] + px) + q[0] + row.substr(q[1] + px + 1)
				rows[q[2] + py] = row
	if plain != "":
		var ch := "."
		for k in Lib.LEGEND:
			if Lib.LEGEND[k] == plain:
				ch = k
		rows = []
		for y in 20:
			rows.append(ch.repeat(30))
	ground = GroundLayers.new()
	ground.old_art = OS.get_environment("ENV_OLD") != ""
	ground.batch = "" if OS.get_environment("ENV_BATCH") == "cut" else "spring"
	if OS.get_environment("ENV_CUT") != "":
		ground.cut_only = Array(OS.get_environment("ENV_CUT").split(","))
	add_child(ground)
	ground.build(rows)
	print("ENV build: %.1f ms, %d layers, %d tiles, %d decorations" % [ground.build_ms, ground.layers.size(), _tile_count(), ground.decor.get_child_count() if ground.decor else 0])
	var things := Node2D.new()
	things.y_sort_enabled = true
	add_child(things)
	var farmer: Sprite2D
	if plain != "" or scene == "shapes" or scene == "blobs":
		ground.decor.visible = false
		if OS.get_environment("ENV_FARMER") != "":
			farmer = _stand(things, "res://assets/sprites/player/walk4_0.png", Vector2(480, 330))
	elif lab:
		# Things from the game, for scale: trees over the shaded ground, a crate
		# by the lane, and the farmer on the path.
		for t in [Vector2(70, 70), Vector2(150, 40), Vector2(740, 540), Vector2(700, 500)]:
			_stand(things, "res://assets/sprites/tree_round.png", t)
		_stand(things, "res://assets/sprites/crate.png", Vector2(800, 120))
		farmer = _stand(things, "res://assets/sprites/player/walk4_0.png", Vector2(456, 322))
	else:
		_dress_garden(things)
		farmer = _stand(things, "res://assets/sprites/player/walk4_0.png", Vector2(372, 300))
	if farmer:
		var anchor: Vector2 = FRAMES.FRAMES["walk4_0"]
		farmer.offset = -anchor
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(cam)
	cam.make_current()
	var zoom := OS.get_environment("ENV_ZOOM")
	if zoom != "":
		var z := zoom.split(",")
		var rect := Rect2(float(z[0]), float(z[1]), float(z[2]), float(z[3]))
		var k := minf(960.0 / rect.size.x, 640.0 / rect.size.y)
		cam.zoom = Vector2(k, k)
		cam.position = rect.position
	if OS.get_environment("ENV_VERIFY") != "":
		# Rendering check: hide everything but the ground layers, draw a frame,
		# then rebuild the expected screen pixel by pixel straight from the
		# source PNGs (each layer's atlas coordinates, offset and alpha) and
		# compare. Any difference would come from the renderer, not the art.
		for n in get_children():
			if n != ground and n is CanvasItem and not n is Camera2D:
				n.visible = false
		if ground.decor:
			ground.decor.visible = false
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var got := get_viewport().get_texture().get_image()
		got.convert(Image.FORMAT_RGBA8)
		var report := _verify_render(got)
		print("ENV verify: %d of %d pixels differ from the source PNGs (largest difference %.3f); %d tiles off the 32 px atlas grid; %d screen pixels with no opaque ground" % report)
		var shot_v := OS.get_environment("ENV_SHOT")
		if shot_v != "":
			got.save_png(shot_v)
		get_tree().quit()
		return
	var shot := OS.get_environment("ENV_SHOT")
	if shot != "":
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


## Rebuilds the screen from the source images: for each ground layer in
## drawing order, each tile's atlas region (which must sit on the 32 px grid)
## composited with its alpha. Returns [differing pixels, total, largest
## difference, misaligned tiles, uncovered pixels].
func _verify_render(got: Image) -> Array:
	var w := got.get_width()
	var h := got.get_height()
	var expected := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var images := {}
	var misaligned := 0
	for layer in ground.get_children():
		if not layer is TileMapLayer or not layer.visible:
			continue
		var off: Vector2 = layer.position
		for c in layer.get_used_cells():
			var src: TileSetAtlasSource = ground.tile_set.get_source(layer.get_cell_source_id(c))
			var at: Vector2i = layer.get_cell_atlas_coords(c)
			var region := src.get_tile_texture_region(at)
			if region.position.x % 32 != 0 or region.position.y % 32 != 0 or region.size != Vector2i(32, 32):
				misaligned += 1
			var key := src.texture.get_rid().get_id()
			if not images.has(key):
				var im := src.texture.get_image()
				im.convert(Image.FORMAT_RGBA8)
				images[key] = im
			var img: Image = images[key]
			for y in 32:
				var sy: int = int(off.y) + c.y * 32 + y
				if sy < 0 or sy >= h:
					continue
				for x in 32:
					var sx: int = int(off.x) + c.x * 32 + x
					if sx < 0 or sx >= w:
						continue
					var col := img.get_pixel(region.position.x + x, region.position.y + y)
					if col.a <= 0.0:
						continue
					var under := expected.get_pixel(sx, sy)
					expected.set_pixel(sx, sy, under.lerp(Color(col.r, col.g, col.b, 1.0), col.a))
	var differ := 0
	var worst := 0.0
	var uncovered := 0
	for y in h:
		for x in w:
			var e := expected.get_pixel(x, y)
			if e.a < 1.0:
				uncovered += 1
			var g := got.get_pixel(x, y)
			var d := maxf(absf(e.r - g.r), maxf(absf(e.g - g.g), absf(e.b - g.b)))
			if d > 1.5 / 255.0:
				differ += 1
			worst = maxf(worst, d)
	return [differ, w * h, worst, misaligned, uncovered]


func _tile_count() -> int:
	var n := 0
	for k in ground.layers:
		n += ground.layers[k].get_used_cells().size()
	return n


## Props for the garden scene, each standing at its base point.
func _dress_garden(things: Node2D) -> void:
	var S := "res://assets/sprites/"
	_stand(things, S + "house.png", Vector2(144, 258))
	_stand(things, S + "prop_mailbox.png", Vector2(236, 276))
	_stand(things, S + "well.png", Vector2(368, 250))
	_stand(things, S + "signboard.png", Vector2(500, 352))
	_stand(things, S + "hay_bale.png", Vector2(244, 470))
	# The forest edge, top right: shaded ground beneath, wild grass in front.
	for t in [[S + "tree_big.png", Vector2(540, 92)], [S + "tree_pine.png", Vector2(618, 60)],
			[S + "tree_big.png", Vector2(704, 104)], [S + "tree_round.png", Vector2(786, 64)],
			[S + "tree_big.png", Vector2(872, 110)], [S + "tree_pine.png", Vector2(944, 70)],
			[S + "tree_round.png", Vector2(600, 128)], [S + "tree_small.png", Vector2(828, 136)]]:
		_stand(things, t[0], t[1])
	# A lone tree in the meadow, and the overgrown corner.
	_stand(things, S + "tree_big.png", Vector2(820, 386))
	_stand(things, S + "tree_pine.png", Vector2(924, 610))
	_stand(things, S + "tree_round.png", Vector2(968, 520))
	_stand(things, S + "stump.png", Vector2(780, 588))
	_stand(things, S + "rock_mid.png", Vector2(734, 548))
	_stand(things, S + "bush.png", Vector2(46, 214))


func _stand(parent: Node, path: String, base: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.offset = Vector2(0, -spr.texture.get_height() / 2.0)
	spr.position = base
	parent.add_child(spr)
	return spr
