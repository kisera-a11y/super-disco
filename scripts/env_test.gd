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
## Run it from the editor, or for a screenshot:
##   ENV_SHOT=out.png [ENV_BATCH=cut (only the cut-from-reference art)]
##   [ENV_OLD=1 (the farm's previous art)] [ENV_ZOOM=x,y,w,h (a close-up, scaled up)]
##   godot --path . res://scenes/env_test.tscn

const GroundLayers := preload("res://scripts/ground_layers.gd")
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

var ground: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground = GroundLayers.new()
	ground.old_art = OS.get_environment("ENV_OLD") != ""
	ground.batch = "" if OS.get_environment("ENV_BATCH") == "cut" else "spring"
	add_child(ground)
	ground.build(MAP)
	# Things from the game, for scale: trees over the shaded ground, a crate
	# by the lane, and the farmer on the path.
	var things := Node2D.new()
	things.y_sort_enabled = true
	add_child(things)
	for t in [Vector2(70, 70), Vector2(150, 40), Vector2(740, 540), Vector2(700, 500)]:
		_stand(things, "res://assets/sprites/tree_round.png", t)
	_stand(things, "res://assets/sprites/crate.png", Vector2(800, 120))
	var farmer := _stand(things, "res://assets/sprites/player/walk4_0.png", Vector2(456, 322))
	var anchor: Vector2 = FRAMES.FRAMES["walk4_0"]
	farmer.offset = -anchor
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(cam)
	cam.make_current()
	if OS.get_environment("ENV_PLAIN") != "":
		# A plain lawn: the base grass alone, nothing on it, to judge repetition.
		ground.queue_free()
		ground = GroundLayers.new()
		ground.batch = "spring"
		add_child(ground)
		move_child(ground, 0)
		var lawn: Array[String] = []
		for y in MAP.size():
			lawn.append(".".repeat(MAP[0].length()))
		ground.build(lawn)
		ground.decor.visible = false
		for n in get_children():
			if n != ground and n is Node2D and not n is Camera2D:
				n.visible = false
	var zoom := OS.get_environment("ENV_ZOOM")
	if zoom != "":
		var z := zoom.split(",")
		var rect := Rect2(float(z[0]), float(z[1]), float(z[2]), float(z[3]))
		var k := minf(960.0 / rect.size.x, 640.0 / rect.size.y)
		cam.zoom = Vector2(k, k)
		cam.position = rect.position
	var shot := OS.get_environment("ENV_SHOT")
	if shot != "":
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _stand(parent: Node, path: String, base: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.offset = Vector2(0, -spr.texture.get_height() / 2.0)
	spr.position = base
	parent.add_child(spr)
	return spr
