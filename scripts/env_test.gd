extends Node2D
## Environmental test area (Stage A.1): one gameplay screen (30 x 20 tiles,
## 960 x 640) of the ENV-001 ground art, with the farmer, a tree, a crate and
## tilled soil for scale. Nothing here is part of the game.
##
## Run it from the editor, or for a screenshot:
##   ENV_SHOT=out.png [ENV_OLD=1 (the previous art)] godot --path . res://scenes/env_test.tscn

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
	"..............dd..............",
	"...nn.........dd......hhh.....",
	"..nnnn........dd.....hhhhh....",
	"...nn.........dd....hhhhhhh..w",
	"mmm...........dd.....hhhhh..ww",
	"mmmm..........dd............ww",
]

var ground: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground = GroundLayers.new()
	ground.old_art = OS.get_environment("ENV_OLD") != ""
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
