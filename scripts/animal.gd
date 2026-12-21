extends Node2D
## A farm animal wandering around inside the barn or stable. Its state (fed,
## grown up, has an egg or milk ready) lives in `data`, one of Game.animals.

const SPRITES := {
	"chicken": [preload("res://assets/sprites/animal_chicken.png"), preload("res://assets/sprites/animal_hen.png")],
	"chick": [preload("res://assets/sprites/animal_chick.png")],
	"cow": [preload("res://assets/sprites/animal_cow.png"), preload("res://assets/sprites/animal_cow_brown.png")],
	"horse": [preload("res://assets/sprites/animal_horse.png")],
}
const PRODUCT_ICONS := {
	"egg": preload("res://assets/sprites/item_egg.png"),
	"egg_large": preload("res://assets/sprites/item_egg.png"),
	"milk": preload("res://assets/sprites/item_milk.png"),
	"milk_rich": preload("res://assets/sprites/item_milk.png"),
}
## How close the farmer has to be to see an animal's mood hearts.
const MOOD_RANGE := 70.0

var data: Dictionary
## Area (local to the room) it wanders in.
var pen := Rect2()
var target := Vector2.ZERO
var wait := 0.0
var hop := 0.0
var sprite: Sprite2D
## Set by main, to show the mood when the farmer is close.
var player: Node2D
## Seconds left on the heart that floats up after petting.
var heart_time := 0.0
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
	var base: float = {"horse": 14.0, "cow": 10.0, "chicken": 26.0}[data["kind"]] if data["adult"] else 34.0
	# Miserable animals mope about; overjoyed ones are livelier.
	return base * (0.5 + 0.2 * Game.mood_level(data))


func show_heart() -> void:
	heart_time = 1.5


func _process(delta: float) -> void:
	hop += delta
	heart_time = maxf(heart_time - delta, 0.0)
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
	var h := sprite.texture.get_height()
	if data["ready"] != "":
		# A bubble with the egg or milk waiting to be collected (gold rim: the best kind).
		var icon: Texture2D = PRODUCT_ICONS[data["ready"]]
		var top := Vector2(0, -h - 14 + sin(hop * 3.0) * 1.5)
		draw_circle(top, 10.0, Color(1, 1, 1, 0.85))
		if Game.BEST_PRODUCT.values().has(data["ready"]):
			draw_arc(top, 10.0, 0, TAU, 24, Color(1, 0.8, 0.2), 2.0)
		draw_texture(icon, top - icon.get_size() / 2.0)
	if heart_time > 0.0:
		var rise := (1.5 - heart_time) * 16.0
		_heart(Vector2(10, -h - rise), 4.0, Color(1, 0.3, 0.4, clampf(heart_time, 0.0, 1.0)))
	elif Game.mood_level(data) == 0:
		# A little rain cloud over a miserable animal.
		var c := Vector2(6, -h - 6)
		for dx in [-4, 0, 4]:
			draw_circle(c + Vector2(dx, 0), 3.5, Color(0.45, 0.47, 0.55))
		for dx in [-3, 1, 5]:
			draw_line(c + Vector2(dx, 4 + fmod(hop * 8.0 + dx, 4.0)), c + Vector2(dx - 1, 7 + fmod(hop * 8.0 + dx, 4.0)),
				Color(0.5, 0.7, 1.0), 1.0)
	if player and player.global_position.distance_to(global_position) < MOOD_RANGE:
		# Mood hearts under the animal while the farmer is close.
		var level := Game.mood_level(data)
		for i in Game.MOODS.size():
			var col := Color(1, 0.3, 0.4) if i <= level else Color(0.25, 0.2, 0.2, 0.7)
			_heart(Vector2((i - 2) * 9, 7), 3.2, col)


## A small heart shape centred at `c`.
func _heart(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c + Vector2(-r * 0.55, 0), r * 0.6, col)
	draw_circle(c + Vector2(r * 0.55, 0), r * 0.6, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.1, r * 0.15), c + Vector2(r * 1.1, r * 0.15),
		c + Vector2(0, r * 1.3)]), col)
