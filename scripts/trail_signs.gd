extends Node2D
## Signs on the Trail (EV-MQ-005, docs/P3_CONTRACT.md): the three carved marks on the trees of W03 (LEAF), W04 (FENCE) and
## W05 (LENS), and the trail cache in the roots of W05. A child of a Woodland scene (no class_name; load it by path):
##   add_child(load("res://scripts/trail_signs.gd").new(self))
##
## The interactables live in data/woodland/W03, W04 and W05.json (ids W03_trail_leaf, W04_trail_fence, W05_trail_lens,
## W05_trail_cache). The Woodland scene builds them like any other; this node takes them out of the scene's list until
## EV-MQ-005 is the active mission (so no flag is set early), puts them back while it is on and after it is done (they stay
## inspectable), and gives them their changing lines. A mark's seen flag is written by the scene's own look (the "flag" key).
##
## The cache: with all three marks seen it opens the symbol puzzle EV-PZ-001 (HudEvents.puzzle_requested; the screen is part B's).
## Once the puzzle is solved (world_state puzzles[EV-PZ-001].solved, which sets puzzle_pz001_solved here if the screen has not) the
## same spot takes the contents: trail_cache_opened is written first, then the reward is granted once (trail_signs_rewarded is
## written before anything is given): Trail Cache Key, Partial cabin map, north_trail_open, cabin_route_known, Amelia +5.
## Nothing here gates the way from W05 to W06.
##
## The three carvings are part of the painted scenes; here they only glow until they are found. The hollow is a picture, cut by
## tools/cut_items.gd from docs/art_requests/items/trail_pieces.png.

const MISSION := "EV-MQ-005"
const PUZZLE_ID := "EV-PZ-001"
const SIGNS := {"W03_trail_leaf": "leaf", "W04_trail_fence": "fence", "W05_trail_lens": "lens"}
const SEEN_FLAGS := {"leaf": "trail_symbol_leaf_seen", "fence": "trail_symbol_fence_seen", "lens": "trail_symbol_lens_seen"}
const CACHE_ID := "W05_trail_cache"
const CACHE_ACTION := "trail:cache"
const FLAG_SOLVED := "puzzle_pz001_solved"
const FLAG_OPENED := "trail_cache_opened"
const FLAG_REWARDED := "trail_signs_rewarded"
const REWARD_ITEMS := ["trail_cache_key", "cabin_map_partial"]
const REWARD_FLAGS := ["north_trail_open", "cabin_route_known"]
const REWARD_PERSON := "amelia_bennett"
const REWARD_AFFINITY := 5

## W04: the "Clear the trunk" prompt (the tool route at the fallen trunk) is built at the lane's north end, right where the carved mark
## is read, and nearest-wins would hide the mark. It stands further down the lane instead (still next to the trunk, on walkable ground).
const TRUNK_UNLOCK_ID := "unlock_W04_W02_trunk"
const TRUNK_UNLOCK_POS := Vector2(620, 396)

## Where each carving is in its painted scene, and how far the glow round it reaches.
const CARVED := {"leaf": [Vector2(1577, 509), 30.0], "fence": [Vector2(568, 284), 74.0], "lens": [Vector2(992, 62), 44.0]}
const HOLLOW_CLOSED := preload("res://assets/environments/woodland/trail/hollow_closed.png")
const HOLLOW_OPEN := preload("res://assets/environments/woodland/trail/hollow_open.png")
## How wide the hollow is drawn, in picture pixels.
const HOLLOW_WIDE := 112.0
## The woods are painted darker than the piece.
const SHADE := Color(0.72, 0.74, 0.7)

var scene
## id -> the scene's interactable (the same Dictionary the scene holds); raw JSON entries by id.
var _entries := {}
var _raw := {}
var _timer := 0.0
var _active := false
var _seen_count := -1
var _solved_seen := false
var _opened_seen := false
var _dialogue_was_open := false


func _init(owner_scene = null) -> void:
	scene = owner_scene


func _ready() -> void:
	z_index = -9
	if scene == null:
		scene = get_parent()
	for raw in scene.data.get("interactables", []):
		var id := String(raw.get("id", ""))
		if SIGNS.has(id) or id == CACHE_ID:
			_raw[id] = raw
	for item in scene.interactables:
		if item.get("id", "") == TRUNK_UNLOCK_ID and scene.is_walkable(TRUNK_UNLOCK_POS):
			item["pos"] = TRUNK_UNLOCK_POS
		if _raw.has(item.get("id", "")):
			_entries[item.id] = item
			if item.id == CACHE_ID:
				item["action"] = CACHE_ACTION
	_tick()


## True while the marks and the cache are in the world: EV-MQ-005 is the active mission, or it is done.
static func is_on() -> bool:
	return MissionTracker.active_mission() == MISSION or SaveSystem.state.completed_missions.has(MISSION)


func _world() -> Dictionary:
	return SaveSystem.state.world_state


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.2:
		_timer = 0.0
		_tick()


func _process(_delta: float) -> void:
	_dialogue_was_open = scene.scene_dialogue.is_open


## Keeps the interactables in step with the mission and the flags.
func _tick() -> void:
	var on := is_on()
	if on != _active:
		_active = on
		queue_redraw()
	var world := _world()
	for id in _entries:
		var item: Dictionary = _entries[id]
		var index := _index_of(id)
		if on and index < 0:
			scene.interactables.append(item)
		elif not on and index >= 0:
			scene.interactables.remove_at(index)
		if SIGNS.has(id):
			var raw: Dictionary = _raw[id]
			var seen: bool = world.get(SEEN_FLAGS[SIGNS[id]], false) == true
			item["lines"] = raw.get("lines_again", raw.lines) if seen else raw.lines
	# The puzzle screen records the solve; keep the mission's flag in step with it.
	if on and _puzzle_solved() and world.get(FLAG_SOLVED, false) != true:
		world[FLAG_SOLVED] = true
		SaveSystem.save_game()
		MissionTracker.update()
	_update_cache_item()
	if world.get(FLAG_OPENED, false) == true and world.get(FLAG_REWARDED, false) != true:
		grant_reward()
	# The solved state can appear from the puzzle screen (flag set there): refresh the objective panel; redraw the cache when taken.
	var solved_now: bool = world.get(FLAG_SOLVED, false) == true
	if solved_now != _solved_seen:
		_solved_seen = solved_now
		if on:
			MissionTracker.update()
	var opened_now: bool = world.get(FLAG_OPENED, false) == true
	if opened_now != _opened_seen:
		_opened_seen = opened_now
		queue_redraw()
	var count := seen_count()
	if on and count != _seen_count:
		if _seen_count >= 0:
			MissionTracker.update()
		_seen_count = count
		queue_redraw()


func _index_of(id: String) -> int:
	for i in scene.interactables.size():
		if scene.interactables[i].get("id", "") == id:
			return i
	return -1


func seen_count() -> int:
	var n := 0
	for flag in SEEN_FLAGS.values():
		if _world().get(flag, false) == true:
			n += 1
	return n


func _puzzle_solved() -> bool:
	var puzzles = _world().get("puzzles", {})
	return typeof(puzzles) == TYPE_DICTIONARY and typeof(puzzles.get(PUZZLE_ID)) == TYPE_DICTIONARY and puzzles[PUZZLE_ID].get("solved", false) == true


func _update_cache_item() -> void:
	if not _entries.has(CACHE_ID):
		return
	var raw: Dictionary = _raw[CACHE_ID]
	var ready_to_take: bool = _world().get(FLAG_SOLVED, false) == true and _world().get(FLAG_OPENED, false) != true
	_entries[CACHE_ID]["label"] = String(raw.get("label_solved", "Take what is inside")) if ready_to_take else String(raw.get("label", "Hollow in the roots"))


# ---------------------------------------------------------------- the cache

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or not _active or scene.transitioning or scene.scripted:
		return
	if HudEvents.screen_open or scene.scene_dialogue.is_open or _dialogue_was_open:
		return
	if String(scene.nearby.get("id", "")) != CACHE_ID or _index_of(CACHE_ID) < 0:
		return
	get_viewport().set_input_as_handled()
	use_cache()


## The cache has been used: opens the puzzle, takes the contents, or says what it is. Returns what happened:
## "locked" (marks missing), "puzzle", "no_puzzle", "taken" or "again".
func use_cache() -> String:
	var raw: Dictionary = _raw.get(CACHE_ID, {})
	var world := _world()
	if world.get(FLAG_OPENED, false) == true:
		scene.scene_dialogue.say("Oliver", raw.get("lines_taken", []))
		return "again"
	if world.get(FLAG_SOLVED, false) != true and _puzzle_solved():
		world[FLAG_SOLVED] = true
	if world.get(FLAG_SOLVED, false) == true:
		# Flag first, then the dialogue and the reward.
		world[FLAG_OPENED] = true
		SaveSystem.save_game()
		scene.scene_dialogue.story_moment()
		scene.scene_dialogue.say("Oliver", raw.get("lines_solved", []) + raw.get("lines_take", []))
		grant_reward()
		MissionTracker.update()
		return "taken"
	if seen_count() < SEEN_FLAGS.size():
		scene.scene_dialogue.say("Oliver", raw.get("lines_locked", []))
		return "locked"
	if HudEvents.has_signal("puzzle_requested"):
		HudEvents.puzzle_requested.emit(PUZZLE_ID)
		return "puzzle"
	scene.scene_dialogue.say("Oliver", raw.get("lines_no_puzzle", []))
	return "no_puzzle"


## Grants the reward once, when the contents have been taken. trail_signs_rewarded is written first. True when granted now.
func grant_reward() -> bool:
	var world := _world()
	if world.get(FLAG_OPENED, false) != true or world.get(FLAG_REWARDED, false) == true:
		return false
	world[FLAG_REWARDED] = true
	var names: Array[String] = []
	for item_id in REWARD_ITEMS:
		SaveSystem.add_item(item_id)
		names.append(String(UiData.item(item_id).get("name", item_id)))
	for flag in REWARD_FLAGS:
		world[flag] = true
	SaveSystem.add_affinity(REWARD_PERSON, REWARD_AFFINITY)
	SaveSystem.save_game()
	HudEvents.notification_requested.emit("Added to your inventory: " + ", ".join(PackedStringArray(names)))
	HudEvents.notification_requested.emit("Map note: the cabin route is marked")
	MissionTracker.update()
	return true


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if not _active:
		return
	var world := _world()
	for id in _entries:
		var item: Dictionary = _entries[id]
		var pos: Vector2 = item.pos
		if SIGNS.has(id):
			var symbol: String = SIGNS[id]
			if world.get(SEEN_FLAGS[symbol], false) != true:
				# A faint pale glow on a carving not yet found, so it can be spotted from the path.
				for ring in 4:
					draw_circle(CARVED[symbol][0], CARVED[symbol][1] * (1.0 - ring * 0.2), Color(0.98, 0.9, 0.62, 0.07))
		else:
			_draw_art(HOLLOW_OPEN if world.get(FLAG_OPENED, false) == true else HOLLOW_CLOSED, pos, HOLLOW_WIDE)


func _draw_art(art: Texture2D, middle: Vector2, wide: float) -> void:
	var size := Vector2(wide, wide * art.get_height() / art.get_width())
	draw_texture_rect(art, Rect2(middle - size / 2.0, size), false, SHADE)
