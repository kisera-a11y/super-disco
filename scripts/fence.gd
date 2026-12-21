extends StaticBody2D
## One placed fence, gate or stone wall, filling one tile. Fences and walls block
## everyone; gates let the farmer through but stop thieves. Thieves hack at them
## until they break (walls take three times as long as fences).

signal broken(fence: Node)

const TILE := 32
const GATE_LAYER := 8
const RAIL := preload("res://assets/sprites/fence_rail.png")
const POST := preload("res://assets/sprites/fence_post.png")
const GATE_CLOSED := preload("res://assets/sprites/gate_closed.png")
const GATE_OPEN := preload("res://assets/sprites/gate_open.png")
const WALL_RAIL := preload("res://assets/sprites/wall_rail.png")
const WALL_POST := preload("res://assets/sprites/wall_post.png")
const STONE := Color(0.62, 0.6, 0.68)
const STONE_DARK := Color(0.3, 0.29, 0.35)
const RAIL_COLOR := Color(0.5, 0.3, 0.15)
const RAIL_DARK := Color(0.3, 0.17, 0.08)

var cell := Vector2i.ZERO
var kind := "fence"
var hp := 4
var max_hp := 4
## Set by the manager: which neighbouring tiles hold fences/gates.
var link_left := false
var link_right := false
var link_up := false
var is_open := false
var shake := 0.0
var player: Node2D
var sprite: Sprite2D


func _ready() -> void:
	add_to_group("fences")
	max_hp = Game.BUILDABLES[kind]["hp"]
	hp = max_hp
	# Gates sit on their own layer: thieves collide with it, the farmer doesn't.
	collision_layer = GATE_LAYER if kind == "gate" else 1
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(TILE, 20)
	shape.shape = box
	shape.position = Vector2(0, -8)
	add_child(shape)
	sprite = Sprite2D.new()
	add_child(sprite)
	refresh()


## Position is the bottom-centre of the tile, so y-sorting puts it behind
## anyone standing in front of it.
func place(at: Vector2i) -> void:
	cell = at
	position = Vector2(at.x * TILE + TILE / 2.0, (at.y + 1) * TILE - 2)


func refresh() -> void:
	if not sprite:
		return
	var tex: Texture2D
	if kind == "gate":
		tex = GATE_OPEN if is_open else GATE_CLOSED
	elif kind == "wall":
		tex = WALL_RAIL if link_left or link_right else WALL_POST
	elif link_left or link_right:
		tex = RAIL
	else:
		tex = POST
	sprite.texture = tex
	sprite.offset = Vector2(0, -tex.get_height() / 2.0)
	queue_redraw()


func _process(delta: float) -> void:
	shake = maxf(shake - delta, 0.0)
	sprite.position.x = sin(shake * 60.0) * 2.0 if shake > 0.0 else 0.0
	sprite.modulate = Color(1.5, 0.8, 0.8) if shake > 0.0 else Color.WHITE
	if kind == "gate" and player:
		var near: bool = not player.indoors and player.global_position.distance_to(global_position) < 34.0
		if near != is_open:
			is_open = near
			refresh()


## A thief's blow. Returns true if it broke.
func damage(amount: int) -> bool:
	hp -= amount
	shake = 0.25
	queue_redraw()
	if hp <= 0:
		broken.emit(self)
		return true
	return false


func _draw() -> void:
	# Vertical runs: rails up to the fence on the tile above.
	if link_up and kind == "fence":
		for x in [-3.0, 3.0]:
			draw_line(Vector2(x, -22), Vector2(x, -22 - TILE), RAIL_DARK, 3.0)
			draw_line(Vector2(x, -22), Vector2(x, -22 - TILE), RAIL_COLOR, 1.5)
	elif link_up and kind == "wall":
		# Stone courses up to the wall on the tile above.
		draw_rect(Rect2(-7, -24 - TILE, 14, TILE + 2), STONE_DARK)
		draw_rect(Rect2(-5, -24 - TILE, 10, TILE + 2), STONE)
		for y in range(0, TILE, 8):
			draw_line(Vector2(-5, -24 - y), Vector2(5, -24 - y), STONE_DARK, 1.0)
	if hp < max_hp:
		draw_rect(Rect2(-10, -34, 20, 3), Color(0.1, 0.05, 0.05, 0.8))
		draw_rect(Rect2(-10, -34, 20.0 * hp / max_hp, 3), Color(0.95, 0.6, 0.2))
