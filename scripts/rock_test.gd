extends Node2D
## Rock validation scene (ENV-002 R1 Revision 2): the supplied natural rocks on the
## approved spring ground, with a stand-in for the farmer that has the real
## player's collision circle and sort point. Nothing here is part of the game.
##
## ROCK_SCENE picks the layout:
##   collection  every rock, taken from the category atlases (default)
##   sizes       the farmer beside one rock of each category
##   forest      rock formations along a forest edge
##   meadow      rocks scattered through a meadow
##   path        rocks beside a dirt path
##   grasses     every category on each of the five grass materials
##   debug       collision footprints, origins and Y-sort, with the farmer
##               actually walked into rocks from above and below
##   tufts       the five tufted rocks beside their tuft-free alternatives,
##               on each grass
## Contact shadows are drawn on their own layer under the Y-sorted rocks
## (ROCK_SHADOWS=0 hides them); ROCK_TUFT_FREE=1 swaps in the tuft-free
## alternatives everywhere.
## ROCK_DEBUG=1 adds the debug drawing to any layout. ROCK_SHOT=out.png saves
## a screenshot and quits; ROCK_ZOOM=x,y,w,h shows a close-up.
## The automated tests call run_checks() instead (movement and Y-sort).

const GroundLayers := preload("res://scripts/ground_layers.gd")
const Rocks := preload("res://scripts/rock_library.gd")
const FRAMES := preload("res://scripts/player_frames.gd")
const S := "res://assets/sprites/"

## The player's body (player.gd): node position, feet 13 px below it, and a
## circle of radius 8 centred 4 px below it.
const FEET := Vector2(0, 13)
const BODY_RADIUS := 8.0
const BODY_OFFSET := Vector2(0, 4)

var ground: GroundLayers
var things: Node2D
## Contact shadows: under `things`, never sorted with them.
var shadows: Node2D
var show_shadows := true
var tuft_free := false
var overlay: Node2D
var debug := false
## [farmer, label] pairs placed by the debug layout, for the overlay.
var farmers: Array = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if OS.get_environment("ROCK_CHECKS") != "" or get_meta("checks_only", false):
		return
	var layout := OS.get_environment("ROCK_SCENE")
	if layout == "":
		layout = "collection"
	debug = layout == "debug" or OS.get_environment("ROCK_DEBUG") != ""
	show_shadows = OS.get_environment("ROCK_SHADOWS") != "0"
	tuft_free = OS.get_environment("ROCK_TUFT_FREE") != ""
	shadows = Node2D.new()
	shadows.name = "Shadows"
	things = Node2D.new()
	things.name = "Things"
	things.y_sort_enabled = true
	call("_layout_" + layout)
	if shadows.get_parent() == null:
		add_child(shadows)
	shadows.visible = show_shadows
	add_child(things)
	overlay = Node2D.new()
	overlay.z_index = 100
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	if layout == "debug":
		await _walk_demo()
	overlay.queue_redraw()
	var zoom := OS.get_environment("ROCK_ZOOM")
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	if zoom != "":
		var z := Array(zoom.split(",")).map(func(v): return float(v))
		cam.position = Vector2(z[0], z[1])
		cam.zoom = Vector2.ONE * (960.0 / z[2])
	add_child(cam)
	cam.make_current()
	var shot := OS.get_environment("ROCK_SHOT")
	if shot != "":
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


# --- ground -----------------------------------------------------------------

func _ground(rows: Array, decorations := true) -> void:
	ground = GroundLayers.new()
	ground.batch = "spring"
	add_child(ground)
	ground.build(rows)
	add_child(shadows)
	if ground.decor:
		ground.decor.visible = decorations


func _fill(ch: String) -> Array:
	var rows := []
	for y in 20:
		rows.append(ch.repeat(30))
	return rows


func _paint(rows: Array, x: int, y: int, w: int, h: int, ch: String) -> void:
	for yy in range(y, y + h):
		var r: String = rows[yy]
		rows[yy] = r.substr(0, x) + ch.repeat(w) + r.substr(x + w)


# --- placing ----------------------------------------------------------------

func _rock(id: String, base: Vector2, use_atlas := false, tufts_off := tuft_free) -> Node2D:
	var n := Rocks.make(id, use_atlas, tufts_off)
	n.position = base
	things.add_child(n)
	shadows.add_child(Rocks.make_shadow(id, base))
	return n


## The farmer stand-in, with his feet at `feet`.
static func make_farmer(feet: Vector2, frame := "walk4_0") -> CharacterBody2D:
	var body := CharacterBody2D.new()
	body.name = "Farmer"
	body.collision_layer = 2
	body.collision_mask = 1
	body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = BODY_RADIUS
	cs.shape = c
	cs.position = BODY_OFFSET
	body.add_child(cs)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/player/%s.png" % frame)
	spr.centered = false
	spr.position = FEET - FRAMES.FRAMES[frame]
	body.add_child(spr)
	body.position = feet - FEET
	return body


func _farmer(feet: Vector2) -> CharacterBody2D:
	var f := make_farmer(feet)
	things.add_child(f)
	return f


func _stand(path: String, base: Vector2) -> void:
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.offset = Vector2(0, -spr.texture.get_height() / 2.0)
	spr.position = base
	things.add_child(spr)


func _label(text: String, pos: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = 90
	add_child(l)


# --- layouts ----------------------------------------------------------------

func _layout_collection() -> void:
	_ground(_fill("."), false)
	var rows := {"small": [56, 105], "medium": [110, 105], "large": [184, 120], "boulder": [296, 150],
		"mossy": [380, 120], "cluster": [466, 120], "debris": [530, 105]}
	for cat in rows:
		var y: float = rows[cat][0]
		_label(cat, Vector2(8, y - 14))
		var x := 110.0
		for id in Rocks.ids(cat):
			_rock(id, Vector2(x, y), true)
			_label(id.split("_")[1], Vector2(x - 6, y + 1))
			x += rows[cat][1]
	_label("ENV-002 R1 Revision 2: all 45 rocks, drawn from the 7 atlases (manifest rects), with contact shadows, on maintained grass", Vector2(8, 600))


func _layout_sizes() -> void:
	# The smallest and the largest rock of each category (by visible height),
	# each with the farmer beside it.
	_ground(_fill("m"), false)
	var cats := ["small", "medium", "large", "boulder", "mossy", "cluster", "debris"]
	for i in cats.size():
		var ids: Array = Rocks.ids(cats[i])
		ids.sort_custom(func(a, b): return _visible_height(a) < _visible_height(b))
		var col := i % 4
		var row := i / 4
		var x := 40.0 + col * 235.0
		var y := 200.0 + row * 290.0
		_label("%s: smallest | largest" % cats[i], Vector2(x - 10, y + 12))
		for j in 2:
			var id: String = ids[0] if j == 0 else ids[-1]
			var fp := Rocks.footprint(id)
			var bx := x + 18.0 + j * 105.0
			_rock(id, Vector2(bx, y))
			_farmer(Vector2(bx + (fp.end.x if fp.size.x > 0 else 14.0) + 20, y))
			_label(id.get_slice("_", 1), Vector2(bx - 8, y + 26))


func _visible_height(id: String) -> int:
	var img := Rocks.texture(id).get_image()
	var used := img.get_used_rect()
	return used.size.y


func _layout_forest() -> void:
	var rows := _fill("m")
	_paint(rows, 0, 0, 30, 6, "h")
	_paint(rows, 0, 6, 30, 3, "w")
	_paint(rows, 3, 9, 6, 2, "w")
	_paint(rows, 19, 9, 7, 2, "w")
	_ground(rows)
	for t in [["tree_big.png", 60, 120], ["tree_pine.png", 150, 90], ["tree_round.png", 250, 130],
			["tree_big.png", 360, 100], ["tree_pine.png", 470, 120], ["tree_big.png", 580, 96],
			["tree_round.png", 690, 128], ["tree_pine.png", 790, 92], ["tree_big.png", 900, 118],
			["tree_small.png", 200, 170], ["tree_small.png", 640, 176]]:
		_stand(S + t[0], Vector2(t[1], t[2]))
	# Formations where the forest floor meets the wild grass.
	for r in [["boulder_03", 120, 236], ["mossy_02", 182, 248], ["cluster_03", 240, 262], ["debris_07", 286, 276],
			["mossy_06", 420, 230], ["large_02", 474, 252], ["small_04", 512, 266], ["debris_06", 380, 268],
			["boulder_04", 700, 240], ["mossy_05", 760, 258], ["cluster_06", 820, 270], ["debris_08", 866, 284],
			["medium_03", 600, 286], ["small_06", 330, 330], ["debris_02", 560, 330], ["medium_07", 900, 340]]:
		_rock(r[0], Vector2(r[1], r[2]))
	_farmer(Vector2(560, 380))


func _layout_meadow() -> void:
	var rows := _fill("m")
	_paint(rows, 4, 12, 4, 2, "f")
	_paint(rows, 21, 4, 3, 2, "f")
	_paint(rows, 13, 8, 5, 4, ".")
	_ground(rows)
	for r in [["small_01", 80, 90], ["medium_05", 230, 130], ["debris_01", 300, 160], ["small_03", 420, 70],
			["large_03", 640, 150], ["debris_04", 690, 176], ["small_07", 760, 110], ["medium_01", 880, 200],
			["cluster_01", 130, 300], ["small_02", 330, 280], ["debris_05", 380, 330], ["mossy_01", 820, 340],
			["medium_08", 560, 420], ["small_05", 210, 470], ["debris_03", 120, 560], ["large_05", 380, 560],
			["small_08", 700, 520], ["cluster_04", 860, 590], ["medium_04", 560, 600], ["debris_02", 940, 420]]:
		_rock(r[0], Vector2(r[1], r[2]))
	_farmer(Vector2(480, 330))


func _layout_path() -> void:
	var rows := _fill("m")
	_paint(rows, 0, 9, 12, 2, "d")
	_paint(rows, 10, 6, 2, 4, "d")
	_paint(rows, 10, 5, 12, 2, "d")
	_paint(rows, 20, 5, 2, 10, "d")
	_paint(rows, 20, 13, 10, 2, "d")
	_paint(rows, 0, 0, 30, 3, ".")
	_ground(rows)
	for r in [["small_02", 60, 284], ["debris_01", 140, 352], ["medium_06", 250, 362], ["small_05", 300, 282],
			["debris_06", 296, 190], ["large_04", 420, 154], ["medium_03", 560, 238], ["small_08", 618, 150],
			["debris_03", 700, 260], ["boulder_02", 760, 290], ["mossy_04", 600, 420], ["debris_08", 600, 360],
			["small_01", 730, 520], ["cluster_05", 820, 520], ["medium_02", 930, 400], ["small_04", 420, 470]]:
		_rock(r[0], Vector2(r[1], r[2]))
	_farmer(Vector2(360, 192))


func _layout_grasses() -> void:
	var rows := _fill(".")
	var mats := [".", "m", "h", "w", "f"]
	for i in 5:
		_paint(rows, i * 6, 0, 6, 20, mats[i])
	_ground(rows, false)
	var names := ["maintained", "meadow", "shaded", "wild", "flowered"]
	var ys := {"small": 50, "medium": 104, "large": 180, "boulder": 296, "mossy": 380, "cluster": 466, "debris": 530}
	for i in 5:
		var cx := i * 192 + 96
		_label(names[i], Vector2(cx - 30, 2))
		for cat in ys:
			var list := Rocks.ids(cat)
			_rock(list[i % list.size()], Vector2(cx - 40, ys[cat]))
			_rock(list[(i + 2) % list.size()], Vector2(cx + 44, ys[cat]))
		_farmer(Vector2(cx, 620))


func _layout_tufts() -> void:
	var rows := _fill(".")
	var mats := [".", "m", "h", "w", "f"]
	for i in 5:
		_paint(rows, i * 6, 0, 6, 20, mats[i])
	_ground(rows, false)
	var names := ["maintained", "meadow", "shaded", "wild", "flowered"]
	for i in 5:
		var cx := i * 192 + 96
		_label(names[i], Vector2(cx - 30, 2))
		_label("as supplied | tuft-free", Vector2(cx - 56, 16))
		var y := 100.0
		for id in Rocks.TUFT_FREE:
			_rock(id, Vector2(cx - 44, y), false, false)
			_rock(id, Vector2(cx + 44, y), false, true)
			y += 110.0 if id.begins_with("cluster") else 90.0


func _layout_debug() -> void:
	_ground(_fill("m"), false)
	var places := [["boulder_01", 160, 250], ["large_03", 420, 240], ["mossy_06", 640, 240], ["cluster_02", 850, 240],
		["medium_01", 120, 500], ["small_03", 280, 500], ["debris_08", 420, 500], ["boulder_04", 700, 520]]
	for p in places:
		_rock(p[0], Vector2(p[1], p[2]))


## Debug layout: really walks farmers into rocks, from below (they stop in
## front) and from above (they stop behind), and past a boulder's front and back.
func _walk_demo() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var walks := [["boulder_01", Vector2(0, 1), "from below"], ["boulder_01", Vector2(0, -1), "from above"],
		["large_03", Vector2(0, 1), "from below"], ["large_03", Vector2(0, -1), "from above"],
		["mossy_06", Vector2(1, 0), "from the side"], ["cluster_02", Vector2(0, -1), "from above"],
		["medium_01", Vector2(0, 1), "from below"], ["small_03", Vector2(0, -1), "from above"],
		["debris_08", Vector2(0, 1), "walks over debris"]]
	for w in walks:
		var rock: Node2D = things.get_node(w[0])
		var fp := Rocks.footprint(w[0])
		var side: Vector2 = w[1]
		var start: Vector2
		if side.x != 0:
			start = rock.position + Vector2(fp.position.x - 40, fp.get_center().y + 9)
		elif side.y > 0:
			start = rock.position + Vector2(fp.get_center().x if fp.size.x > 0 else 0.0, 60)
		else:
			start = rock.position + Vector2(fp.get_center().x if fp.size.x > 0 else 0.0, -90)
		var f := _farmer(start)
		var dir := -side if side.y != 0 else side
		if w[0] == "debris_08":
			dir = Vector2(0, -1)
		await get_tree().physics_frame
		for i in 110:
			if f.move_and_collide(dir) and w[0] != "debris_08":
				break
			if w[0] == "debris_08" and f.position.y + FEET.y < rock.position.y - 6:
				break
		farmers.append([f, w[2]])
	# Behind and in front of the boulder at the bottom, walking past it.
	var b: Node2D = things.get_node("boulder_04")
	var bfp := Rocks.footprint("boulder_04")
	var behind := _farmer(b.position + Vector2(-110, bfp.position.y - 1))
	var front := _farmer(b.position + Vector2(-110, 18))
	await get_tree().physics_frame
	for i in 110:
		behind.move_and_collide(Vector2(1, 0))
		front.move_and_collide(Vector2(1, 0))
	farmers.append([behind, "walking behind"])
	farmers.append([front, "walking in front"])
	for pair in farmers:
		var f2: Node2D = pair[0]
		_label(pair[1], f2.position + Vector2(10, -34))


# --- debug drawing ------------------------------------------------------------

func _draw_overlay() -> void:
	if not debug:
		return
	for n in things.get_children():
		if not n.has_meta("rock_id"):
			continue
		var id: String = n.get_meta("rock_id")
		var p: Vector2 = n.position
		var o := Rocks.origin(id)
		var size: Vector2 = Rocks.texture(id).get_size()
		overlay.draw_rect(Rect2(p - o, size), Color(1, 1, 1, 0.35), false, 1.0)
		var fp := Rocks.footprint(id)
		if fp.size.x > 0:
			_draw_capsule(Rect2(p + fp.position, fp.size), Color(1, 0.2, 0.2))
		overlay.draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), Color(0, 1, 1), 1.0)
		overlay.draw_line(p + Vector2(0, -5), p + Vector2(0, 2), Color(0, 1, 1), 1.0)
	for pair in farmers:
		var f: Node2D = pair[0]
		overlay.draw_arc(f.position + BODY_OFFSET, BODY_RADIUS, 0, TAU, 24, Color(1, 1, 0), 1.0)
		overlay.draw_line(f.position + Vector2(-9, 0), f.position + Vector2(9, 0), Color(1, 0.3, 1), 1.0)


func _draw_capsule(r: Rect2, c: Color) -> void:
	var rad := r.size.y / 2.0
	var a := r.position + Vector2(rad, rad)
	var b := Vector2(r.end.x - rad, a.y)
	overlay.draw_arc(a, rad, PI / 2.0, PI * 1.5, 12, c, 1.0)
	overlay.draw_arc(b, rad, -PI / 2.0, PI / 2.0, 12, c, 1.0)
	overlay.draw_line(Vector2(a.x, r.position.y), Vector2(b.x, r.position.y), c, 1.0)
	overlay.draw_line(Vector2(a.x, r.end.y), Vector2(b.x, r.end.y), c, 1.0)


# --- automated checks ---------------------------------------------------------

## Movement and Y-sort checks for every rock, run by tests/smoke_test.gd.
## Each rock is placed alone at `at` and a farmer is walked into it from
## each side, and past its front and back. Returns {category: {check: [ids that failed]}}.
func run_checks(at: Vector2) -> Dictionary:
	var out := {}
	things = Node2D.new()
	things.y_sort_enabled = true
	add_child(things)
	for id in Rocks.ids():
		var cat := Rocks.category(id)
		if not out.has(cat):
			out[cat] = {}
		var rock := Rocks.make(id)
		rock.position = at
		things.add_child(rock)
		# The shadow is there too, on its own layer, to show it changes nothing.
		var shadow := Rocks.make_shadow(id, at)
		add_child(shadow)
		await get_tree().physics_frame
		var res := {}
		if Rocks.blocks(id):
			var fp := Rocks.footprint(id)
			var cx := at.x + fp.get_center().x
			# Up from below: stops with the body's top on the base line, in front.
			var f := _probe(Vector2(cx, at.y + 50), Vector2(0, -1))
			var below: CharacterBody2D = f[0]
			res["walking up from below is stopped at the base"] = f[1] and absf(below.position.y + BODY_OFFSET.y - BODY_RADIUS - at.y) <= 1.5
			res["a farmer stopped below sorts in front of it"] = below.position.y > rock.position.y
			# Down from above: stops at the footprint's top, behind.
			f = _probe(Vector2(cx, at.y + fp.position.y - 60), Vector2(0, 1))
			var above: CharacterBody2D = f[0]
			res["walking down from above is stopped at the footprint"] = f[1] and absf(above.position.y + BODY_OFFSET.y + BODY_RADIUS - (at.y + fp.position.y)) <= 1.5
			res["a farmer stopped above sorts behind it"] = above.position.y < rock.position.y
			# From each side, level with the footprint.
			var mid := at.y + fp.get_center().y - BODY_OFFSET.y + FEET.y
			f = _probe(Vector2(at.x + fp.position.x - 40, mid), Vector2(1, 0))
			res["walking in from the left is stopped at the footprint"] = f[1] and absf(f[0].position.x + BODY_RADIUS - (at.x + fp.position.x)) <= 1.5
			f = _probe(Vector2(at.x + fp.end.x + 40, mid), Vector2(-1, 0))
			res["walking in from the right is stopped at the footprint"] = f[1] and absf(f[0].position.x - BODY_RADIUS - (at.x + fp.end.x)) <= 1.5
			# Past the front (just below the base) and the back (just above the footprint).
			f = _probe(Vector2(at.x - 80, at.y + BODY_RADIUS - BODY_OFFSET.y + FEET.y + 1), Vector2(1, 0), 160)
			res["walking past just in front is not blocked"] = not f[1]
			f = _probe(Vector2(at.x - 80, at.y + fp.position.y - BODY_RADIUS - BODY_OFFSET.y + FEET.y - 1), Vector2(1, 0), 160)
			res["walking past just behind is not blocked, and sorts behind"] = not f[1] and f[0].position.y < rock.position.y
		else:
			var f2 := _probe(Vector2(at.x, at.y + 40), Vector2(0, -1), 80)
			res["debris never blocks (walked straight over it)"] = not f2[1]
			res["debris has no collision shape"] = not rock is CollisionObject2D
		res["its shadow is a plain sprite (no collision) outside the Y-sorted layer"] = shadow.get_parent() != things and shadow.get_child_count() == 0
		for k in res:
			if not out[cat].has(k):
				out[cat][k] = []
			if not res[k]:
				out[cat][k].append(id)
		shadow.queue_free()
		for n in things.get_children():
			n.queue_free()
		await get_tree().physics_frame
	return out


## Walks a farmer from `feet` one pixel at a time; returns [farmer, collided].
func _probe(feet: Vector2, dir: Vector2, steps := 120) -> Array:
	var f := make_farmer(feet)
	things.add_child(f)
	for i in steps:
		var col := f.move_and_collide(dir)
		if col:
			return [f, true]
	return [f, false]
