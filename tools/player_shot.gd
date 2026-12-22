extends Node2D
## Renders the farmer in every animation he has, in a grid, for checking the
## character sheet's frames in the game (and for the README).
## Run: SHOT_OUT=out.png [SHOT_T=0.5 (how far through actions)] [SHOT_TOOLS=1 (each
##      farm tool at basic, iron and gold)] \
##      godot --path . res://tools/player_shot.tscn

const PlayerScript := preload("res://scripts/player.gd")

## label, facing, set-up
var STATES := [
	["idle", Vector2.DOWN, {}], ["idle", Vector2.RIGHT, {}], ["idle", Vector2.UP, {}],
	["walk", Vector2.DOWN, {"moving": true}], ["walk", Vector2.LEFT, {"moving": true}],
	["walk", Vector2.UP, {"moving": true}],
	["run", Vector2.DOWN, {"moving": true, "running": true}], ["run", Vector2.RIGHT, {"moving": true, "running": true}],
	["roll", Vector2.RIGHT, {"roll": true}],
	["hoe", Vector2.RIGHT, {"swing": "hoe"}], ["water", Vector2.RIGHT, {"swing": "water"}],
	["axe", Vector2.RIGHT, {"swing": "axe"}], ["mallet", Vector2.RIGHT, {"swing": "mallet"}],
	["scythe", Vector2.RIGHT, {"swing": "scythe"}], ["hammer", Vector2.RIGHT, {"swing": "hammer"}],
	["rusty sword", Vector2.RIGHT, {"anim": "slash", "weapon": "rusty_sword"}],
	["dagger", Vector2.RIGHT, {"anim": "slash_b", "weapon": "dagger"}],
	["steel sword", Vector2.LEFT, {"anim": "slash", "weapon": "steel_sword"}],
	["battle axe", Vector2.RIGHT, {"anim": "slash", "weapon": "axe"}],
	["greatsword", Vector2.RIGHT, {"anim": "slash", "weapon": "greatsword"}],
	["spin", Vector2.RIGHT, {"anim": "spin", "weapon": "steel_sword"}],
	["slash up", Vector2.UP, {"anim": "slash_up", "weapon": "steel_sword"}],
	["slash down", Vector2.DOWN, {"anim": "slash_down", "weapon": "steel_sword"}],
	["spear", Vector2.RIGHT, {"swing": "thrust", "weapon": "spear"}],
	["bow", Vector2.RIGHT, {"swing": "bow"}],
	["buckler", Vector2.RIGHT, {"block": true, "shield": "buckler"}],
	["kite", Vector2.LEFT, {"block": true, "shield": "kite"}],
	["knight", Vector2.DOWN, {"block": true, "shield": "knight"}],
	["warden", Vector2.UP, {"block": true, "shield": "warden"}],
	["hurt", Vector2.RIGHT, {"hurt": true}], ["kneel", Vector2.RIGHT, {"action": "kneel"}],
	["use", Vector2.RIGHT, {"action": "use"}], ["open", Vector2.RIGHT, {"action": "open"}],
	["cheer", Vector2.DOWN, {"action": "cheer"}], ["sit", Vector2.DOWN, {"action": "sit"}],
	["ride", Vector2.RIGHT, {"ride": true, "moving": true}], ["ride", Vector2.LEFT, {"ride": true}],
	["get off", Vector2.RIGHT, {"dismount": true}],
]


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.36, 0.55, 0.28)
	bg.size = Vector2(960, 640)
	add_child(bg)
	var t := float(OS.get_environment("SHOT_T")) if OS.get_environment("SHOT_T") != "" else 0.5
	var cols := 10
	var states: Array = STATES
	if OS.get_environment("SHOT_TOOLS") != "":
		cols = 5
		states = []
		for level in 3:
			for tool in [["hoe", "hoe"], ["water", "can"], ["axe", "axe"], ["mallet", "mallet"], ["scythe", "scythe"]]:
				var label: String = Game.tool_name(tool[1], level)
				states.append([label, Vector2.RIGHT, {"swing": tool[0], "tool": tool[1], "level": level}])
	for i in states.size():
		var st: Array = states[i]
		var p: CharacterBody2D = PlayerScript.new()
		p.position = Vector2(50 + (i % cols) * (94 if cols == 10 else 120), 95 + int(i / cols) * (150 if cols == 10 else 80))
		add_child(p)
		p.set_physics_process(false)
		p.facing = st[1]
		if st[1].x != 0.0:
			p.ride_side = st[1].x
		var cfg: Dictionary = st[2]
		if cfg.has("tool"):
			Game.tool_levels[cfg["tool"]] = cfg["level"]
		Game.weapon = cfg.get("weapon", "rusty_sword")
		Game.shield = cfg.get("shield", "kite")
		p.running = cfg.get("running", false)
		p.anim_clock = 0.35
		if cfg.has("swing"):
			p._start_swing(cfg["swing"], 1.0)
			p.swing_time = 1.0 - t
		if cfg.has("anim"):
			p._start_swing("slash", 1.0)
			p.swing_anim = cfg["anim"]
			p.swing_time = 1.0 - t
		if cfg.get("roll", false):
			p.roll(st[1])
			p.roll_time = p.ROLL_TIME * (1.0 - t)
		if cfg.get("block", false):
			p.blocking = true
		if cfg.get("hurt", false):
			p.hurt_time = p.HURT_TIME * (1.0 - t)
		if cfg.has("action"):
			p.play_action(cfg["action"], 1.0)
			p.one_shot_time = 1.0 - t
			p.anim_clock = t
		if cfg.get("ride", false):
			p.mount = {"id": 1}
		if cfg.get("dismount", false):
			p.dismount_time = 0.3 * (1.0 - t)
		p._update_sprite(cfg.get("moving", false))
		p.anim_clock = 0.35 if not cfg.has("action") else t
		p._update_sprite(cfg.get("moving", false))
		p._update_shield()
		p.queue_redraw()
		var label := Label.new()
		label.text = st[0]
		label.position = p.position + Vector2(-40, 18)
		label.add_theme_font_size_override("font_size", 12)
		add_child(label)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	get_tree().quit()
