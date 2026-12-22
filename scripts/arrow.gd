extends Node2D
## An arrow fired from the bow. Flies straight and hits the first thief it touches.

const SPEED := 430.0

var direction := Vector2.RIGHT
var max_distance := 320.0
var damage := 1
var knockback := 200.0
var travelled := 0.0


func _physics_process(delta: float) -> void:
	var step := direction * SPEED * delta
	position += step
	travelled += step.length()
	for enemy in get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("foes"):
		if enemy.global_position.distance_to(global_position) < 18.0:
			enemy.hit(damage, direction, knockback)
			queue_free()
			return
	if travelled > max_distance:
		queue_free()


func _draw() -> void:
	var perp := direction.orthogonal()
	var lift := Vector2(0, -12)  # drawn at chest height, collides at the feet
	draw_line(lift - direction * 12, lift + direction * 6, Color(0.55, 0.35, 0.15), 2.0)
	var tip := lift + direction * 11
	draw_colored_polygon(PackedVector2Array([tip, lift + direction * 5 + perp * 3, lift + direction * 5 - perp * 3]),
		Color(0.85, 0.87, 0.92))
	draw_line(lift - direction * 12 + perp * 3, lift - direction * 8, Color(0.95, 0.95, 0.95), 1.5)
	draw_line(lift - direction * 12 - perp * 3, lift - direction * 8, Color(0.95, 0.95, 0.95), 1.5)
