extends Node
## Decides which story beat (from story_data.gd) is ready to play right now.

const Data := preload("res://scripts/story_data.gd")

var main: Node


func setup(main_node: Node) -> void:
	main = main_node


func beat(id: String) -> Dictionary:
	for b in Data.BEATS:
		if b["id"] == id:
			return b
	return {}


## The first beat not yet played whose conditions all hold here and now, or {}.
func ready_beat(location: String, player_pos: Vector2) -> Dictionary:
	for b in Data.BEATS:
		if Game.story_done.has(b["id"]):
			continue
		if conditions_met(b.get("when", {}), location, player_pos):
			return b
	return {}


func conditions_met(when: Dictionary, location: String, player_pos: Vector2) -> bool:
	if not when.get("during_raid", false) and main.townsfolk.raid_on():
		return false
	for id in when.get("after", []):
		if not Game.story_done.has(id):
			return false
	if when.has("where") and when["where"] != location:
		return false
	if when.has("from") and Game.minutes < when["from"]:
		return false
	if when.has("to") and Game.minutes >= when["to"]:
		return false
	if when.has("day_min") and Game.day < when["day_min"]:
		return false
	if when.has("days_after"):
		var since: String = when["days_after"][0]
		if not Game.story_done.has(since) or Game.day - int(Game.story_done[since]) < int(when["days_after"][1]):
			return false
	if when.has("season") and Game.season() != when["season"]:
		return false
	for person in when.get("hearts", {}):
		if Game.hearts(person) < when["hearts"][person]:
			return false
	if when.has("shipped_min") and Game.shipped_total < when["shipped_min"]:
		return false
	if when.has("raid_over") and not raid_over(when["raid_over"]):
		return false
	for f in when.get("flags", []):
		if not f in Game.flags:
			return false
	for f in when.get("not_flags", []):
		if f in Game.flags:
			return false
	if when.has("present") and not _present(when["present"], location, player_pos):
		return false
	return true


## A town raid has happened and is over: beaten, or its night has passed.
func raid_over(event_id: String) -> bool:
	if not event_id in Game.events_done:
		return false
	return event_id in Game.raids_beaten or Game.day > Game.last_town_raid_day


func _present(person: String, location: String, player_pos: Vector2) -> bool:
	var npc: Node2D = main.townsfolk.people[person]
	if npc.area != location or npc.walking():
		return false
	return location != "town" or npc.global_position.distance_to(player_pos) <= 220.0
