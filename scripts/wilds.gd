extends Node2D
## The Wilds: the first adventure area, south of the farm (follow the forest
## road off the bottom of the map). Foes roam here; touching one starts a
## turn-based battle. Beaten foes stay away until the next day.
##
## It's a stand-in area for trying the battles out, built from the farm's own
## trees and rocks. Positions are game pixels from its top-left corner, which
## sits at main.WILDS_ORIGIN.

const BattleData := preload("res://scripts/battle_data.gd")
const FoeScript := preload("res://scripts/foe.gd")
const SIZE := Vector2(1600, 1200)
const ENTRY := Vector2(800, 52)
## The gap in the north tree line where the road comes in from the farm.
const GATE := Vector2(770, 830)
const PATHS := [Rect2(788, 0, 24, 612), Rect2(380, 600, 860, 24), Rect2(380, 624, 24, 400),
	Rect2(1216, 624, 24, 300)]
## Where the foe groups (BattleData.WILD_GROUPS, in order) roam.
const SPAWNS := [Vector2(480, 300), Vector2(1150, 300), Vector2(260, 820), Vector2(1300, 1000),
	Vector2(780, 950), Vector2(1020, 480)]

var main: Node2D
var origin := Vector2.ZERO
var foes: Array[Node] = []


func setup(main_node: Node2D) -> void:
	main = main_node
	origin = main.WILDS_ORIGIN
	var t := 32.0
	# Tree line round the edge, with the gap for the road in.
	main._add_wall(Rect2(origin, Vector2(GATE.x, t)))
	main._add_wall(Rect2(origin + Vector2(GATE.y, 0), Vector2(SIZE.x - GATE.y, t)))
	main._add_wall(Rect2(origin + Vector2(0, SIZE.y - t), Vector2(SIZE.x, t)))
	main._add_wall(Rect2(origin, Vector2(t, SIZE.y)))
	main._add_wall(Rect2(origin + Vector2(SIZE.x - t, 0), Vector2(t, SIZE.y)))
	var x := 10.0
	while x < SIZE.x:
		if x < GATE.x - 20 or x > GATE.y + 20:
			main._place("tree_pine_small" if int(x / 40) % 2 == 0 else "tree_round", origin + Vector2(x, 34))
		main._place("tree_round" if int(x / 44) % 2 == 0 else "tree_pine_small", origin + Vector2(x, SIZE.y))
		x += 40.0
	var y := 80.0
	while y < SIZE.y:
		main._place("tree_pine_small", origin + Vector2(14, y))
		main._place("tree_round" if int(y / 44) % 2 == 0 else "tree_pine_small", origin + Vector2(SIZE.x - 14, y))
		y += 44.0
	main._place("signboard", origin + Vector2(850, 110))
	# Scattered trees and boulders (the same every game).
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var placed := 0
	var tries := 0
	while placed < 46 and tries < 2000:
		tries += 1
		var p := Vector2(rng.randf_range(70, SIZE.x - 70), rng.randf_range(110, SIZE.y - 50))
		if not _clear_spot(p):
			continue
		placed += 1
		var roll := rng.randf()
		if roll < 0.12:
			main._place("rocks", origin + p)
			main._add_wall(Rect2(origin + p - Vector2(28, 16), Vector2(56, 16)))
		else:
			var kind: String = ["tree_round", "tree_small", "tree_pine_small", "tree_big"][rng.randi_range(0, 3)]
			main._place(kind, origin + p)
			main._add_wall(Rect2(origin + p - Vector2(11, 16), Vector2(22, 16)))
	for p in [Vector2(300, 200), Vector2(1100, 760), Vector2(600, 1080), Vector2(1400, 420), Vector2(180, 560)]:
		main._place("flowers_a" if int(p.x) % 200 == 0 else "flowers_b", origin + p)
	for p in [Vector2(700, 300), Vector2(1450, 700), Vector2(520, 760)]:
		main._place("bush", origin + p)


## Room for a tree: off the paths, away from the foes' spots and the way in.
func _clear_spot(p: Vector2) -> bool:
	for r in PATHS:
		if (r as Rect2).grow(36).has_point(p):
			return false
	for s in SPAWNS:
		if p.distance_to(s) < 110:
			return false
	return p.distance_to(ENTRY) > 140


## Puts today's foes out (not the ones you've already beaten today).
func spawn_foes() -> void:
	clear_foes()
	for i in SPAWNS.size():
		if i in Game.foes_beaten:
			continue
		var g: Array = BattleData.WILD_GROUPS[i % BattleData.WILD_GROUPS.size()]
		var foe := FoeScript.new()
		foe.kind = g[0]
		foe.group = g[1]
		foe.spawn_index = i
		foe.home = origin + SPAWNS[i]
		foe.position = foe.home
		foe.main = main
		foe.player = main.player
		main.world.add_child(foe)
		foes.append(foe)


func clear_foes() -> void:
	for f in foes:
		if is_instance_valid(f):
			f.remove_from_group("foes")
			f.queue_free()
	foes.clear()


func is_exiting(p: Vector2) -> bool:
	return p.y < origin.y + 12
