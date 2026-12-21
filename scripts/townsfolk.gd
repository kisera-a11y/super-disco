extends Node
## Runs the townsfolk: who is where by the clock, walking them through town
## and in and out of buildings, sending them home when bandits come, and
## picking what they say.

const Data := preload("res://scripts/townsfolk_data.gd")
const NpcScript := preload("res://scripts/npc.gd")

var main: Node2D
var people := {}  # id -> npc node


func setup(main_node: Node2D) -> void:
	main = main_node
	for id in Data.PEOPLE:
		var npc := NpcScript.new()
		npc.id = id
		npc.display_name = Data.PEOPLE[id]["name"]
		main.world.add_child(npc)
		people[id] = npc
	place_everyone()


## Puts everyone straight where they should be right now (morning, or setup).
func place_everyone() -> void:
	for id in people:
		var npc: Node2D = people[id]
		var where := _resolve(id, wanted_place(id))
		npc.place = where
		var spot := place_point(where)
		npc.snap(spot, place_area(where))


## The place `id`'s schedule says for the current time.
func wanted_place(id: String) -> String:
	if raid_on():
		return Data.PEOPLE[id]["home"]
	var current: String = Data.PEOPLE[id]["schedule"][0][1]
	for entry in Data.PEOPLE[id]["schedule"]:
		if Game.minutes >= entry[0]:
			current = entry[1]
	return current


## Swaps a place someone can't get into (its building is wrecked) for one
## they can: their home, then the inn, then the town square.
func _resolve(id: String, where: String) -> String:
	for candidate in [where, Data.PEOPLE[id]["home"], "inn_" + id, "square_" + id]:
		if Data.PLACES.has(candidate) and _open(candidate):
			return candidate
	return "shop_front"


func _open(where: String) -> bool:
	var p: Dictionary = Data.PLACES[where]
	return not p.has("in") or main.doors.has(p["in"])


## True while bandits are in town: everyone stays indoors.
func raid_on() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.mode == "town":
			return true
	return false


func place_area(where: String) -> String:
	return Data.PLACES[where].get("in", "town")


func place_point(where: String) -> Vector2:
	var p: Dictionary = Data.PLACES[where]
	if p.has("in"):
		return main.interiors[p["in"]].point(p["at"])
	return main.TOWN_ORIGIN + p["at"]


func _physics_process(_delta: float) -> void:
	if main == null:
		return
	var hiding := raid_on()
	for id in people:
		var npc: Node2D = people[id]
		var where := _resolve(id, wanted_place(id))
		# During a raid, anyone outdoors ducks straight inside.
		if hiding and npc.area == "town" and place_area(where) != "town":
			npc.place = where
			npc.snap(place_point(where), place_area(where))
			continue
		if where != npc.place:
			_go(npc, where)


## Sets off for a new place: out of the current building if inside, along the
## roads, and in through the new building's door.
func _go(npc: Node2D, where: String) -> void:
	npc.place = where
	var dest_area := place_area(where)
	var dest := place_point(where)
	if npc.area == dest_area and dest_area != "town":
		npc.snap(dest, dest_area)  # a different spot in the same room
		return
	var start: Vector2 = npc.global_position
	if npc.area != "town":
		var out: Vector2 = main.doors.get(npc.area, start) + Vector2(0, 22)
		npc.snap(out, "town")
		start = out
	var goal := dest
	npc.enter = ""
	if dest_area != "town":
		goal = main.doors[dest_area] + Vector2(0, 8)
	npc.route = route(start, goal)
	if dest_area != "town":
		npc.enter = dest_area
		npc.inside_at = dest


## Waypoints from `a` to `b` in town, keeping to the roads: up to the main
## street (via the south lane and the path by the well for the south side).
func route(a: Vector2, b: Vector2) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if _south(a) == _south(b):
		# Same side of town: along that side's street.
		var y: float = main.TOWN_ORIGIN.y + (732.0 if _south(a) else 418.0)
		pts = [Vector2(a.x, y), Vector2(b.x, y), b]
	else:
		pts.append_array(_to_road(a))
		var back := _to_road(b)
		back.reverse()
		pts.append_array(back)
		pts.append(b)
	var out: Array[Vector2] = []
	for p in pts:
		if out.is_empty() or out[-1].distance_to(p) > 1.0:
			out.append(p)
	return out


## True for points on the south side of town (the cottages' lane).
func _south(p: Vector2) -> bool:
	return p.y > main.TOWN_ORIGIN.y + 560


func _to_road(p: Vector2) -> Array[Vector2]:
	var o: Vector2 = main.TOWN_ORIGIN
	var road_y := o.y + 418
	if _south(p):
		var lane_y := o.y + 732
		var path_x := o.x + 640
		return [Vector2(p.x, lane_y), Vector2(path_x, lane_y), Vector2(path_x, road_y)]
	return [Vector2(p.x, road_y)]


## The townsperson within reach of `pos` (not walking through a door), or null.
func person_near(pos: Vector2, reach := 40.0) -> Node2D:
	var best: Node2D = null
	var best_d := reach
	for id in people:
		var npc: Node2D = people[id]
		var d := pos.distance_to(npc.global_position + Vector2(0, -14))
		if d < best_d:
			best = npc
			best_d = d
	return best


## True if `id` is at their place and it's inside `area` (e.g. Tessa at her counter).
func at_place(id: String, where: String) -> bool:
	var npc: Node2D = people[id]
	return npc.place == where and npc.area == place_area(where)


## Today's line from `id`, picked by what's going on.
func line_for(id: String) -> String:
	var lines: Dictionary = Data.LINES[id]
	if not id in Game.met:
		return lines["first"][0]
	var home: String = Data.PEOPLE[id]["home"]
	if not _open(home):
		return lines["home_ruined"][0]
	if Game.last_town_raid_day > 0 and Game.day - Game.last_town_raid_day <= 1:
		return _pick(lines["raid"], id)
	var pool: Array = []
	pool.append_array(lines[Game.season()])
	pool.append_array(lines["general"])
	if Game.hearts(id) >= 4:
		pool.append_array(lines["close"])
	return _pick(pool, id)


## A line that changes from day to day (and differs between people).
func _pick(pool: Array, id: String) -> String:
	return pool[(Game.day * 7 + id.length() * 3 + Game.minutes / 180) % pool.size()]


func gift_line(id: String, reaction: String) -> String:
	return Data.LINES[id][reaction]


## The heart event ready to play where the farmer is (`location`: "town" or
## an interior key), or {}. Each person's events play in order; one a day.
func heart_event_for(location: String, player_pos: Vector2) -> Dictionary:
	if Game.heart_event_today or raid_on():
		return {}
	var next := {}  # person -> their first event not yet seen
	for ev in Data.HEART_EVENTS:
		if not ev["id"] in Game.heart_events_done and not next.has(ev["person"]):
			next[ev["person"]] = ev
	for person in next:
		var ev: Dictionary = next[person]
		if Game.hearts(person) < ev["hearts"] or ev["where"] != location:
			continue
		if Game.minutes < ev["from"] or Game.minutes >= ev["to"]:
			continue
		var npc: Node2D = people[person]
		if npc.area != location or npc.walking():
			continue
		if location == "town" and npc.global_position.distance_to(player_pos) > 220.0:
			continue
		return ev
	return {}


## After a raid is beaten off, everyone in town is grateful.
func thank_defender() -> void:
	for id in people:
		Game.add_friendship(id, Game.FRIEND_DEFENDED)
