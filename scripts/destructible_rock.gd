extends StaticBody2D
## ENV-002 R2: one destructible rock or mineral deposit, built from data
## (mineral_data.gd) and the supplied atlases (destructible_library.gd).
##
## The node sits where the rock's base meets the ground, so Y-sort compares
## it with characters at the base. It blocks with a capsule footprint along
## its base until it breaks; its rubble (the fifth state) doesn't block.
## Damage changes its look: intact -> cracked -> heavily cracked -> (breaking)
## -> rubble. Its drops are rolled and handed out exactly once, when it breaks.

const Data := preload("res://scripts/mineral_data.gd")
const Lib := preload("res://scripts/destructible_library.gd")

## A swing landed: "hit" (did damage) or "clang" (the mallet is too weak).
signal struck(rock: Node, kind: String)
## It broke: `drops` is {item: amount}, given out once.
signal broke(rock: Node, drops: Dictionary)

var family := ""
var info := {}
## Where it is saved under (the test scene's placement name).
var key := ""
var damage := 0
var broken := false
## Days left until the rubble grows back into a full rock (-1: never).
var respawn_left := -1
## 0..4: which of the five frames shows.
var state := 0
var sprite: Sprite2D
var shape: CollisionShape2D
var shake := 0.0
var breaking_time := 0.0
## The last sound asked for (no sound files are supplied yet: see play_sound).
var last_sound := ""
var rng := RandomNumberGenerator.new()


func setup(fam: String, save_key := "") -> void:
	family = fam
	key = save_key if save_key != "" else fam
	info = Data.family_info(fam)
	collision_layer = 1
	collision_mask = 0
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.name = "Sprite"
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
		shape = CollisionShape2D.new()
		shape.name = "Footprint"
		add_child(shape)
	var s: float = info["scale"]
	sprite.scale = Vector2(s, s)
	sprite.offset = -Lib.origin(Lib.frame_key(fam, 0))
	var fp := footprint()
	var cap := CapsuleShape2D.new()
	cap.radius = fp.size.y / 2.0
	cap.height = maxf(fp.size.x, fp.size.y)
	shape.shape = cap
	shape.rotation = PI / 2.0
	shape.position = fp.get_center()
	add_to_group("deposits")
	_refresh()


func hp() -> int:
	return info["hp"]


## The blocking footprint in world pixels, relative to the node (the base).
func footprint() -> Rect2:
	var r := Lib.footprint(family)
	var s: float = info["scale"]
	return Rect2(r.position * s, r.size * s)


## One swing of a mallet at `tool_level`. Returns what happened:
## {"result": "hit" | "clang" | "broke" | "none", "drops": {...}}.
func strike(tool_level: int) -> Dictionary:
	if broken:
		return {"result": "none", "drops": {}}
	shake = 0.15
	if tool_level < int(info["tool_level"]):
		play_sound("clang")
		_effect("spark")
		struck.emit(self, "clang")
		return {"result": "clang", "drops": {}}
	damage = mini(damage + Game.TOOL_POWER[clampi(tool_level, 0, Game.TOOL_POWER.size() - 1)], hp())
	_effect("spark")
	if damage < hp():
		play_sound("hit")
		_refresh()
		struck.emit(self, "hit")
		return {"result": "hit", "drops": {}}
	return {"result": "broke", "drops": _break()}


## Breaks it: shows the "breaking" frame briefly, then the rubble; stops
## blocking at once; rolls and returns the drops (only the first time).
func _break() -> Dictionary:
	broken = true
	shape.set_deferred("disabled", true)
	collision_layer = 0
	state = 3
	breaking_time = Data.BREAKING_TIME
	sprite.texture = Lib.frame(family, state)
	respawn_left = int(info["respawn_days"]) if int(info["respawn_days"]) > 0 else -1
	play_sound("break")
	_effect("dust")
	_effect("fragments")
	var drops := {}
	for item in info["drops"]:
		var r: Array = info["drops"][item]
		drops[item] = rng.randi_range(r[0], r[1])
	broke.emit(self, drops)
	return drops


## Picks the frame for the damage taken so far.
func _refresh() -> void:
	if broken:
		state = 4 if breaking_time <= 0.0 else 3
	else:
		var share := float(damage) / hp()
		state = 0
		for i in Data.STATE_AT.size():
			if share >= Data.STATE_AT[i]:
				state = i
	sprite.texture = Lib.frame(family, state)


## A new day: rubble counts down and grows back into a full rock.
func advance_day() -> void:
	if not broken or respawn_left < 0:
		return
	respawn_left -= 1
	if respawn_left <= 0:
		restore_intact()


func restore_intact() -> void:
	broken = false
	damage = 0
	respawn_left = -1
	breaking_time = 0.0
	collision_layer = 1
	shape.set_deferred("disabled", false)
	_refresh()


## What a save keeps.
func get_state() -> Dictionary:
	return {"family": family, "damage": damage, "broken": broken, "respawn_left": respawn_left}


func set_state(d: Dictionary) -> void:
	damage = int(d.get("damage", 0))
	broken = bool(d.get("broken", false))
	respawn_left = int(d.get("respawn_left", -1))
	breaking_time = 0.0
	collision_layer = 0 if broken else 1
	shape.disabled = broken
	_refresh()


## A sound for an event ("hit", "clang", "break"): plays
## res://assets/sfx/rock_<name>.wav if it exists. None are supplied yet.
func play_sound(name: String) -> void:
	last_sound = name
	var path := "res://assets/sfx/rock_%s.wav" % name
	if ResourceLoader.exists(path):
		var p := AudioStreamPlayer2D.new()
		p.stream = load(path)
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()


## Plays one of the effects (seven frames) over the rock, then removes it.
func _effect(effect: String) -> void:
	var fx := RockEffect.new()
	fx.frames = Lib.effect_frames(effect)
	fx.anchor = Lib.origin("effects/%s_01" % effect)
	var s: float = info["scale"]
	# Sparks fly from the face of the rock, dust and fragments from its base.
	fx.position = position + (Vector2(0, -footprint().size.y - 10.0 * s) if effect == "spark" else Vector2.ZERO)
	fx.scale = Vector2.ONE * clampf(s, 0.5, 0.75)
	fx.z_index = 5
	if get_parent():
		get_parent().add_child(fx)


func _process(delta: float) -> void:
	if breaking_time > 0.0:
		breaking_time -= delta
		if breaking_time <= 0.0:
			_refresh()
	shake = maxf(shake - delta, 0.0)
	if sprite:
		sprite.position.x = sin(shake * 80.0) * 1.0 if shake > 0.0 else 0.0


## A one-shot effect: steps through its frames, then frees itself.
class RockEffect extends Sprite2D:
	var frames: Array = []
	var anchor := Vector2(32, 60)
	var t := 0.0

	func _ready() -> void:
		centered = false
		offset = -anchor
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture = frames[0]

	func _process(delta: float) -> void:
		t += delta
		var i := int(t * Data.EFFECT_FPS)
		if i >= frames.size():
			queue_free()
			return
		texture = frames[i]
