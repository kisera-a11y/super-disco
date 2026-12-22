extends StaticBody2D
## A building: the barn, the stable or the farmhouse you build with wood, or
## one of the town's buildings (standing from the start, can be wrecked).
##
## States:
##   "site"    - a construction site: hammer it with the Build tool to finish it.
##   "built"   - finished and usable (its door leads inside).
##   "ruined"  - wrecked (by raiders). Hammering it again pays the rebuild wood
##               and turns it back into a site.
## The farmhouse is always built; expanding it to the next level runs as an
## "upgrade": scaffolding goes up beside it while you hammer, and the house
## stays usable meanwhile.

signal completed(structure: Node)
signal ruined(structure: Node)

const TILE := 32
const TownLayout := preload("res://scripts/town_layout.gd")
const SCAFFOLD := Color(0.55, 0.38, 0.2)
const PLANK := Color(0.72, 0.52, 0.3)

## "barn", "stable" or "house".
var kind := "barn"
var state := "site"
## Bottom-centre of the building, world pixels.
var base := Vector2.ZERO
var work := 0
var work_needed := 1
var hp := 1
var max_hp := 1
## Set while a ruin's rebuild has been paid for.
var rebuilding := false
## House only: an expansion to the next level is under way.
var upgrading := false
var shake := 0.0

var sprite: Sprite2D
var wing: Sprite2D
var wall_shape: CollisionShape2D
var wing_shape: CollisionShape2D
## Draws the site, scaffolding, rubble and bars on top of the sprites.
var ov: Node2D


func _ready() -> void:
	add_to_group("structures")
	collision_layer = 1
	collision_mask = 0
	position = base
	wing = Sprite2D.new()
	add_child(wing)
	sprite = Sprite2D.new()
	add_child(sprite)
	ov = Node2D.new()
	add_child(ov)
	ov.draw.connect(_draw_overlay)
	wall_shape = CollisionShape2D.new()
	wall_shape.shape = RectangleShape2D.new()
	add_child(wall_shape)
	wing_shape = CollisionShape2D.new()
	wing_shape.shape = RectangleShape2D.new()
	add_child(wing_shape)
	if kind == "house":
		state = "built"
		max_hp = 40
	elif is_town():
		state = "built"
		max_hp = Game.STRUCTURES[kind]["hp"]
		work_needed = Game.STRUCTURES[kind]["work"]
	else:
		max_hp = Game.STRUCTURES[kind]["hp"]
		work_needed = Game.STRUCTURES[kind]["work"]
	hp = max_hp
	refresh()


## Solid area, relative to the base.
func wall_rect() -> Rect2:
	if kind == "house":
		return Rect2(-68, -156, 136, 122)
	if is_town():
		# The painted building's cut-out, trimmed a little.
		var size: Vector2 = TownLayout.BUILDINGS[kind]["size"]
		return Rect2(-size.x / 2.0 + 10, -size.y + 16, size.x - 20, size.y - 26)
	return Game.STRUCTURES[kind]["wall"]


## The building's whole lot: its walls plus the ground in front down to the base
## (the stable's paddock, the barn's doorway).
func lot_rect() -> Rect2:
	var r := wall_rect()
	return Rect2(r.position, Vector2(r.size.x, -r.position.y))


## Solid area of the house's extension wing, relative to the base (empty if none).
func wing_rect() -> Rect2:
	var h: float = _wing_height()
	if h <= 0.0:
		return Rect2()
	var w := h * 107.0 / 140.0
	# The cottage art has a front yard below its walls: only the house part is solid.
	return Rect2(_wing_x() - w * 0.42, -h * 0.88, w * 0.84, h * 0.66)


func _wing_height() -> float:
	var level: int = Game.house_level + (1 if upgrading else 0)
	return Game.HOUSE_LEVELS[mini(level, Game.HOUSE_LEVELS.size() - 1)]["wing"]


## Horizontal centre of the wing, relative to the base (it sits to the right).
func _wing_x() -> float:
	return 72.0 + _wing_height() * 107.0 / 140.0 / 2.0


## Where the player walks in, or null if it can't be entered right now.
func door_position() -> Variant:
	if state != "built":
		return null
	return door_spot()


## Where the door is, standing or not.
func door_spot() -> Vector2:
	if kind == "house":
		return base + Vector2(0, -22)
	if is_town():
		var b: Dictionary = TownLayout.BUILDINGS[kind]
		return base + b["door"] - b["base"]
	return base + Game.STRUCTURES[kind]["door"]


## True if `point` (world pixels) is on this building (for aiming the hammer).
func covers(point: Vector2) -> bool:
	var local := point - base
	if lot_rect().grow(10).has_point(local):
		return true
	return kind == "house" and wing_rect().size != Vector2.ZERO and wing_rect().grow(10).has_point(local)


## A town building (standing from the start, can be wrecked by bandits).
func is_town() -> bool:
	return Game.STRUCTURES.has(kind) and Game.STRUCTURES[kind].get("town", false)


func needs_work() -> bool:
	return state == "site" or state == "ruined" or upgrading


## One hammer blow. Returns a message for the player ("" for nothing to say).
func hammer() -> String:
	if state == "ruined":
		var cost := rebuild_cost()
		if Game.wood < cost:
			return "Rebuilding the %s needs %d wood (you have %d)." % [display_name(), cost, Game.wood]
		Game.wood -= cost
		state = "site"
		rebuilding = true
		work = 0
		work_needed = ceili(Game.STRUCTURES[kind]["work"] * Game.REBUILD_SHARE) if kind != "house" else 10
		refresh()
		return "You start rebuilding the %s. (-%d wood)" % [display_name(), cost]
	if not needs_work():
		return ""
	work += 1
	shake = 0.15
	ov.queue_redraw()
	if work < work_needed:
		return ""
	return _finish()


func _finish() -> String:
	work = 0
	var text := ""
	if upgrading:
		upgrading = false
		Game.house_level += 1
		var lvl: Dictionary = Game.HOUSE_LEVELS[Game.house_level]
		Game.max_health = lvl["max_health"]
		Game.health = Game.max_health
		text = "Your house is now a %s! Max health is %d." % [lvl["name"], Game.max_health]
	else:
		text = "The %s is %s!" % [display_name(), "rebuilt" if rebuilding else "finished"]
		if is_town() and rebuilding:
			var reward: int = Game.STRUCTURES[kind]["reward"]
			Game.gold += reward
			text += " The townsfolk thank you with %dG." % reward
		state = "built"
		rebuilding = false
		hp = max_hp
	refresh()
	completed.emit(self)
	return text


## House: starts expanding to the next level, paying its wood. Returns a message.
func start_upgrade() -> String:
	if upgrading:
		return "Keep hammering to finish the expansion."
	if Game.house_level + 1 >= Game.HOUSE_LEVELS.size():
		return "Your house can't be expanded any further (for now)."
	var next: Dictionary = Game.HOUSE_LEVELS[Game.house_level + 1]
	if Game.wood < next["wood"]:
		return "Expanding to a %s needs %d wood (you have %d)." % [next["name"], next["wood"], Game.wood]
	Game.wood -= next["wood"]
	upgrading = true
	work = 0
	work_needed = next["work"]
	refresh()
	return "Expansion started! Hammer the scaffolding %d times. (-%d wood)" % [work_needed, next["wood"]]


func rebuild_cost() -> int:
	if kind == "house":
		return 20
	return ceili(Game.STRUCTURES[kind]["wood"] * Game.REBUILD_SHARE)


func display_name() -> String:
	return "house" if kind == "house" else Game.STRUCTURES[kind]["name"].to_lower()


## Takes damage (from raiders). At 0 health a barn, stable or town building is ruined.
func damage(amount: int) -> void:
	if state != "built" or kind == "house":
		return
	hp = maxi(hp - amount, 0)
	shake = 0.2
	ov.queue_redraw()
	if hp == 0:
		state = "ruined"
		refresh()
		ruined.emit(self)


## Updates sprites and collision to the current state.
func refresh() -> void:
	var tex_name: String = sprite_name()
	var tex: Texture2D = load("res://assets/sprites/%s.png" % tex_name)
	sprite.texture = tex
	sprite.offset = Vector2(0, -tex.get_height() / 2.0)
	# Town buildings are part of the painted town: while being rebuilt they stay
	# in view (dimmed) behind the scaffolding.
	sprite.visible = state != "site" or is_town()
	sprite.modulate = Color(0.45, 0.4, 0.38) if state == "ruined" else Color.WHITE
	if state == "site" and is_town():
		sprite.modulate = Color(0.7, 0.65, 0.6)
	if is_town():
		z_index = -1  # under everyone: its walls come from the town's walk map
		wall_shape.disabled = true

	var r := wall_rect()
	(wall_shape.shape as RectangleShape2D).size = r.size
	wall_shape.position = r.get_center()

	# The farmhouse's extension wing (shown once built; scaffolding while going up).
	var level_wing: float = Game.HOUSE_LEVELS[Game.house_level]["wing"] if kind == "house" else 0.0
	wing.visible = level_wing > 0.0 and not upgrading
	if wing.visible:
		var wtex: Texture2D = load("res://assets/sprites/cottage_blue.png")
		wing.texture = wtex
		wing.scale = Vector2.ONE * level_wing / wtex.get_height()
		wing.offset = Vector2(0, -wtex.get_height() / 2.0)
		wing.position = Vector2(72.0 + level_wing * 107.0 / 140.0 / 2.0, 0)
	var wr := wing_rect()
	wing_shape.disabled = wr.size == Vector2.ZERO
	if not wing_shape.disabled:
		(wing_shape.shape as RectangleShape2D).size = wr.size
		wing_shape.position = wr.get_center()
	ov.queue_redraw()


func _process(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(shake - delta, 0.0)
		var dx := sin(shake * 70.0) * 1.5 if shake > 0.0 else 0.0
		sprite.position.x = dx if state != "site" else 0.0
		ov.queue_redraw()


func sprite_name() -> String:
	if kind == "house":
		return "house"
	if is_town():
		return "townmap_" + kind
	return Game.STRUCTURES[kind]["sprite"]


func _draw_overlay() -> void:
	if state == "site" and is_town():
		_draw_scaffold(wall_rect())
	elif state == "site":
		_draw_site(lot_rect())
	elif upgrading:
		_draw_scaffold(wing_rect())
	elif state == "ruined":
		_draw_ruin()
	if needs_work() and state != "ruined":
		_draw_bar(float(work) / work_needed, Color(0.95, 0.8, 0.3))
	elif state == "built" and hp < max_hp:
		_draw_bar(float(hp) / max_hp, Color(0.9, 0.3, 0.25))


## Dirt lot with a timber frame that fills in as the work progresses.
func _draw_site(r: Rect2) -> void:
	var shake_x := sin(shake * 70.0) * 1.5 if shake > 0.0 else 0.0
	var lot := r.grow_individual(4, 4, 4, 4)
	ov.draw_rect(lot, Color(0.45, 0.33, 0.2, 0.85))
	ov.draw_rect(lot, Color(0.3, 0.2, 0.1), false, 2.0)
	var t := float(work) / work_needed
	var top := r.end.y - r.size.y * (0.25 + 0.75 * t)
	# Corner and middle posts rise with progress.
	for x in [r.position.x + 4, r.get_center().x, r.end.x - 4]:
		ov.draw_line(Vector2(x + shake_x, r.end.y), Vector2(x + shake_x, top), SCAFFOLD, 4.0)
	# Wall planks fill in from the bottom.
	var y := r.end.y - 6
	while y > top + 4:
		ov.draw_line(Vector2(r.position.x + 4, y), Vector2(r.end.x - 4, y), PLANK, 3.0)
		y -= 10
	ov.draw_line(Vector2(r.position.x, top), Vector2(r.end.x, top), SCAFFOLD, 3.0)
	# A stack of lumber at the front.
	for i in 3:
		var ly := r.end.y - 4 - i * 4
		ov.draw_line(Vector2(r.get_center().x - 18 + i * 2, ly), Vector2(r.get_center().x + 18 - i * 2, ly), PLANK, 3.0)


## Scaffolding where the house's new wing is going up.
func _draw_scaffold(r: Rect2) -> void:
	var t := float(work) / work_needed
	var top := r.end.y - r.size.y * (0.3 + 0.7 * t)
	ov.draw_rect(Rect2(r.position.x, top, r.size.x, r.end.y - top), Color(0.72, 0.6, 0.45, 0.5))
	var x := r.position.x
	while x <= r.end.x + 0.5:
		ov.draw_line(Vector2(x, r.end.y + 10), Vector2(x, top - 6), SCAFFOLD, 3.0)
		x += r.size.x / 3.0
	var y := r.end.y
	while y > top:
		ov.draw_line(Vector2(r.position.x - 3, y), Vector2(r.end.x + 3, y), PLANK, 3.0)
		y -= 18


## Broken beams over the darkened building.
func _draw_ruin() -> void:
	var r := wall_rect()
	var beam := Color(0.22, 0.15, 0.1)
	ov.draw_line(r.position + Vector2(8, 20), r.end - Vector2(20, 10), beam, 4.0)
	ov.draw_line(Vector2(r.end.x - 10, r.position.y + 30), Vector2(r.position.x + 24, r.end.y - 4), beam, 4.0)
	for i in 5:
		var p := Vector2(r.position.x + 12 + i * r.size.x / 5.0, r.end.y + 6 - (i % 2) * 4)
		ov.draw_rect(Rect2(p, Vector2(12, 5)), Color(0.35, 0.3, 0.28))


func _draw_bar(frac: float, color: Color) -> void:
	var r := wall_rect()
	var w := minf(r.size.x, 60.0)
	var pos := Vector2(-w / 2.0, r.end.y + 12)
	if kind == "house" and upgrading:
		pos = Vector2(wing_rect().get_center().x - w / 2.0, wing_rect().end.y + 12)
	ov.draw_rect(Rect2(pos, Vector2(w, 5)), Color(0, 0, 0, 0.6))
	ov.draw_rect(Rect2(pos, Vector2(w * clampf(frac, 0.0, 1.0), 5)), color)
