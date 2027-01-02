extends RefCounted
## What the pause menu (pause_menu.gd) tells the player, read from the real game: the save (SaveSystem.state, or a save file
## read from disk), the missions (MissionTracker, data/missions.json) and the data files. Nothing here writes anything.
##
## Spoiler rule: only what the player has found, done or been told is returned. Names of people come from data/people.json
## (the names the game shows when they speak), or from the family list below; data/characters.json is never used for a
## name, as it holds names the story has not earned yet. Steps of a mission are returned only when reached. Clues, photos,
## places, rumours, memories and favours are returned only when the save has them. No totals of things still to find.
## Loaded by preload path (no class_name).

const PEOPLE_FILE := "res://data/people.json"
const RUMOURS_FILE := "res://data/rumours.json"
const FAVOURS_FILE := "res://data/favours.json"
const PUZZLES_FILE := "res://data/puzzles.json"
const DESTINATIONS_FILE := "res://data/destinations.json"
const HUD_FILE := "res://data/hud.json"
## The household, who are named from the start of the game.
const FAMILY := {"amelia_bennett": "Amelia", "oliver_bennett": "Oliver", "coco": "Coco", "charlie": "Charlie"}
## The conversations the Notes remember, by the world flag the conversation sets, and which of its lines is kept.
const MEMORY_LINES := {
	"elder_spoken": 3, "memory_henry_heard": 1, "memory_rose_heard": 1, "memory_townsman_heard": 1, "rose_hale_told": 2,
}
## The trail marks of Signs on the Trail, by the flag set when each is found (scripts/trail_signs.gd).
const TRAIL_MARKS := {"leaf": "trail_symbol_leaf_seen", "fence": "trail_symbol_fence_seen", "lens": "trail_symbol_lens_seen"}

static var _cache := {}


static func json(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var result: Dictionary = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	_cache[path] = result
	return result


## One line of a conversation, which is either words or {text, emotion}.
static func line_text(line) -> String:
	return str(line.get("text", "")) if typeof(line) == TYPE_DICTIONARY else str(line)


## The name the game shows for a person: their name in data/people.json, or the family's. "" for anyone else.
static func person_name(person_id: String) -> String:
	if FAMILY.has(person_id):
		return FAMILY[person_id]
	for person in json(PEOPLE_FILE).get("people", []):
		if str(person.get("id", "")) == person_id and str(person.get("name", "")) != "":
			return str(person.name)
	return ""


static func world(state: Dictionary) -> Dictionary:
	var w = state.get("world_state", {})
	return w if typeof(w) == TYPE_DICTIONARY else {}


static func flag(state: Dictionary, key: String) -> bool:
	return world(state).get(key, false) == true


# --- Missions -----------------------------------------------------------------------------------------------------------

## The main missions done, in story order.
static func completed_main(state: Dictionary) -> Array:
	var done: Array = []
	for id in MissionTracker.main_mission_ids():
		if state.get("completed_missions", []).has(id):
			done.append(id)
	return done


## The side quests done, in the order they were finished.
static func completed_side(state: Dictionary) -> Array:
	return state.get("completed_missions", []).filter(func(id): return str(GameData.missions.get(id, {}).get("category", "")) == "side")


## The side quests that are on, each with the step it is at: [{title, step, description}].
static func side_progress() -> Array:
	var out: Array = []
	for id in MissionTracker.active_side():
		var step := MissionTracker.side_step(id)
		out.append({"title": mission_title(id), "step": str(step.get("title", "")), "description": MissionTracker._fill(str(step.get("description", "")))})
	return out


static func mission_title(id: String) -> String:
	return str(GameData.missions.get(id, {}).get("title", id))


## The counter an objective's words carry ("2 of 3 kinds picked" -> "(2/3)"), "" when they carry none. It is the count the HUD
## already shows for the step on now, so it reveals nothing ahead.
static func counter(text: String) -> String:
	var found := RegEx.create_from_string("(\\d+) of (\\d+)").search(text)
	return "" if found == null else "(%s/%s)" % [found.get_string(1), found.get_string(2)]


## The words without the count they begin with ("0 of 3 kinds picked. "), which the page shows beside the title.
static func without_counter(text: String) -> String:
	var rest := RegEx.create_from_string("^(\\(\\d+ of \\d+\\) |\\d+ of \\d+ [^.]*\\.( |$))").sub(text, "")
	return rest if rest != "" else text


## The active mission's progress, for the steps reached so far only: {id, title, steps: [{title, done, current,
## description, counter}], done}. A step is one objective title (steps that share a title are one); the opening's untitled
## steps are left out. Steps not reached yet are neither named nor counted. Empty when no mission is on.
static func mission_progress() -> Dictionary:
	var id := MissionTracker.active_mission()
	if id == "":
		return {}
	var mission: Dictionary = GameData.missions[id]
	var titles: Array = []
	var held := {}
	for step in mission.get("objective_steps", []):
		var title := str(step.get("title", ""))
		if title == "":
			continue
		if not titles.has(title):
			titles.append(title)
			held[title] = true
		if not MissionTracker.condition_met(str(step.get("until", ""))):
			held[title] = false
	var current := MissionTracker.current_step()
	var current_title := str(current.get("title", ""))
	var steps: Array = []
	var done := 0
	var now_words := MissionTracker._fill(str(current.get("description", "")))
	for title in titles:
		if held[title]:
			done += 1
			steps.append({"title": title, "done": true, "current": false, "description": "", "counter": ""})
		elif title == current_title:
			steps.append({"title": title, "done": false, "current": true, "description": now_words, "counter": counter(now_words)})
	if current_title != "" and not titles.has(current_title):
		steps.append({"title": current_title, "done": false, "current": true, "description": now_words, "counter": counter(now_words)})
	return {"id": id, "title": mission_title(id), "steps": steps, "done": done}


## Where the current objective sends the player: the destination names of its step, "" when it names none.
static func next_stops() -> Array:
	var step := MissionTracker.current_step()
	var ids: Array = step.get("destinations", [])
	if ids.is_empty() and str(step.get("destination", "")) != "":
		ids = [step.destination]
	var names: Array = []
	for dest_id in ids:
		var dest: Dictionary = json(DESTINATIONS_FILE).get(str(dest_id), {})
		if dest.has("name"):
			names.append(str(dest.name))
	return names


## Whether the current objective's place is where the player is now.
static func at_next_stop(scene_id: String) -> bool:
	var step := MissionTracker.current_step()
	for dest_id in step.get("destinations", [step.get("destination", "")]):
		if (json(DESTINATIONS_FILE).get(str(dest_id), {}).get("reached_in", []) as Array).has(scene_id):
			return true
	return false


## The world-map place ids the current objective points to (for the map's marker).
static func next_map_places() -> Array:
	var step := MissionTracker.current_step()
	var ids: Array = step.get("destinations", [])
	if ids.is_empty() and str(step.get("destination", "")) != "":
		ids = [step.destination]
	var places: Array = []
	for dest_id in ids:
		var dest: Dictionary = json(DESTINATIONS_FILE).get(str(dest_id), {})
		var place := MapAccess.shown_place(str(dest.get("world", dest.get("map_place", ""))))
		if place != "" and not places.has(place):
			places.append(place)
	return places


# --- Places -------------------------------------------------------------------------------------------------------------

## The name of where the player is: the destination the scene is (Front garden, Café, Western Trail...), else the place
## on the map the save holds.
static func place_name(scene_id: String, state: Dictionary) -> String:
	if scene_id != "":
		var dests := json(DESTINATIONS_FILE)
		for dest_id in dests:
			var dest = dests[dest_id]
			if typeof(dest) == TYPE_DICTIONARY and (dest.get("reached_in", []) as Array).has(scene_id):
				return str(dest.get("name", dest_id))
	return UiData.location_name(str(state.get("current_location", "home")))


## The map place a scene is in (for the map's "you are here").
static func map_place(scene_id: String, state: Dictionary) -> String:
	if scene_id != "":
		var dests := json(DESTINATIONS_FILE)
		for dest_id in dests:
			var dest = dests[dest_id]
			if typeof(dest) == TYPE_DICTIONARY and (dest.get("reached_in", []) as Array).has(scene_id):
				return str(dest.get("world", dest.get("map_place", "")))
	return str(state.get("current_location", "home"))


## The places found: those the save has discovered on the map, then the buildings the player has been inside that are places
## of their own (the Café, the Bookshop, the Library: a floor plan with the place's id). [{id, name, zone}], each once.
static func discovered_places(state: Dictionary) -> Array:
	var out: Array = []
	var ids: Array = []
	for id in state.get("discovered_locations", []):
		if GameData.locations.has(str(id)) and not ids.has(str(id)):
			ids.append(str(id))
	var visited: Array = world(state).get("visited_scenes", []) + world(state).get("rooms_visited", [])
	var plans: Dictionary = FloorPlan._data().get("plans", {})
	for plan_id in plans:
		if ids.has(str(plan_id)) or not GameData.locations.has(str(plan_id)):
			continue
		for room in plans[plan_id].get("rooms", []):
			if visited.has(str(room.get("scene", ""))) or visited.has(str(room.get("id", ""))):
				ids.append(str(plan_id))
				break
	for id in ids:
		out.append({"id": id, "name": UiData.location_name(id), "zone": GameData.locations[id].get("zone")})
	return out


# --- Discoveries --------------------------------------------------------------------------------------------------------

## The clues collected, in the order found: {id, title, body, image, status}.
static func clues(state: Dictionary) -> Array:
	var out: Array = []
	for id in state.get("collected_clues", []):
		var clue: Dictionary = GameData.clues.get(id, {})
		var evidence: Dictionary = GameData.evidence.get(id, {})
		if clue.is_empty() and evidence.is_empty():
			continue
		var record := clue if not clue.is_empty() else evidence
		var body := str(clue.get("description_found", ""))
		if body == "" and evidence.has("facts"):
			body = str((evidence.facts as Array)[0]) if not (evidence.facts as Array).is_empty() else ""
		out.append({"id": id, "title": str(record.get("title", id)), "body": body,
			"image": str(clue.get("image", evidence.get("front", ""))), "status": _status(state, id)})
	return out


## The photographs discovered: {id, title, body, image, status}.
static func photos(state: Dictionary) -> Array:
	var out: Array = []
	var records = state.get("evidence", {})
	if typeof(records) != TYPE_DICTIONARY:
		return out
	for id in records:
		var evidence: Dictionary = GameData.evidence.get(id, {})
		if str(evidence.get("kind", "")) != "photo":
			continue
		var facts: Array = evidence.get("facts", [])
		out.append({"id": id, "title": str(evidence.get("title", id)), "body": str(facts[0]) if not facts.is_empty() else "",
			"image": str(evidence.get("front", "")), "status": _status(state, id)})
	return out


static func _status(state: Dictionary, id: String) -> String:
	var records = state.get("evidence", {})
	if typeof(records) != TYPE_DICTIONARY:
		return ""
	return str(records.get(id, {}).get("status", ""))


## The items carried: {id, count, name, category, description, icon}.
static func items(state: Dictionary) -> Array:
	var out: Array = []
	var inventory = state.get("inventory", {})
	if typeof(inventory) != TYPE_DICTIONARY:
		return out
	for id in inventory:
		var count := int(inventory[id])
		if count <= 0:
			continue
		var item := UiData.item(str(id))
		out.append({"id": str(id), "count": count, "name": str(item.get("name", id)), "category": str(item.get("category", "")),
			"description": player_words(str(item.get("description", ""))), "icon": str(item.get("icon", ""))})
	return out


## An item's description without the notes for the developers that some carry ("Placeholder icon.").
static func player_words(text: String) -> String:
	var kept: Array = []
	for sentence in text.split(". "):
		if not sentence.to_lower().contains("placeholder"):
			kept.append(sentence)
	var out := ". ".join(PackedStringArray(kept)).strip_edges()
	if out != "" and not (out.ends_with(".") or out.ends_with("!") or out.ends_with("?")):
		out += "."
	return out


## Counts of what the player has: {clues, photos, items, missions}.
static func counts(state: Dictionary) -> Dictionary:
	var item_count := 0
	for entry in items(state):
		item_count += int(entry.count)
	var done := 0
	for id in state.get("completed_missions", []):
		if str(GameData.missions.get(id, {}).get("category", "")) == "main":
			done += 1
	return {"clues": clues(state).size(), "photos": photos(state).size(), "items": item_count, "missions": done,
		"places": discovered_places(state).size()}


# --- Notes --------------------------------------------------------------------------------------------------------------

## The people met or trusted, with their trust: [{id, name, trust}]. Only people the game names when they speak.
static func people(state: Dictionary) -> Array:
	var ids: Array = []
	for id in world(state).get("talked_to", []):
		if not ids.has(str(id)):
			ids.append(str(id))
	var trust = state.get("character_trust", {})
	if typeof(trust) == TYPE_DICTIONARY:
		for id in trust:
			if not ids.has(str(id)):
				ids.append(str(id))
	var out: Array = []
	for id in ids:
		var name := person_name(id)
		if name == "":
			continue
		out.append({"id": id, "name": name, "trust": int(trust.get(id, 0)) if typeof(trust) == TYPE_DICTIONARY else 0})
	return out


## What residents told the player about the past, from the conversations they have had: [{who, text}].
static func memories(state: Dictionary) -> Array:
	var out: Array = []
	for person in json(PEOPLE_FILE).get("people", []):
		for entry in person.get("lines_when", []):
			var key := str(entry.get("flag", ""))
			if not MEMORY_LINES.has(key) or not flag(state, key):
				continue
			var lines: Array = entry.get("lines", [])
			var index: int = mini(MEMORY_LINES[key], lines.size() - 1)
			if index >= 0:
				out.append({"who": str(person.get("name", "")), "text": line_text(lines[index])})
	return out


## The noticeboard's rumours, once it has been read: [{tag, text}].
static func rumours(state: Dictionary) -> Array:
	if not flag(state, "board_read"):
		return []
	var data := json(RUMOURS_FILE)
	var labels: Dictionary = data.get("tag_labels", {})
	var out: Array = []
	for rumour in data.get("rumours", []):
		out.append({"tag": str(labels.get(rumour.get("tag", ""), "")).trim_prefix("(").trim_suffix(")"), "text": str(rumour.get("text", ""))})
	return out


## The favours asked of the player: [{title, giver, done}].
static func favours(state: Dictionary) -> Array:
	var out: Array = []
	for favour in json(FAVOURS_FILE).get("favours", []):
		var done := flag(state, str(favour.get("done_flag", "")))
		if done or flag(state, str(favour.get("given_flag", ""))):
			out.append({"title": str(favour.get("title", "")), "giver": person_name(str(favour.get("giver", ""))), "done": done})
	return out


## Puzzles solved: [title].
static func puzzles_solved(state: Dictionary) -> Array:
	var out: Array = []
	for puzzle in json(PUZZLES_FILE).get("puzzles", []):
		if flag(state, str(puzzle.get("solved_flag", ""))):
			out.append(str(puzzle.get("title", "")))
	return out


## The fish caught, with the best weight of each, and what people call him for it: {standing, caught: [{icon, text}]}, or empty.
static func fishing(state: Dictionary) -> Dictionary:
	var log: Dictionary = world(state).get("fishing", {})
	var caught: Dictionary = log.get("caught", {})
	if caught.is_empty():
		return {}
	var fish_log: GDScript = load("res://scripts/fishing_log.gd")
	var out := {"standing": "%s, %d fame. %d of %d kinds caught." % [fish_log.rank(int(log.get("fame", 0))), int(log.get("fame", 0)), caught.size(), fish_log.data().fish.size()], "caught": []}
	for one in fish_log.data().fish:
		if caught.has(one.id):
			out.caught.append({"icon": fish_log.icon(one.id), "text": "%s, best %s" % [one.name, fish_log.kilos(float(caught[one.id].best))]})
	return out


## Leads the player holds: the trail marks found (and where), and the cabin once someone has told of it.
static func leads(state: Dictionary) -> Array:
	var out: Array = []
	var puzzle: Dictionary = {}
	for entry in json(PUZZLES_FILE).get("puzzles", []):
		if str(entry.get("id", "")) == "EV-PZ-001":
			puzzle = entry
	for mark in TRAIL_MARKS:
		if flag(state, TRAIL_MARKS[mark]):
			var name := str(puzzle.get("names", {}).get(mark, mark.capitalize()))
			out.append("%s mark, %s." % [name, str(puzzle.get("places", {}).get(mark, "found on the trail"))])
	if flag(state, "cabin_lead_known"):
		for person in json(PEOPLE_FILE).get("people", []):
			for entry in person.get("lines_when", []):
				var notice := str(entry.get("notice", ""))
				if (entry.get("also", []) as Array).has("cabin_lead_known") and notice != "":
					out.append(notice.trim_prefix("Map note: ") + ".")
	return out


# --- The save -----------------------------------------------------------------------------------------------------------

static func chapter_title(number: int) -> String:
	var title := chapter_name(number)
	return "Chapter %02d" % number if title == "" else "Chapter %02d – %s" % [number, title]


## A chapter's own name ("The Arrival"), "" when it has none.
static func chapter_name(number: int) -> String:
	return str(json(HUD_FILE).get("chapters", {}).get(str(number), ""))


## The first three missions' journal lines in data/missions.json are notes for the designers ("learn movement and
## interaction"), not story. Until that file is given player-facing lines, the Story page tells these three in the player's
## words, from what happens in them (their objective steps) and the premise (Oliver and Amelia come to Evervale to build a
## quiet life). "done" is said once the mission is finished, "now" while it is under way.
const STORY_LINES := {
	"M01": {"done": "Oliver and Amelia have moved into their new house in Evervale, hoping to build a quiet life, and Coco and Charlie have made themselves at home.",
		"now": "Oliver and Amelia have just arrived in Evervale, hoping to build a quiet life. The new house is waiting to be explored."},
	"M02": {"done": "In the Town Square, everyone had a story to tell, and it was dark before Oliver got home. Amelia had supper waiting.",
		"now": "The town is only a short walk away. It is time to meet the neighbours."},
	"M03": {"done": "Henry saved a seat at his café and gave a warm welcome to Evervale.",
		"now": "Henry has asked them to his café in the Town Square."},
}


## The story so far, as the journal tells it: one paragraph for each main mission done (its journal entry), and the one under
## way (its short description). [{title, text, active}]. Only missions the player has reached. A mission whose journal line is
## a designer's note is told by STORY_LINES instead.
static func story(state: Dictionary) -> Array:
	var out: Array = []
	for id in completed_main(state):
		var mission: Dictionary = GameData.missions[id]
		var text := str(STORY_LINES[id].done) if STORY_LINES.has(id) else str(mission.get("journal_update", mission.get("short_description", "")))
		out.append({"title": mission_title(id), "text": text, "active": false})
	var active := MissionTracker.active_mission()
	if active != "":
		var text := str(STORY_LINES[active].now) if STORY_LINES.has(active) else str(GameData.missions[active].get("short_description", ""))
		out.append({"title": mission_title(active), "text": text, "active": true})
	return out


# --- Pictures of places -------------------------------------------------------------------------------------------------

## The illustration of each place (Evervale's own backgrounds), by scene id and by map place id. A crop of each is the
## photograph on the menu's first page and the thumbnail of a save. [path, crop as fractions x, y, w, h].
const HOME_PICTURE := ["res://assets/environments/home_exterior.png", Rect2(0.3, 0.0, 0.5, 0.52)]
const TOWN_PICTURE := ["res://assets/environments/town_front.webp", Rect2(0.18, 0.12, 0.66, 0.46)]
const GARDEN_PICTURE := ["res://assets/environments/garden/community_garden.webp", Rect2(0.1, 0.1, 0.8, 0.7)]
const FOREST_PICTURE := ["res://assets/environments/forest.webp", Rect2(0.1, 0.1, 0.8, 0.7)]
const OBJECTIVE_PICTURE := "res://assets/ui/objectives/%s.webp"
const SCENE_PICTURES := {
	"exterior_home": HOME_PICTURE, "home_floor1": ["res://assets/environments/home_floor1.webp", Rect2(0.1, 0.05, 0.8, 0.75)],
	"bedroom_upstairs": ["res://assets/environments/bedroom_upstairs.webp", Rect2(0.1, 0.05, 0.8, 0.75)],
	"town_square": TOWN_PICTURE, "cafe": ["res://assets/environments/cafe_interior.webp", Rect2(0.1, 0.05, 0.8, 0.75)],
	"bookstore": ["res://assets/environments/bookstore_interior.webp", Rect2(0.1, 0.05, 0.8, 0.75)],
	"florist": ["res://assets/environments/florist_interior.webp", Rect2(0.1, 0.05, 0.8, 0.75)],
	"emporium": ["res://assets/environments/emporium_interior.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"community_garden": GARDEN_PICTURE, "forest": FOREST_PICTURE,
}
const PLACE_PICTURES := {
	"home": HOME_PICTURE, "town_square": TOWN_PICTURE, "greenhouse": GARDEN_PICTURE, "forest": FOREST_PICTURE,
	"cafe": SCENE_PICTURES["cafe"], "bookshop": SCENE_PICTURES["bookstore"],
	"farm": ["res://assets/environments/farm.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"riverbank": ["res://assets/environments/riverbank.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"college": ["res://assets/environments/college.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"residential": ["res://assets/environments/neighbourhood.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"beach": ["res://assets/environments/beach.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"viewpoint": ["res://assets/environments/viewpoint.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"lighthouse": ["res://assets/environments/lighthouse_front.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"lake": ["res://assets/environments/lake_sw.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"old_mill": ["res://assets/environments/old_mill.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"town_hall": ["res://assets/environments/town_hall.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"mountain_trail": ["res://assets/environments/mountain_trail.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"school_garden": ["res://assets/environments/school_garden.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"silas_study": ["res://assets/environments/silas_study.png", Rect2(0.1, 0.05, 0.8, 0.75)],
	"campground": ["res://assets/environments/campground.png", Rect2(0.1, 0.05, 0.8, 0.75)],
}


## The photograph of the objective: the spot it is about (its step's "picture", taken by tools/shoot_objectives.gd), or where the
## player is when the objective on show is not the missions' own. [path, crop].
static func picture_of_objective(title: String, scene_id: String, state: Dictionary) -> Array:
	var step := MissionTracker.current_step()
	var path := OBJECTIVE_PICTURE % str(step.get("picture", ""))
	if title != "" and str(step.get("title", "")) == title and ResourceLoader.exists(path):
		return [path, Rect2(0, 0, 1, 1)]
	return picture_here(scene_id, state)


## The picture of where the player is: the scene's own, else the map place's, else home. [path, crop].
static func picture_here(scene_id: String, state: Dictionary) -> Array:
	if SCENE_PICTURES.has(scene_id):
		return SCENE_PICTURES[scene_id]
	if scene_id.begins_with("woodland_"):
		return FOREST_PICTURE
	return picture_of_place(str(state.get("current_location", "home")))


static func picture_of_place(place_id: String) -> Array:
	return PLACE_PICTURES.get(place_id, HOME_PICTURE)


## Whether the menu may send the player to the world map from this scene: only from a place outdoors whose own road leads
## onto the map (an outdoor scene with a gate to it), never from inside a building, the map itself or the title, and not while
## the scene is moving the player somewhere.
static func travel_allowed(scene: Node) -> bool:
	if scene == null or scene.scene_file_path in ["", "res://scenes/WorldMap.tscn", "res://scenes/StartScreen.tscn"]:
		return false
	if scene.get("transitioning") == true or scene.get("locked") == true:
		return false
	var scene_id := str(scene.get("SCENE_ID")) if scene.get("SCENE_ID") != null else ""
	if scene_id == "" or FloorPlan.is_indoor(scene_id):
		return false
	var gate = scene.get("GATE_RECT")
	if gate is Rect2:
		return (gate as Rect2).size != Vector2.ZERO
	return scene.get("change_scenes") == true


## A save on disk (0: the main save, 1 to 4: a slot), read without loading it. Empty when there is none or it cannot be read.
static func saved_state(slot := 0) -> Dictionary:
	return SaveSystem.read_slot(slot)


## The save's time as unix seconds (UTC), 0 when there is none.
static func saved_at(slot := 0) -> int:
	var path: String = SaveSystem.slot_path(slot)
	return FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0


static func slot_name(slot: int) -> String:
	return "Autosave" if slot == 0 else "Slot %d" % slot


const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


## A unix time (UTC) as the player's local date and time: ["Dec 15, 2026", "02:05 PM"].
static func date_and_time(unix: int) -> Array:
	var offset := Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system(false)) - Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system(true))
	var d := Time.get_datetime_dict_from_unix_time(unix + int(offset))
	var hour := int(d.hour) % 12
	return ["%s %d, %d" % [MONTHS[int(d.month) - 1], int(d.day), int(d.year)],
		"%02d:%02d %s" % [12 if hour == 0 else hour, int(d.minute), "PM" if int(d.hour) >= 12 else "AM"]]


## How long ago a unix time (UTC) was, in words.
static func ago(unix: int) -> String:
	var seconds := int(Time.get_unix_time_from_system()) - unix
	if seconds < 60:
		return "just now"
	if seconds < 3600:
		var minutes := seconds / 60
		return "1 minute ago" if minutes == 1 else "%d minutes ago" % minutes
	if seconds < 86400:
		var hours := seconds / 3600
		return "1 hour ago" if hours == 1 else "%d hours ago" % hours
	var days := seconds / 86400
	return "1 day ago" if days == 1 else "%d days ago" % days


## A short card of a save state: {chapter, place, day}.
static func summary(state: Dictionary) -> Dictionary:
	return {
		"chapter": chapter_title(int(state.get("current_chapter", 1))),
		"place": UiData.location_name(str(state.get("current_location", "home"))),
		"day": int(state.get("day", 1)),
	}


## What the game holds now that the save file does not: short phrases, empty when nothing is new.
static func since_save(now: Dictionary, saved: Dictionary) -> Array:
	var out: Array = []
	if saved.is_empty():
		return out
	var a := counts(now)
	var b := counts(saved)
	var parts := [["missions", "mission completed", "missions completed"], ["clues", "clue found", "clues found"],
		["photos", "photograph found", "photographs found"], ["items", "item picked up", "items picked up"],
		["places", "place discovered", "places discovered"]]
	for part in parts:
		var more := int(a[part[0]]) - int(b[part[0]])
		if more > 0:
			out.append("%d %s" % [more, part[1] if more == 1 else part[2]])
	if int(now.get("day", 1)) > int(saved.get("day", 1)):
		out.append("Day %d reached" % int(now.get("day", 1)))
	if str(now.get("current_location", "")) != str(saved.get("current_location", "")):
		out.append("now at " + UiData.location_name(str(now.get("current_location", ""))))
	return out
