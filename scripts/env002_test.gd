extends "res://scripts/rock_test.gd"
## ENV-002 R2 test scene: destructible rocks and mineral deposits on the
## approved spring ground. Nothing here is part of the game, and nothing is
## placed on the playable farm.
##
## ENV2_SCENE picks the layout:
##   rocks       every rock family in all five states, at gameplay size
##   ores        every mineral deposit in all five states, at gameplay size
##   native      every family's intact frame at the supplied size (scale 1)
##   grasses     each category and a sample of ores on the five grasses
##   sizes       the farmer beside each category
##   debug       footprints, origins and Y-sort, farmers walked into deposits
##   mining      the real player mining: ENV2_MINE_T=seconds after the swing
##               starts (wind-up, impact with sparks, breaking with dust)
##   effects     the spark, dust and fragment frames in sequence
## ENV2_SHOT=out.png saves a screenshot and quits; ENV2_ZOOM=x,y,w,h zooms.
## The automated tests call run_r2_checks() instead.

const Data := preload("res://scripts/mineral_data.gd")
const Lib := preload("res://scripts/destructible_library.gd")
const FieldScript := preload("res://scripts/deposit_field.gd")
const PlayerScript := preload("res://scripts/player.gd")

var field: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if get_meta("checks_only", false):
		return
	var layout := OS.get_environment("ENV2_SCENE")
	if layout == "":
		layout = "rocks"
	debug = layout == "debug"
	shadows = Node2D.new()
	things = Node2D.new()
	things.name = "Things"
	things.y_sort_enabled = true
	field = FieldScript.new()
	field.holder = things
	field.notify = false
	add_child(field)
	await call("_r2_" + layout)
	if shadows.get_parent() == null:
		add_child(shadows)
	add_child(things)
	overlay = Node2D.new()
	overlay.z_index = 100
	overlay.draw.connect(_draw_r2_overlay)
	add_child(overlay)
	if layout == "debug":
		await _r2_walk_demo()
	if layout == "mining":
		await _r2_mine_demo()
	overlay.queue_redraw()
	var zoom := OS.get_environment("ENV2_ZOOM")
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	if zoom != "":
		var z := Array(zoom.split(",")).map(func(v): return float(v))
		cam.position = Vector2(z[0], z[1])
		cam.zoom = Vector2.ONE * (960.0 / z[2])
	add_child(cam)
	cam.make_current()
	var shot := OS.get_environment("ENV2_SHOT")
	if shot != "":
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _deposit(family: String, base: Vector2, state := 0) -> Node:
	var r: Node = field.add(family, base)
	if state == 4:
		r.set_state({"broken": true})
	elif state == 3:
		# "Breaking" is shown only for a moment as it breaks: shown here
		# on a rock one blow from breaking.
		r.set_state({"damage": r.hp() - 1})
		r.sprite.texture = Lib.frame(family, 3)
	elif state > 0:
		r.set_state({"damage": int(ceil(Data.STATE_AT[state] * r.hp()))})
	return r


func _rock_families() -> Array:
	return Lib.families().filter(func(f): return Data.category(f) != "ore")


func _ore_families() -> Array:
	return Lib.families().filter(func(f): return Data.category(f) == "ore")


## Visible height of a family's intact frame, at its gameplay size.
func _height(family: String) -> float:
	return Lib.region_image(Lib.frame_key(family, 0)).get_used_rect().size.y * float(Data.family_info(family)["scale"])


## Families in two columns, each row its five states, at gameplay size.
func _state_table(fams: Array, title: String) -> void:
	_ground(_fill("."), false)
	var half := int(ceil(fams.size() / 2.0))
	for col in 2:
		var y := 40.0
		for i in range(col * half, mini(fams.size(), (col + 1) * half)):
			var f: String = fams[i]
			var h := maxf(_height(f), 20.0)
			y += h + 6.0
			var x0 := 30.0 + col * 480.0
			_label(f, Vector2(x0 - 22, y - 12))
			for s in 5:
				_deposit(f, Vector2(x0 + 80 + s * 72, y), s)
			y += 10.0
	_label(title + "   columns: intact | cracked | heavily cracked | breaking | broken (rubble)", Vector2(8, 4))


func _r2_rocks() -> void:
	_state_table(_rock_families(), "ENV-002 R2 rocks at gameplay size (scale from mineral_data.gd)")


func _r2_ores() -> void:
	_state_table(_ore_families(), "ENV-002 R2 mineral deposits at gameplay size (scale 0.75)")


## Every family's intact frame as supplied (scale 1), with its region box.
func _r2_native() -> void:
	_ground(_fill("."), false)
	var fams := Lib.families()
	for i in fams.size():
		var x := 40.0 + (i % 10) * 92.0
		var y := 90.0 + (i / 10) * 150.0
		var spr := Sprite2D.new()
		spr.texture = Lib.frame(fams[i], 0)
		spr.centered = false
		spr.position = Vector2(x - 32, y - 60)
		things.add_child(spr)
		_label(fams[i], Vector2(x - 30, y + 6))
	_label("ENV-002 R2: every family's intact frame as supplied (scale 1): all are drawn 58 px wide", Vector2(8, 4))


func _r2_grasses() -> void:
	var rows := _fill(".")
	var mats := [".", "m", "h", "w", "f"]
	for i in 5:
		_paint(rows, i * 6, 0, 6, 20, mats[i])
	_ground(rows, false)
	var names := ["maintained", "meadow", "shaded", "wild", "flowered"]
	var sample := ["small_a", "medium_b", "large_a", "boulder_a", "mossy_a", "cluster_b", "debris", "copper", "iron", "gold", "crystal", "emerald"]
	for i in 5:
		var cx := i * 192 + 96
		_label(names[i], Vector2(cx - 30, 4))
		for j in sample.size():
			var col := j % 2
			var row := j / 2
			_deposit(sample[j], Vector2(cx - 44 + col * 88, 80 + row * 96 + (col * 40)))


func _r2_sizes() -> void:
	_ground(_fill("m"), false)
	var sample := ["small_a", "medium_a", "large_a", "boulder_a", "mossy_a", "cluster_a", "debris", "gold"]
	for i in sample.size():
		var x := 70.0 + (i % 4) * 230.0
		var y := 230.0 + (i / 4) * 260.0
		var r := _deposit(sample[i], Vector2(x, y))
		_farmer(Vector2(x + r.footprint().end.x + 22, y))
		_label("%s (%s)" % [sample[i], Data.family_info(sample[i])["category"]], Vector2(x - 30, y + 10))


func _r2_effects() -> void:
	_ground(_fill("."), false)
	var row := 0
	for fx in ["spark", "dust", "fragments"]:
		var frames := Lib.effect_frames(fx)
		for i in frames.size():
			var spr := Sprite2D.new()
			spr.texture = frames[i]
			spr.centered = false
			spr.position = Vector2(40 + i * 120, 60 + row * 180)
			things.add_child(spr)
		_label(fx + " (7 frames)", Vector2(40, 40 + row * 180))
		row += 1


# --- debug ------------------------------------------------------------------

func _r2_debug() -> void:
	_ground(_fill("."), false)
	_deposit("boulder_a", Vector2(150, 230))
	_deposit("large_b", Vector2(400, 230))
	_deposit("medium_a", Vector2(620, 230))
	_deposit("cluster_c", Vector2(820, 230))
	_deposit("gold", Vector2(200, 480))
	_deposit("small_b", Vector2(420, 480))
	_deposit("debris", Vector2(600, 480), 4)
	_deposit("mossy_b", Vector2(800, 480))


func _r2_walk_demo() -> void:
	await get_tree().physics_frame
	var plan := [["boulder_a", Vector2(150, 230), Vector2.UP, "from below"], ["boulder_a", Vector2(150, 230), Vector2.DOWN, "from above"],
		["large_b", Vector2(400, 230), Vector2.RIGHT, "from the left"], ["medium_a", Vector2(620, 230), Vector2.LEFT, "from the right"],
		["cluster_c", Vector2(820, 230), Vector2.DOWN, "from above"], ["gold", Vector2(200, 480), Vector2.UP, "from below"],
		["small_b", Vector2(420, 480), Vector2.DOWN, "from above"], ["mossy_b", Vector2(800, 480), Vector2.LEFT, "from the right"]]
	for p in plan:
		var start: Vector2 = p[1] - p[2] * 60.0
		var f := _farmer(start)
		for i in 80:
			if f.move_and_collide(p[2] * 1.0):
				break
		var l := Label.new()
		l.text = p[3]
		l.add_theme_font_size_override("font_size", 8)
		l.position = f.position + Vector2(10, -22)
		l.z_index = 101
		add_child(l)
		farmers.append([f, l])
	# Walks over the rubble: it no longer blocks.
	var w := _farmer(Vector2(560, 480))
	for i in 80:
		if w.move_and_collide(Vector2.RIGHT):
			break


func _draw_r2_overlay() -> void:
	if not debug:
		return
	for rock in field.deposits.values():
		var fp: Rect2 = rock.footprint()
		fp.position += rock.position
		if not rock.broken:
			_draw_capsule(fp, Color(1, 0.2, 0.2, 0.9))
		overlay.draw_line(rock.position + Vector2(-4, 0), rock.position + Vector2(4, 0), Color.CYAN)
		overlay.draw_line(rock.position + Vector2(0, -4), rock.position + Vector2(0, 4), Color.CYAN)
	for c in things.get_children():
		if c is CharacterBody2D:
			overlay.draw_arc(c.position + BODY_OFFSET, BODY_RADIUS, 0, TAU, 24, Color(1, 1, 0, 0.9))
			overlay.draw_circle(c.position + FEET, 1.5, Color(1, 0.4, 0.8))


# --- mining with the real player --------------------------------------------

## The real player (player.gd) with this scene's deposits, facing a rock.
func make_player(pos: Vector2, facing: Vector2) -> CharacterBody2D:
	var p: CharacterBody2D = PlayerScript.new()
	p.deposits = field
	p.frozen = true
	p.position = pos
	p.facing = facing
	things.add_child(p)
	return p


func _r2_mining() -> void:
	_ground(_fill("."), false)
	_deposit("medium_a", Vector2(480, 330))


func _r2_mine_demo() -> void:
	var t := float(OS.get_environment("ENV2_MINE_T")) if OS.get_environment("ENV2_MINE_T") != "" else 0.16
	var rock: Node = field.deposits.values()[0]
	rock.set_state({"damage": rock.hp() - 1})
	# Beside the rock, its body level with the footprint.
	var fp: Rect2 = rock.footprint()
	var p := make_player(Vector2(480 + fp.position.x - BODY_RADIUS - 6, 330 + fp.get_center().y - BODY_OFFSET.y), Vector2.RIGHT)
	await get_tree().physics_frame
	# Game time runs at 1/20 speed so the picture lands on the moment asked
	# for even when rendering is slow, then stops there.
	Engine.time_scale = 0.05
	p.smash()
	await get_tree().create_timer(t, true, false, false).timeout
	Engine.time_scale = 0.0


# --- automated checks (tests/smoke_test.gd) ---------------------------------

## Collision and Y-sort for every family, far from the farm: the same
## walks as the approved R1 rocks. Returns {check: [failures]}.
func run_r2_checks(at: Vector2) -> Dictionary:
	var out := {}
	things = Node2D.new()
	things.y_sort_enabled = true
	add_child(things)
	field = FieldScript.new()
	field.holder = things
	field.notify = false
	add_child(field)
	for fam in Lib.families():
		var rock: Node = field.add(fam, at)
		await get_tree().physics_frame
		var res := {}
		var fp: Rect2 = rock.footprint()
		var cx := at.x + fp.get_center().x
		var f := _probe(Vector2(cx, at.y + 50), Vector2(0, -1))
		var below: CharacterBody2D = f[0]
		res["walking up from below is stopped at the base"] = f[1] and absf(below.position.y + BODY_OFFSET.y - BODY_RADIUS - at.y) <= 1.5
		res["a farmer stopped below sorts in front of it"] = below.position.y > rock.position.y
		f = _probe(Vector2(cx, at.y + fp.position.y - 60), Vector2(0, 1))
		var above: CharacterBody2D = f[0]
		res["walking down from above is stopped at the footprint"] = f[1] and absf(above.position.y + BODY_OFFSET.y + BODY_RADIUS - (at.y + fp.position.y)) <= 1.5
		res["a farmer stopped above sorts behind it"] = above.position.y < rock.position.y
		var mid := at.y + fp.get_center().y - BODY_OFFSET.y + FEET.y
		f = _probe(Vector2(at.x + fp.position.x - 40, mid), Vector2(1, 0))
		res["walking in from the left is stopped at the footprint"] = f[1] and absf(f[0].position.x + BODY_RADIUS - (at.x + fp.position.x)) <= 1.5
		f = _probe(Vector2(at.x + fp.end.x + 40, mid), Vector2(-1, 0))
		res["walking in from the right is stopped at the footprint"] = f[1] and absf(f[0].position.x - BODY_RADIUS - (at.x + fp.end.x)) <= 1.5
		f = _probe(Vector2(at.x - 80, at.y + BODY_RADIUS - BODY_OFFSET.y + FEET.y + 1), Vector2(1, 0), 160)
		res["walking past just in front is not blocked"] = not f[1]
		f = _probe(Vector2(at.x - 80, at.y + fp.position.y - BODY_RADIUS - BODY_OFFSET.y + FEET.y - 1), Vector2(1, 0), 160)
		res["walking past just behind is not blocked, and sorts behind"] = not f[1] and f[0].position.y < rock.position.y
		# Broken: the rubble no longer blocks.
		rock.set_state({"broken": true})
		await get_tree().physics_frame
		f = _probe(Vector2(cx, at.y + 50), Vector2(0, -1), 100)
		res["its rubble doesn't block (walked straight through)"] = not f[1]
		for k in res:
			if not out.has(k):
				out[k] = []
			if not res[k]:
				out[k].append(fam)
		field.deposits.erase(rock.key)
		for n in things.get_children():
			n.queue_free()
		await get_tree().physics_frame
	return out
