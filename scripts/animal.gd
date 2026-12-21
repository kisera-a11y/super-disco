extends Node2D
## A farm animal wandering around inside the barn or stable. Its state (fed,
## grown up, has an egg or milk ready) lives in `data`, one of Game.animals.

const SPRITES := {
	"chicken": [preload("res://assets/sprites/animal_chicken.png"), preload("res://assets/sprites/animal_hen.png")],
	"chick": [preload("res://assets/sprites/animal_chick.png")],
	"horse": [preload("res://assets/sprites/animal_horse.png")],
}
const PRODUCT_ICONS := {
	"egg": preload("res://assets/sprites/item_egg.png"),
	"milk": preload("res://assets/sprites/item_milk.png"),
}

var data: Dictionary
## Area (local to the room) it wanders in.
var pen := Rect2()
var target := Vector2.ZERO
var wait := 0.0
var hop := 0.0
var sprite: Sprite2D
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("animals")
	rng.seed = data["id"] * 7919
	sprite = Sprite2D.new()
	add_child(sprite)
	position = _random_point()
	target = position
	wait = rng.randf_range(0.0, 2.0)
	refresh()


## Sprite for the animal's kind and age.
func refresh() -> void:
	var key: String = data["kind"] if data["adult"] else "chick"
	var options: Array = SPRITES[key]
	sprite.texture = options[data["id"] % options.size()]
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)
	queue_redraw()


func _random_point() -> Vector2:
	return pen.position + Vector2(rng.randf() * pen.size.x, rng.randf() * pen.size.y)


func speed() -> float:
	return 14.0 if data["kind"] == "horse" else (26.0 if data["adult"] else 34.0)


func _process(delta: float) -> void:
	hop += delta
	if wait > 0.0:
		wait -= delta
	else:
		var to := target - position
		if to.length() < 2.0:
			target = _random_point()
			wait = rng.randf_range(1.0, 4.0)
		else:
			position += to.normalized() * minf(speed() * delta, to.length())
			sprite.flip_h = to.x > 0.0  # the art faces left
	# Chickens bob as they walk.
	sprite.position.y = -absf(sin(hop * 10.0)) * 1.5 if wait <= 0.0 and data["kind"] == "chicken" else 0.0
	queue_redraw()


func _draw() -> void:
	if not data["ready"]:
		return
	# A bubble with the egg or milk waiting to be collected.
	var icon: Texture2D = PRODUCT_ICONS[Game.ANIMALS[data["kind"]]["product"]]
	var top := Vector2(0, -sprite.texture.get_height() - 14 + sin(hop * 3.0) * 1.5)
	draw_circle(top, 10.0, Color(1, 1, 1, 0.85))
	draw_texture(icon, top - icon.get_size() / 2.0)
