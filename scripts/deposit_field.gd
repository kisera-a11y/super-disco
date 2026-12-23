extends Node2D
## ENV-002 R2: a set of destructible rocks and mineral deposits in one place.
## Finds what a mallet swing reaches, strikes it, hands its drops to the
## inventory (Game.stone and Game.minerals), and saves and restores which
## deposits are damaged or broken.
##
## Only the ENV-002 test scene has one so far. The player calls
## target_in_reach() when it swings and strike() at the swing's impact frame
## (player.gd, `deposits`).

const Data := preload("res://scripts/mineral_data.gd")
const Lib := preload("res://scripts/destructible_library.gd")
const RockScript := preload("res://scripts/destructible_rock.gd")

## Drops were added to the inventory.
signal collected(rock: Node, drops: Dictionary)

## key -> deposit node.
var deposits := {}
## Where to add the deposits (a Y-sorted node shared with the characters).
var holder: Node2D
## Add drops to the inventory and show "+n" messages (off in some tests).
var notify := true


func _ready() -> void:
	if holder == null:
		holder = self
		y_sort_enabled = true


## Places a deposit of `family` with its base at `pos`.
func add(family: String, pos: Vector2, save_key := "") -> Node:
	var rock: StaticBody2D = RockScript.new()
	rock.position = pos
	rock.setup(family, save_key if save_key != "" else "%s@%d,%d" % [family, pos.x, pos.y])
	holder.add_child(rock)
	deposits[rock.key] = rock
	return rock


## The deposit a swing from a body at `body_pos` facing `facing` would hit:
## the point REACH px in front of the body must be within REACH_PAD px of a
## standing deposit's footprint along the swing (REACH_ACROSS across it), and
## the deposit must be in front, not behind.
func target_in_reach(body_pos: Vector2, facing: Vector2) -> Node:
	var probe := body_pos + Vector2(0, 4) + facing * Data.REACH
	var best: Node = null
	var best_d := INF
	for rock in deposits.values():
		if rock.broken:
			continue
		var fp: Rect2 = rock.footprint()
		fp.position += rock.global_position
		var pad_x := Data.REACH_PAD if facing.x != 0.0 else Data.REACH_ACROSS
		var pad_y := Data.REACH_PAD if facing.y != 0.0 else Data.REACH_ACROSS
		if not fp.grow_individual(pad_x, pad_y, pad_x, pad_y).has_point(probe):
			continue
		var to: Vector2 = fp.get_center() - (body_pos + Vector2(0, 4))
		if to.dot(facing) <= 0.0:
			continue
		var d := to.length()
		if d < best_d:
			best_d = d
			best = rock
	return best


## One swing's impact on `rock` with a mallet at `tool_level`. Drops go to the
## inventory here, once: a broken deposit can't be struck again.
func strike(rock: Node, tool_level: int) -> Dictionary:
	if rock == null or not is_instance_valid(rock):
		return {"result": "none", "drops": {}}
	var res: Dictionary = rock.strike(tool_level)
	match res["result"]:
		"clang":
			if notify:
				Game.notify("The mallet bounces off. It needs a %s Mallet." % ["", "Iron", "Gold"][int(rock.info["tool_level"])])
		"broke":
			_collect(rock, res["drops"])
	return res


func _collect(rock: Node, drops: Dictionary) -> void:
	var parts := []
	var i := 0
	for item in drops:
		var n: int = drops[item]
		if n <= 0:
			continue
		if item == "stone":
			Game.stone += n
		else:
			Game.minerals[item] = int(Game.minerals.get(item, 0)) + n
		parts.append("+%d %s" % [n, Data.item_name(item)])
		_pop(rock, item, i)
		i += 1
	if notify and not parts.is_empty():
		Game.notify(", ".join(parts))
	collected.emit(rock, drops)


## A drop's icon pops up from the rubble and fades (only a picture: the
## items are already in the inventory).
func _pop(rock: Node, item: String, i: int) -> void:
	var tex := Lib.item_icon(item)
	if tex == null:
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * 0.3
	s.z_index = 6
	s.position = rock.position + Vector2(-8 + 16 * i, -10)
	holder.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "position:y", s.position.y - 18.0, 0.6)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.6).set_delay(0.3)
	tw.tween_callback(s.queue_free)


## A new day for every deposit (rubble growing back).
func advance_day() -> void:
	for rock in deposits.values():
		rock.advance_day()


## For the save file: key -> state, for every deposit that isn't untouched.
func capture() -> Dictionary:
	var out := {}
	for k in deposits:
		var r: Node = deposits[k]
		if r.damage > 0 or r.broken:
			out[k] = r.get_state()
	return out


## From capture(): untouched deposits stay as they are.
func restore(data: Dictionary) -> void:
	for k in deposits:
		var r: Node = deposits[k]
		if data.has(k):
			r.set_state(data[k])
		else:
			r.set_state({})
