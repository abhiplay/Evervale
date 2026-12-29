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
## The carved glyphs are drawn in code (placeholder, no new image files): draw_symbol() is a local fallback.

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

const MARK_SIZE := 26.0
const MARK_LIGHT := Color(0.9, 0.78, 0.55, 0.92)
const MARK_SHADOW := Color(0.08, 0.05, 0.03, 0.6)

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
				# A faint pale halo on a mark not yet found, so it can be spotted from the path.
				draw_circle(pos, MARK_SIZE * 1.9, Color(0.95, 0.88, 0.65, 0.10))
			draw_symbol(self, symbol, pos, MARK_SIZE, MARK_LIGHT, MARK_SHADOW)
		else:
			_draw_cache(pos, world.get(FLAG_OPENED, false) == true)


func _draw_cache(pos: Vector2, opened: bool) -> void:
	# A hollow under the arch of two roots: a dark half-ellipse with root strokes curving over it.
	var hollow := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16.0
		hollow.append(pos + Vector2(cos(a) * 26.0, -sin(a) * 22.0 + 12.0))
	draw_colored_polygon(hollow, Color(0.04, 0.03, 0.02, 0.92))
	var root_dark := Color(0.2, 0.14, 0.08, 0.95)
	var root_light := Color(0.42, 0.31, 0.19, 0.9)
	for side in [-1.0, 1.0]:
		var arch := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			arch.append(pos + Vector2(side * (28.0 - 6.0 * t), 14.0 - 40.0 * t))
		draw_polyline(arch, root_dark, 7.0, true)
		draw_polyline(arch, root_light, 3.0, true)
	draw_polyline(PackedVector2Array([pos + Vector2(-34, 16), pos + Vector2(-20, 13)]), root_dark, 4.0, true)
	draw_polyline(PackedVector2Array([pos + Vector2(34, 16), pos + Vector2(20, 13)]), root_dark, 4.0, true)
	if not opened:
		# Closed: the same dark hollow, with a small plate set low inside it (dark showing above and around it).
		var plate := Rect2(pos + Vector2(-10, 0), Vector2(20, 11))
		draw_rect(plate, Color(0.42, 0.34, 0.24, 0.95))
		draw_rect(plate, Color(0.12, 0.09, 0.05, 0.9), false, 1.5)
		for dx in [-5.0, 0.0, 5.0]:
			draw_circle(pos + Vector2(dx, 5.5), 1.6, Color(0.1, 0.07, 0.04, 0.9))
	else:
		# Open and empty: the plate is swung aside, a little oilcloth left behind in the dark.
		draw_rect(Rect2(pos + Vector2(-26, -4), Vector2(8, 16)), Color(0.36, 0.29, 0.2, 0.9))
		draw_rect(Rect2(pos + Vector2(-6, 6), Vector2(14, 5)), Color(0.16, 0.12, 0.07, 0.8))


## A carved glyph (placeholder, drawn in code) on any CanvasItem: "leaf", "fence" or "lens", centred on `centre`, `size` being
## its half height. A dark offset stroke under a light one reads as a cut in bark.
static func draw_symbol(canvas: CanvasItem, symbol: String, centre: Vector2, size: float, light: Color, shadow: Color) -> void:
	for pass_index in 2:
		var shift := Vector2(1.5, 1.5) if pass_index == 0 else Vector2.ZERO
		var colour := shadow if pass_index == 0 else light
		var grow := maxf(size / 17.0, 1.0) * 0.85 + 0.15
		var width := (3.2 if pass_index == 0 else 2.0) * grow
		for line in _strokes(symbol, size):
			var points := PackedVector2Array()
			for p in line:
				points.append(centre + shift + p)
			canvas.draw_polyline(points, colour, width, true)


## The strokes of a symbol as polylines around the origin.
static func _strokes(symbol: String, s: float) -> Array:
	match symbol:
		"leaf":
			var right := PackedVector2Array()
			var left := PackedVector2Array()
			for i in range(0, 17):
				var t := PI * i / 16.0
				var y := -s * cos(t)
				var w := 0.55 * s * sin(t)
				right.append(Vector2(w, y))
				left.append(Vector2(-w, y))
			return [
				right, left,
				PackedVector2Array([Vector2(0, -s), Vector2(0, s * 1.25)]),
				PackedVector2Array([Vector2(0, -s * 0.1), Vector2(s * 0.4, -s * 0.5)]),
				PackedVector2Array([Vector2(0, s * 0.3), Vector2(-s * 0.4, -s * 0.1)]),
			]
		"fence":
			var strokes: Array = []
			for dx in [-0.7, 0.0, 0.7]:
				var x: float = dx * s
				strokes.append(PackedVector2Array([Vector2(x - s * 0.17, -s * 0.55), Vector2(x, -s * 0.9), Vector2(x + s * 0.17, -s * 0.55), Vector2(x + s * 0.17, s * 0.9), Vector2(x - s * 0.17, s * 0.9), Vector2(x - s * 0.17, -s * 0.55)]))
			strokes.append(PackedVector2Array([Vector2(-s * 1.0, s * 0.1), Vector2(s * 1.0, s * 0.1)]))
			return strokes
		"lens":
			var upper := PackedVector2Array()
			var lower := PackedVector2Array()
			for i in range(0, 17):
				var x := -s * 1.15 + s * 2.3 * i / 16.0
				var k := 1.0 - pow(x / (s * 1.15), 2.0)
				upper.append(Vector2(x, -0.6 * s * k))
				lower.append(Vector2(x, 0.6 * s * k))
			var ring := PackedVector2Array()
			for i in range(0, 13):
				var a := TAU * i / 12.0
				ring.append(Vector2(cos(a), sin(a)) * s * 0.28)
			return [upper, lower, ring]
	return []
