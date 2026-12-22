extends Node2D
## Little bits of life: a butterfly fluttering round its patch of flowers, or
## a cat that sits, washes, and pads about near its spot. Press E next to a
## cat to pet it.

## "butterfly" or "cat"
var kind := "butterfly"
## Sprite name (assets/sprites/<look>.png).
var look := "butterfly_orange"
## Where it stays near.
var home := Vector2.ZERO
var radius := 40.0
## For cats in town: only walk where the town is walkable (null on the farm).
var walkable: Callable

var sprite: Sprite2D
var target := Vector2.ZERO
var wait := 0.0
var t := 0.0
var petted_time := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("critters")
	if kind == "cat":
		add_to_group("cats")
	rng.randomize()
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/sprites/%s.png" % look)
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)
	add_child(sprite)
	position = home
	target = home
	t = rng.randf() * 10.0
	wait = rng.randf_range(0.5, 3.0)


func _process(delta: float) -> void:
	t += delta
	petted_time = maxf(petted_time - delta, 0.0)
	if kind == "butterfly":
		_flutter(delta)
	else:
		_pad_about(delta)
	queue_redraw()


func _flutter(delta: float) -> void:
	# Drift towards a spot near the flowers, bobbing up and down, then pick another.
	if position.distance_to(target) < 4.0:
		target = home + Vector2(rng.randf_range(-radius, radius), rng.randf_range(-radius * 0.6, radius * 0.6))
	position = position.move_toward(target, 22.0 * delta)
	# Wings: flap by squashing the sprite; bob above the ground.
	sprite.scale.x = 0.35 + 0.65 * absf(sin(t * 14.0))
	sprite.position.y = -14.0 + sin(t * 3.0) * 3.0
	sprite.flip_h = target.x < position.x


func _pad_about(delta: float) -> void:
	if petted_time > 0.0:
		return
	if wait > 0.0:
		wait -= delta
		# Sitting: a slow breath.
		sprite.scale = Vector2(1.0, 1.0 + sin(t * 2.0) * 0.03)
		sprite.position.y = 0.0
		if wait <= 0.0:
			var next := home + Vector2(rng.randf_range(-radius, radius), rng.randf_range(-radius * 0.5, radius * 0.5))
			if walkable.is_valid() and not walkable.call(next):
				wait = rng.randf_range(1.0, 3.0)
				return
			target = next
		return
	position = position.move_toward(target, 26.0 * delta)
	sprite.flip_h = target.x < position.x
	# A little hop as it walks.
	sprite.position.y = -absf(sin(t * 10.0)) * 1.5
	sprite.scale = Vector2.ONE
	if position.distance_to(target) < 1.0:
		wait = rng.randf_range(2.0, 7.0)


## Petting: hearts float up and it stops to enjoy it.
func pet() -> String:
	petted_time = 1.2
	wait = maxf(wait, 1.5)
	return ["The cat purrs.", "The cat leans into your hand.", "Mrrp!"][rng.randi() % 3]


func _draw() -> void:
	if kind == "cat":
		draw_set_transform(Vector2(0, 0), 0, Vector2(1, 0.35))
		draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.2))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if petted_time > 0.0:
		var k := 1.0 - petted_time / 1.2
		for i in 2:
			var p := Vector2(-5 + i * 10, -22 - k * 14 - i * 4)
			var c := Color(1.0, 0.35, 0.5, 1.0 - k)
			draw_circle(p + Vector2(-1.5, 0), 2.0, c)
			draw_circle(p + Vector2(1.5, 0), 2.0, c)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-3.4, 0.6), p + Vector2(3.4, 0.6), p + Vector2(0, 4)]), c)
