extends Node2D
## A building interior: the room picture scaled up to fill the screen, with
## walls, furniture blockers, a door gap to leave through, and named spots
## (bed, counter, ...) the player can interact with.
##
## All rects/points in the config are in the room image's own pixels.

const VIEW := Vector2(960, 640)
## Screen band between the HUD's top and bottom bars.
const BAND_TOP := 30.0
const BAND_HEIGHT := 546.0
const WALL := 40.0

var title := ""
var room_scale := 3.0
## Top-left of the room picture, local to this node.
var origin := Vector2.ZERO
## Walkable floor area and door gap, local pixels.
var inner_px := Rect2()
var door_px := Rect2()
var spots := {}
## Floor area (local pixels) where animals wander, for the barn and stable.
var pen_px := Rect2()


## cfg keys: title, texture, inner (Rect2), door (Rect2: x range of the gap),
## blockers (Array[Rect2]), spots ({name: Vector2}), npcs ([{sprite, at}]).
func build(cfg: Dictionary) -> void:
	title = cfg["title"]
	var tex: Texture2D = cfg["texture"]
	var size := tex.get_size()
	room_scale = minf(3.0, BAND_HEIGHT / size.y)
	origin = Vector2((VIEW.x - size.x * room_scale) / 2.0,
		BAND_TOP + (BAND_HEIGHT - size.y * room_scale) / 2.0).floor()

	var room := Sprite2D.new()
	room.texture = tex
	room.centered = false
	room.position = origin
	room.scale = Vector2.ONE * room_scale
	room.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(room)

	inner_px = to_px(cfg["inner"])
	var door: Rect2 = cfg["door"]
	door_px = to_px(Rect2(door.position.x, cfg["inner"].end.y, door.size.x, 1))
	var r := inner_px
	_add_wall(Rect2(r.position.x - WALL, r.position.y - WALL, r.size.x + WALL * 2, WALL))
	_add_wall(Rect2(r.position.x - WALL, r.position.y, WALL, r.size.y + WALL * 2))
	_add_wall(Rect2(r.end.x, r.position.y, WALL, r.size.y + WALL * 2))
	_add_wall(Rect2(r.position.x, r.end.y, door_px.position.x - r.position.x, WALL))
	_add_wall(Rect2(door_px.end.x, r.end.y, r.end.x - door_px.end.x, WALL))
	_add_wall(Rect2(door_px.position.x, r.end.y + WALL, door_px.size.x, WALL))
	for b in cfg.get("blockers", []):
		_add_wall(to_px(b))

	if cfg.has("pen"):
		pen_px = to_px(cfg["pen"])
	for key in cfg.get("spots", {}):
		spots[key] = origin + cfg["spots"][key] * room_scale
	for npc in cfg.get("npcs", []):
		var spr := Sprite2D.new()
		spr.texture = load("res://assets/sprites/%s.png" % npc["sprite"])
		spr.position = origin + npc["at"] * room_scale
		spr.offset = Vector2(0, -spr.texture.get_height() / 2.0)
		add_child(spr)


func to_px(rect: Rect2) -> Rect2:
	return Rect2(origin + rect.position * room_scale, rect.size * room_scale)


## A point in the room picture's pixels, in world coordinates.
func point(img_px: Vector2) -> Vector2:
	return global_position + origin + img_px * room_scale


func spot(spot_name: String) -> Vector2:
	return global_position + spots[spot_name]


## Where the player appears after walking in: just inside the door.
func entry_point() -> Vector2:
	return global_position + Vector2(door_px.get_center().x, inner_px.end.y - 16)


func is_exiting(pos: Vector2) -> bool:
	return pos.y - global_position.y > inner_px.end.y + 10


func _add_wall(rect: Rect2) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.position = rect.get_center()
	body.add_child(shape)
	add_child(body)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.04, 0.04, 0.07))
