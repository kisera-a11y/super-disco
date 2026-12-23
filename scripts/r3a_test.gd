extends "res://scripts/rock_test.gd"
## ENV-002 R3-A validation scene: the destruction stages of 17 R1 rocks.
## Isolated from the playable farm. Layouts come from ROCK_SCENE:
##   stages   - every rock: R1 as approved, then its five stages (default)
##   grasses  - rocks in three stages on all five grasses (R3A_STATES picks them)
##   debug    - footprints, origins, and farmers walked into rocks in each stage
## R3A_SET picks the candidate: r3a3 (default), r3a2 or r3a.
## ROCK_SHOT, ROCK_ZOOM and ROCK_SHADOWS work as in the R1 scene.

const R3A := preload("res://scripts/r3a_library.gd")

const ROW_STEP := {"small": 40, "medium": 48, "large": 60, "boulder": 68, "mossy": 58, "cluster": 58, "debris": 36}


func _ready() -> void:
	# The automated checks choose the set themselves.
	if not get_meta("checks_only", false):
		var set_name := OS.get_environment("R3A_SET")
		R3A.use(set_name if set_name != "" else "r3a3")
	if OS.get_environment("ROCK_SCENE") == "":
		OS.set_environment("ROCK_SCENE", "stages")
	await super()


func _r3a(id: String, base: Vector2, state: int) -> Node2D:
	var n := R3A.make(id, state)
	n.position = base
	things.add_child(n)
	shadows.add_child(R3A.make_shadow(id, base, state))
	return n


# --- layouts ----------------------------------------------------------------

func _layout_stages() -> void:
	_ground(_fill("."), false)
	var ids := R3A.ids()
	var cols := [ids.slice(0, 9), ids.slice(9)]
	var heads := ["R1 (approved)", "intact", "cracked", "heavy", "breaking", "rubble"]
	for c in 2:
		var x0 := 8 + c * 480
		for k in 6:
			_label(heads[k], Vector2(x0 + 66 + k * 68 - 20, 18))
		var y := 40.0
		for id in cols[c]:
			var cat := Rocks.category(id)
			y += ROW_STEP[cat]
			_label(id, Vector2(x0, y - 14))
			_rock(id, Vector2(x0 + 66 + 0 * 68 + 8, y))
			for s in 5:
				_r3a(id, Vector2(x0 + 66 + (s + 1) * 68 + 8, y), s)
	_label("ENV-002 %s at gameplay size (1x), on maintained grass, with R1 contact shadows (rubble: shrunk and faded)" % R3A.current.to_upper().replace("R3A", "R3-A"), Vector2(8, 2))


func _layout_grasses() -> void:
	var rows := _fill(".")
	var mats := [".", "m", "h", "w", "f"]
	for i in 5:
		_paint(rows, i * 6, 0, 6, 20, mats[i])
	_ground(rows, false)
	var names := ["maintained", "meadow", "shaded", "wild", "flowered"]
	var states := Array(OS.get_environment("R3A_STATES").split(",")).filter(func(v): return v != "").map(func(v): return int(v))
	if states.is_empty():
		states = [0, 2, 4]
	var pick := ["small_01", "medium_02", "large_01", "boulder_02", "mossy_02", "cluster_02", "debris_04", "medium_04", "cluster_04"]
	for i in 5:
		var cx := i * 192
		_label(names[i], Vector2(cx + 70, 2))
		var y := 20.0
		for id in pick:
			y += ROW_STEP[Rocks.category(id)] + 4
			for k in states.size():
				_r3a(id, Vector2(cx + 34 + k * 62, y), states[k])
	var stage_names := states.map(func(s): return R3A.STATES[s])
	_label("columns: " + " | ".join(stage_names), Vector2(8, 624))


## Rocks in each stage, with farmers walked into them (see _walk_demo).
func _layout_debug() -> void:
	_ground(_fill("m"), false)
	var places := [["boulder_02", 0, 120, 200], ["boulder_02", 2, 300, 200], ["large_02", 3, 480, 200], ["boulder_02", 4, 680, 200],
		["mossy_02", 1, 140, 470], ["cluster_04", 2, 340, 470], ["medium_02", 0, 540, 470], ["large_01", 4, 760, 470]]
	for p in places:
		_r3a(p[0], Vector2(p[2], p[3]), p[1])
		_label("%s: %s" % [p[0], R3A.STATES[p[1]]], Vector2(p[2] - 40, p[3] + 30))


func _walk_demo() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	for n in things.get_children():
		if not n.has_meta("r3a_id"):
			continue
		var id: String = n.get_meta("r3a_id")
		var state: int = n.get_meta("r3a_state")
		var at: Vector2 = n.position
		var fp := Rocks.footprint(id)
		var cx := at.x + fp.get_center().x
		if state >= R3A.RUBBLE:
			# Walked straight up through the rubble, stopping on top of it.
			var f := _probe(Vector2(cx, at.y + 40), Vector2(0, -1), 40)
			farmers.append([f[0], "through the rubble"])
		elif id.begins_with("boulder") or id.begins_with("mossy"):
			farmers.append([_probe(Vector2(cx, at.y + 50), Vector2(0, -1))[0], "from below"])
			farmers.append([_probe(Vector2(cx, at.y + fp.position.y - 60), Vector2(0, 1))[0], "from above"])
		elif id.begins_with("large") or id.begins_with("medium"):
			var mid := at.y + fp.get_center().y - BODY_OFFSET.y + FEET.y
			farmers.append([_probe(Vector2(at.x + fp.position.x - 40, mid), Vector2(1, 0))[0], "from the left"])
		else:
			var mid2 := at.y + fp.get_center().y - BODY_OFFSET.y + FEET.y
			farmers.append([_probe(Vector2(at.x + fp.end.x + 40, mid2), Vector2(-1, 0))[0], "from the right"])


func _draw_overlay() -> void:
	if not debug:
		return
	for n in things.get_children():
		if not n.has_meta("r3a_id"):
			continue
		var id: String = n.get_meta("r3a_id")
		var p: Vector2 = n.position
		var fp := Rocks.footprint(id)
		var solid: bool = n is CollisionObject2D and n.collision_layer != 0
		if fp.size.x > 0:
			_draw_capsule(Rect2(p + fp.position, fp.size), Color(1, 0.2, 0.2) if solid else Color(0.6, 0.6, 0.6, 0.6))
		overlay.draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), Color(0, 1, 1), 1.0)
		overlay.draw_line(p + Vector2(0, -5), p + Vector2(0, 2), Color(0, 1, 1), 1.0)
	for pair in farmers:
		var f: Node2D = pair[0]
		overlay.draw_arc(f.position + BODY_OFFSET, BODY_RADIUS, 0, TAU, 24, Color(1, 1, 0), 1.0)
		overlay.draw_line(f.position + Vector2(-9, 0), f.position + Vector2(9, 0), Color(1, 0.3, 1), 1.0)


# --- automated checks ---------------------------------------------------------

## Collision and Y-sort for every rock in every stage, run by
## tests/smoke_test.gd. Returns {check: [id:stage that failed]}.
func run_r3a_checks(at: Vector2) -> Dictionary:
	var out := {}
	things = Node2D.new()
	things.y_sort_enabled = true
	add_child(things)
	for id in R3A.ids():
		var fp := Rocks.footprint(id)
		for state in 5:
			var rock := R3A.make(id, state)
			rock.position = at
			things.add_child(rock)
			var shadow := R3A.make_shadow(id, at, state)
			add_child(shadow)
			await get_tree().physics_frame
			await get_tree().physics_frame
			var res := {}
			res["the sort point stays at the base in every stage"] = rock.position == at
			res["the shadow is a plain sprite outside the Y-sorted layer"] = shadow.get_parent() != things and shadow.get_child_count() == 0
			if not Rocks.blocks(id):
				res["debris never blocks"] = not _probe(Vector2(at.x, at.y + 40), Vector2(0, -1), 80)[1]
			elif state < R3A.RUBBLE:
				var cx := at.x + fp.get_center().x
				var f := _probe(Vector2(cx, at.y + 50), Vector2(0, -1))
				res["blocks from below at the base, and sorts in front (until rubble)"] = f[1] and absf(f[0].position.y + BODY_OFFSET.y - BODY_RADIUS - at.y) <= 1.5 and f[0].position.y > at.y
				f = _probe(Vector2(cx, at.y + fp.position.y - 60), Vector2(0, 1))
				res["blocks from above at the footprint, and sorts behind (until rubble)"] = f[1] and absf(f[0].position.y + BODY_OFFSET.y + BODY_RADIUS - (at.y + fp.position.y)) <= 1.5 and f[0].position.y < at.y
				var mid := at.y + fp.get_center().y - BODY_OFFSET.y + FEET.y
				f = _probe(Vector2(at.x + fp.position.x - 40, mid), Vector2(1, 0))
				var left_ok: bool = f[1] and absf(f[0].position.x + BODY_RADIUS - (at.x + fp.position.x)) <= 1.5
				f = _probe(Vector2(at.x + fp.end.x + 40, mid), Vector2(-1, 0))
				res["blocks from the left and right at the footprint (until rubble)"] = left_ok and f[1] and absf(f[0].position.x - BODY_RADIUS - (at.x + fp.end.x)) <= 1.5
				f = _probe(Vector2(at.x - 80, at.y + fp.position.y - BODY_RADIUS - BODY_OFFSET.y + FEET.y - 1), Vector2(1, 0), 160)
				res["walking past just behind is not blocked, and sorts behind"] = not f[1] and f[0].position.y < at.y
			else:
				var through := _probe(Vector2(at.x + fp.get_center().x, at.y + 40), Vector2(0, -1), 90)
				res["rubble has no collision and is walked straight through"] = not through[1] and rock.collision_layer == 0
			for k in res:
				if not out.has(k):
					out[k] = []
				if not res[k]:
					out[k].append("%s:%s" % [id, R3A.STATES[state]])
			shadow.queue_free()
			for n in things.get_children():
				n.queue_free()
			await get_tree().physics_frame
	return out
