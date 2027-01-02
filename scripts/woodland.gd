extends RefCounted
## Static helpers of the Woodland network (21 scenes W01..W21, docs/WOODLAND_CONTRACT.md): the scene path of an id, the route
## flags table, the adjacency graph, and opening a blocked route. No class_name: load it by path
## (const Woodland = preload("res://scripts/woodland.gd")).

const SCENE_DIR := "res://scenes/woodland/"
const DATA_DIR := "res://data/woodland/"
const IDS := ["W01", "W02", "W03", "W04", "W05", "W06", "W07", "W08", "W09", "W10", "W11",
		"W12", "W13", "W14", "W15", "W16", "W17", "W18", "W19", "W20", "W21"]

## The adjacency list of the guide (CLAUDE_NETWORK_BUILD.md). "village" is the way back to the world map (W01 only).
const ADJACENCY := {
	"W01": ["village", "W02", "W03"],
	"W02": ["W01", "W04", "W12"],
	"W03": ["W01", "W04"],
	"W04": ["W03", "W05", "W02"],
	"W05": ["W04", "W06", "W07"],
	"W06": ["W05", "W10"],
	"W07": ["W05", "W08", "W12"],
	"W08": ["W07", "W09", "W12", "W10"],
	"W09": ["W08", "W13"],
	"W10": ["W06", "W08", "W11"],
	"W11": ["W10"],
	"W12": ["W02", "W07", "W08", "W13", "W15"],
	"W13": ["W09", "W12"],
	"W14": ["W15"],
	"W15": ["W14", "W12", "W16"],
	"W16": ["W15", "W17", "W18"],
	"W17": ["W16", "W19"],
	"W18": ["W16", "W19"],
	"W19": ["W17", "W18", "W20"],
	"W20": ["W19", "W21"],
	"W21": ["W20"],
}

## W05 <-> W15 is a story-locked shortcut that the guide lists only in its blocked-routes table, not in the adjacency list.
const SHORTCUTS := [["W05", "W15"]]

## The blocked routes. Keyed by the flag that opens them. A route is open when world_state[flag] is true, or when one of
## its story conditions holds:
##   alt_flags            another world_state flag that also opens it
##   missions_done        mission ids that are completed
##   missions_started     mission ids that are completed or the main mission that is on now
##   also                 other route flags that must ALSO be open (a route needs ALL its requirements)
##   edges                [[a, b], ...]: one flag gating several connections (instead of a/b)
## "item" is the tool that opens it at the blocker (used, not consumed); routes without an item open by the story only.
## DEEP_FLAG is the start-range gate: a new game is limited to W01..W06; the boundary exits (see docs/WOODLAND_NETWORK.md,
## "Start range") stay shut until the story opens it: completing EV-MQ-008 (plan D1).
const DEEP_FLAG := "woodland_deep_open"
const ROUTES := {
	"woodland_deep_open": {
		"edges": [["W02", "W12"], ["W05", "W07"], ["W06", "W10"]], "missions_done": ["EV-MQ-008"],
		"missing": ["The way on is not clear yet."],
	},
	"woodland_west_open": {
		"a": "W02", "b": "W04", "item": "clearing_tool", "missions_done": ["EV-MQ-005"], # he saws it through himself (scripts/trail_signs.gd)
		"label": "Cut the trunk",
		"use": ["There. Clean through, and the old track is open."],
		"missing": ["A fallen trunk lies across the old track. It would take a saw to get through this."],
	},
	"woodland_boulders_cleared": {
		"a": "W10", "b": "W11", "item": "miners_tool",
		"label": "Break up the boulders",
		"use": ["The miner's tool bites into the roots and the boulders give way. The way is open."],
		"missing": ["Mossy boulders and thick roots fill the path. I would need a miner's tool."],
	},
	"woodland_passage_open": {
		"a": "W05", "b": "W15", "missions_done": ["EV-MQ-008"], "also": ["woodland_deep_open"],
		"missing": ["The passage is sealed. Not yet."],
	},
	"woodland_thorns_cleared": {
		"a": "W16", "b": "W17", "item": "machete",
		"label": "Cut through the thorns",
		"use": ["The machete cuts the thorns and vines away. The arch stands clear."],
		"missing": ["Thorns and vines choke the arch. I would need something to cut with."],
	},
	"woodland_hidden_trail_open": {
		"a": "W17", "b": "W19", "alt_flags": ["ancient_tree_event_done"], "missions_started": ["EV-MQ-010"],
		"missing": ["I see no trail here."],
	},
	"woodland_hollow_open": {
		"a": "W20", "b": "W21", "missions_done": ["EV-MQ-011"],
		"missing": ["It will not open."],
	},
}


## The scene file of a woodland id ("W05"), or "" when it is not one of the 21.
static func scene_path(id: String) -> String:
	return SCENE_DIR + id + ".tscn" if id in IDS else ""


## The data file of a woodland id.
static func data_path(id: String) -> String:
	return DATA_DIR + id + ".json"


## The adjacency graph: id -> Array of neighbour ids ("village" for W01's way to the map). A copy.
static func graph() -> Dictionary:
	return ADJACENCY.duplicate(true)


## True when the two scenes are neighbours in the guide's graph.
static func connected(a: String, b: String) -> bool:
	return ADJACENCY.has(a) and b in ADJACENCY[a]


## The route flag that blocks the two scenes, or "" when that connection is never blocked.
static func route_flag(a: String, b: String) -> String:
	for flag in ROUTES:
		var route: Dictionary = ROUTES[flag]
		for edge in route.get("edges", [[route.get("a", ""), route.get("b", "")]]):
			if (edge[0] == a and edge[1] == b) or (edge[0] == b and edge[1] == a):
				return flag
	return ""


## All route flags, in the guide's order.
static func route_flags() -> Array:
	return ROUTES.keys()


## Opens a blocked route: sets the flag in world_state (the debug/QA way, and what a tool or the story does). Saves.
static func open_route(flag: String) -> void:
	SaveSystem.state.world_state[flag] = true
	SaveSystem.save_game()


## Opens every blocked route (debug/QA).
static func open_all_routes() -> void:
	for flag in ROUTES:
		SaveSystem.state.world_state[flag] = true
	SaveSystem.save_game()


## Closes a route again (tests and QA).
static func close_route(flag: String) -> void:
	SaveSystem.state.world_state.erase(flag)
	for alt in ROUTES.get(flag, {}).get("alt_flags", []):
		SaveSystem.state.world_state.erase(alt)


## True when the route is open: its own flag, or a story condition of the table above. A flag that is not a route flag is
## simply a world_state flag.
static func is_open(flag: String) -> bool:
	if flag == "":
		return true
	var state: Dictionary = SaveSystem.state
	var route: Dictionary = ROUTES.get(flag, {})
	for req in route.get("also", []):
		if not is_open(req):
			return false
	if state.world_state.get(flag, false) == true:
		return true
	for alt in route.get("alt_flags", []):
		if state.world_state.get(alt, false) == true:
			return true
	for id in route.get("missions_done", []):
		if state.completed_missions.has(id):
			return true
	for id in route.get("missions_started", []):
		if state.completed_missions.has(id) or MissionTracker.active_mission() == id:
			return true
	return false


## True when Oliver has the tool that opens the route (a route without a tool: false).
static func has_tool(flag: String) -> bool:
	var item: String = ROUTES.get(flag, {}).get("item", "")
	return item != "" and int(SaveSystem.state.inventory.get(item, 0)) > 0


## A picture of the network: the texture of a woodland picture. The imported resource when the editor has imported it,
## otherwise the PNG read straight from disk (so tests and the game work before the import). Null when neither works.
static func load_picture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	var disk := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(disk):
		var image := Image.load_from_file(disk)
		if image != null and not image.is_empty():
			return ImageTexture.create_from_image(image)
	return null
