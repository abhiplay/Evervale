class_name MapAccess
extends RefCounted
## Which places on the town map can be visited, and which carry a story marker ("!"). Static, so it can be checked
## without a scene running.
##
## A place in data/locations.json with "unlock_when" (a list of mission conditions, see MissionTracker) is locked until
## every condition holds. A place without it is always open. A place is marked with "!" when the current objective step
## (data/missions.json) names it as a destination: "destination": "<id>" or "destinations": ["<id>", ...]. The id is a
## data/destinations.json entry (the steps of the side quests that are on count as well); its "map_place" (or "world") is the place on the map the marker goes over.


static func is_unlocked(location: Dictionary) -> bool:
	for condition in location.get("unlock_when", []):
		if not MissionTracker.condition_met(str(condition)):
			return false
	return true



## False for a secret of the forest ("hidden_until" in data/locations.json) that Oliver has not found yet: the map leaves it out.
static func is_shown(location: Dictionary) -> bool:
	for condition in location.get("hidden_until", []):
		if not MissionTracker.condition_met(str(condition)):
			return false
	return true


## The place to point to on the map for a place: itself, or the one it is found through ("hidden_in") while it is still a secret.
static func shown_place(id: String) -> String:
	var location: Dictionary = GameData.locations.get(id, {})
	return id if is_shown(location) else str(location.get("hidden_in", ""))


## The ids of the places on the map that carry a "!" now, in the order the step names them.
static func marked_places() -> Array[String]:
	var step := MissionTracker.current_step()
	var names: Array = []
	if step.has("destinations"):
		names = step.destinations
	elif step.has("destination"):
		names = [step.destination]
	names = names.duplicate()
	for id in MissionTracker.active_side():
		var side := MissionTracker.side_step(id)
		if side.has("destination"):
			names.append(side.destination)
	var destinations: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DestinationMarker.DESTINATIONS_DATA))
	var places: Array[String] = []
	for destination in names:
		var entry: Dictionary = destinations.get(destination, {})
		var place := shown_place(str(entry.get("map_place", entry.get("world", ""))))
		if place != "" and not places.has(place):
			places.append(place)
	return places


## Messages and calls the map delivers when it opens (data/map_events.json): each once, in order, once its conditions
## hold. Returns the events delivered now, and remembers them in world_state "map_events_seen" (and "messages").
static func deliver_map_events() -> Array[Dictionary]:
	var world: Dictionary = SaveSystem.state.world_state
	if not world.has("map_events_seen"):
		world["map_events_seen"] = []
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/map_events.json"))
	var delivered: Array[Dictionary] = []
	for event in data.get("events", []):
		if world.map_events_seen.has(event.id):
			continue
		var ready := true
		for condition in event.get("when", []):
			if not MissionTracker.condition_met(str(condition)):
				ready = false
		if not ready:
			continue
		world.map_events_seen.append(event.id)
		if not world.has("messages"):
			world["messages"] = []
		world.messages.append({"id": event.id, "from": event.get("from", ""), "text": event.get("text", "")})
		delivered.append(event)
	if not delivered.is_empty():
		SaveSystem.save_game()
	return delivered
