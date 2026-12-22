extends StaticBody2D
## One placed fence, gate or stone wall, filling one tile. Fences and walls block
## everyone; gates let the farmer through but stop thieves. Thieves hack at them
## until they break (walls take three times as long as fences).

signal broken(fence: Node)

const TILE := 32
const GATE_LAYER := 8
## Colours of the rails and wall joining pieces up and down the screen (drawn,
## not sprites), matched to each season's fence art: [light, dark].
const WOOD_COLORS := {
	"spring": [Color(0.62, 0.4, 0.2), Color(0.32, 0.18, 0.08)],
	"summer": [Color(0.62, 0.4, 0.2), Color(0.32, 0.18, 0.08)],
	"fall": [Color(0.72, 0.45, 0.2), Color(0.38, 0.2, 0.08)],
	"winter": [Color(0.82, 0.86, 0.96), Color(0.42, 0.47, 0.62)],
}
const STONE_COLORS := {
	"spring": [Color(0.72, 0.7, 0.76), Color(0.3, 0.29, 0.35)],
	"summer": [Color(0.72, 0.7, 0.76), Color(0.3, 0.29, 0.35)],
	"fall": [Color(0.8, 0.56, 0.3), Color(0.4, 0.24, 0.1)],
	"winter": [Color(0.86, 0.89, 0.97), Color(0.42, 0.47, 0.62)],
}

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
	var piece: String
	if kind == "gate":
		piece = "gate_open" if is_open else "gate_closed"
	elif kind == "wall":
		piece = "wall_rail" if link_left or link_right else "wall_post"
	elif link_left or link_right:
		piece = "fence_rail"
	else:
		piece = "fence_post"
	# This season's art for the piece.
	var tex: Texture2D = Game.season_texture(piece)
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
			draw_line(Vector2(x, -22), Vector2(x, -22 - TILE), WOOD_COLORS[Game.season()][1], 3.0)
			draw_line(Vector2(x, -22), Vector2(x, -22 - TILE), WOOD_COLORS[Game.season()][0], 1.5)
	elif link_up and kind == "wall":
		# Stone courses up to the wall on the tile above.
		var stone: Array = STONE_COLORS[Game.season()]
		draw_rect(Rect2(-7, -24 - TILE, 14, TILE + 2), stone[1])
		draw_rect(Rect2(-5, -24 - TILE, 10, TILE + 2), stone[0])
		for y in range(0, TILE, 8):
			draw_line(Vector2(-5, -24 - y), Vector2(5, -24 - y), stone[1], 1.0)
	if hp < max_hp:
		draw_rect(Rect2(-10, -34, 20, 3), Color(0.1, 0.05, 0.05, 0.8))
		draw_rect(Rect2(-10, -34, 20.0 * hp / max_hp, 3), Color(0.95, 0.6, 0.2))
