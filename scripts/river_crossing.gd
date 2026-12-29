extends Node2D
## Across the River (EV-MQ-009, docs/FULL_GAME_BUILD_PLAN.md section 6). A phase node of the Woodland scenes W07, W08, W12 and W13,
## attached by the "scripts" key of their data (no class_name; load it by path).
##
## The old bridge in W12 has lost its middle planks while the mission is on: a blocker made here (never written to W12.json) and a
## gap drawn over the picture. The rod from W13, or the rope from W07 with the stone from W08, mends it. Then the voice across the
## water, the three river stones (EV-PZ-004) and the cache under the bank.
## The broken bridge, the loose planks and the stones are pictures laid over the scene's own (tools/cut_props.gd); the hole under the
## bank is drawn here (placeholder art).

const Puzzle = preload("res://scripts/puzzle.gd")
const UiData = preload("res://scripts/ui/ui_data.gd")
const WaterFlow = preload("res://scripts/water_flow.gd")

const MISSION := "EV-MQ-009"
const PUZZLE_STONES := "EV-PZ-004"
const FIXED := "creek_bridge_fixed"
const VOICE := "river_voice_heard"
const CACHE := "river_cache_opened"
const CLUE := "EV-CL-007"

## Things to pick up: the scene, where Oliver stands, where the ring is drawn, the flag, the item and what he says.
## "late" things can still be taken after the mission; the others only while the bridge is broken.
const PICKUPS := {
	"W07_rope": {"in": "W07", "pos": Vector2(530, 672), "ring": Vector2(585, 395), "label": "Rope on the well", "flag": "river_rope_taken", "item": "rope",
		"lines": ["Nobody has drawn water here in years, but the rope is still sound. I will cut a good length."]},
	"W08_stone": {"in": "W08", "pos": Vector2(966, 484), "ring": Vector2(993, 462), "label": "Flat stone", "flag": "river_stone_taken", "item": "stone",
		"lines": ["A flat stone by the old signpost. It is heavier than it looks. That will do."]},
	"W13_crate": {"in": "W13", "pos": Vector2(960, 440), "ring": Vector2(980, 368), "label": "Fishing crate", "flag": "river_rod_taken", "item": "fishing_rod",
		"lines": ["There is an old rod under the nets, with a strong hook on it. We will bring it back."]},
	"W13_boat": {"in": "W13", "pos": Vector2(1012, 612), "ring": Vector2(1110, 640), "label": "Rowing boat", "flag": "river_tool_taken", "item": "miners_tool", "late": true,
		"lines": ["A miner's pick, under the seat of the boat. That would shift rocks."]},
}

const BRIDGE_ID := "W12_bridge"
const STONES_ID := "W12_stones"
const CACHE_ID := "W12_cache"
const STONES_POS := Vector2(848, 672)
const CACHE_POS := Vector2(818, 788)
const STONES_REACH := 90.0
## The missing planks, and the way down to the south path that starts from them.
const GAP := Rect2(738, 372, 194, 176)
const BLOCKER_ID := "W12_bridge_gap"
const NOTICE_GAP := "The middle planks are gone."
const NOTICE_CACHE := "Added: locket, drawing, list"
const NOTICE_ITEM := "Added: "

const LABEL_MEND := "Mend the bridge"
const LABEL_BRIDGE := "Old plank bridge"
const LABEL_STONES := "Carved river stones"
const LABEL_CACHE := "Under the bank"

## Each beat: [speaker, line, line...] parts, one after another.
const BEATS := {
	"broken": [["Oliver", "The middle planks are gone, washed down into the reeds. The old iron rings are still in the posts.",
		"A long hook might reach those planks. Or a rope through the rings, and something heavy to hold it."]],
	"need_stone": [["Oliver", "The rope will go through the old rings. Now something heavy to hold it down, like a flat stone."]],
	"need_rope": [["Oliver", "The stone is heavy enough. Now a rope to run through the old rings. A well might still have one."]],
	"mend_rod": [["Oliver", "The planks drifted against the reeds. I hook them back, one at a time."]],
	"mend_rope": [["Oliver", "Rope through the old rings, the stone to weigh it: it will hold."]],
	"voice": [["A familiar voice", "Oliver... over here."],
		["Amelia", "Did you hear that? Someone on the far bank."],
		["Oliver", "There's no one there. Just the river."]],
	"stones_early": [["Oliver", "Three stones, each cut with a mark. The bridge first. Silas asked Arthur to meet him there."]],
	"stones": [["Oliver", "Three stones, each cut with a mark: a crescent moon, a leaf, a wave. The fourth photograph's back has a pencilled line."],
		["Amelia", "Moon, leaf, wave. Just as it says on the back of the photograph."]],
	"stones_done": [["Oliver", "The stones have settled. They will not move again."]],
	"cache": [["Oliver", "Something is wrapped in oilcloth, pushed far back under the bank."],
		["Amelia", "A locket. Oliver, it looks like the one the girl is holding."]],
	"cache_done": [["Oliver", "Only wet stone now. Whatever was kept here, we have it."]],
}

const RING := Color(0.95, 0.88, 0.65, 0.5)
const BROKEN_BRIDGE := preload("res://assets/environments/woodland/props/broken_bridge.png")
## Held here for good: a picture that is let go after _draw() shows as a white box.
const PROPS := {
	"loose_plank_1": preload("res://assets/environments/woodland/props/loose_plank_1.png"),
	"loose_plank_2": preload("res://assets/environments/woodland/props/loose_plank_2.png"),
	"loose_plank_3": preload("res://assets/environments/woodland/props/loose_plank_3.png"),
	"river_stone_moon": preload("res://assets/environments/woodland/props/river_stone_moon.png"),
	"river_stone_leaf": preload("res://assets/environments/woodland/props/river_stone_leaf.png"),
	"river_stone_wave": preload("res://assets/environments/woodland/props/river_stone_wave.png"),
}
## Where the broken bridge's picture lies over the scene's, and the water in it: in that picture's own pixels, as in data/water_areas.json.
const BROKEN_AT := Vector2(708, 368)
const BROKEN_WATER := {
	"wet": [[[62, 8], [196, 8], [200, 60], [212, 120], [224, 160], [244, 172], [30, 172], [40, 120], [52, 60]]],
	"dry": [[[36, 158], [198, 158], [198, 176], [36, 176]]],
	"flow": [[80, 20, 14, 40], [120, 60, 16, 42], [150, 110, 14, 44], [200, 160, 10, 56]],
}
## [picture, middle, turn in degrees, length] of the planks lying in the reeds downstream.
const PLANKS := [["loose_plank_1", Vector2(1002, 630), 14.0, 84.0], ["loose_plank_2", Vector2(1032, 660), -8.0, 92.0], ["loose_plank_3", Vector2(1000, 688), 22.0, 70.0]]
## [mark, middle, size] of the three stones.
const STONES := [["moon", Vector2(884, 634), 1.0], ["leaf", Vector2(884, 688), 1.08], ["wave", Vector2(930, 662), 1.04]]
const CACHE_ART := Vector2(868, 796)

var scene
var _timer := 0.0
var _drawn := ""
var _rings: Array = []
var _solved_seen := false
var _broken: Sprite2D


func _init(owner_scene = null) -> void:
	scene = owner_scene


func _ready() -> void:
	z_index = -9
	if scene == null:
		scene = get_parent()
	if scene.woodland_id == "W12":
		_make_broken_bridge()
	_heal()
	_tick()


## Every line, label and notice the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	var out: Array = [NOTICE_GAP, NOTICE_CACHE, NOTICE_ITEM, LABEL_MEND, LABEL_BRIDGE, LABEL_STONES, LABEL_CACHE]
	for id in PICKUPS:
		out.append(PICKUPS[id].label)
		out.append_array(PICKUPS[id].lines)
	for beat in BEATS:
		for part in BEATS[beat]:
			out.append_array(part)
	return out


# ---------------------------------------------------------------- state

static func _flag(id: String) -> bool:
	return SaveSystem.state.world_state.get(id, false) == true


static func _has(item_id: String) -> bool:
	return int(SaveSystem.state.inventory.get(item_id, 0)) > 0


static func is_active() -> bool:
	return MissionTracker.active_mission() == MISSION


static func is_started() -> bool:
	return is_active() or SaveSystem.state.completed_missions.has(MISSION)


## The bridge is only ever broken while the mission is on.
static func is_broken() -> bool:
	return is_active() and not _flag(FIXED)


static func can_mend() -> bool:
	return _has("fishing_rod") or (_has("rope") and _has("stone"))


func _can_take(id: String) -> bool:
	var pickup: Dictionary = PICKUPS[id]
	if pickup.in != scene.woodland_id or _flag(pickup.flag):
		return false
	return is_started() if pickup.get("late", false) else is_broken()


# ---------------------------------------------------------------- frame

func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.15:
		_timer = 0.0
		_tick()


## The scene rebuilds its list of interactables, so everything is looked up by id each time.
func _tick() -> void:
	_rings.clear()
	for id in PICKUPS:
		if PICKUPS[id].in == scene.woodland_id:
			_update_pickup(id)
	if scene.woodland_id == "W12":
		_update_river()
	var now := "%s %s %s" % [_rings, is_broken(), Puzzle.solved(PUZZLE_STONES)]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _update_pickup(id: String) -> void:
	var pickup: Dictionary = PICKUPS[id]
	var wanted := _can_take(id)
	if wanted:
		_rings.append(pickup.ring)
	if id == "W13_crate":
		# The crate is in the scene's own data: it only changes what it does.
		scene._item_by_id(id)["action"] = "river:W13_crate" if wanted else "talk:W13_crate"
	else:
		_place(id, wanted, pickup.pos, pickup.label)


## Adds, updates or removes one of this node's own interactables.
func _place(id: String, wanted: bool, pos: Vector2, label: String) -> void:
	var item: Dictionary = scene._item_by_id(id)
	if not wanted:
		scene.interactables.erase(item)
	elif item.is_empty():
		scene.interactables.append({"id": id, "pos": pos, "label": label, "action": "river:" + id})
	else:
		item["label"] = label


func _update_river() -> void:
	var broken := is_broken()
	_update_blocker(broken)
	var bridge: Dictionary = scene._item_by_id(BRIDGE_ID)
	bridge["action"] = "river:" + BRIDGE_ID if broken else "talk:" + BRIDGE_ID
	bridge["label"] = LABEL_MEND if broken and can_mend() else LABEL_BRIDGE
	# The spot in the data lies in the gap: while it is open the bridge is reached from whichever edge Oliver is at.
	bridge["pos"] = _edge_of_gap(scene.player.position) if broken else scene._vec(_bridge_data().pos)
	if broken:
		_rings.append(GAP.get_center() + Vector2(0, -36))
	# The puzzle screen records a solve by itself; the mission follows it here.
	var solved: bool = Puzzle.solved(PUZZLE_STONES)
	if solved and not _solved_seen:
		_progress()
	_solved_seen = solved
	_place(STONES_ID, is_started(), STONES_POS, LABEL_STONES)
	_place(CACHE_ID, is_started() and solved, CACHE_POS, LABEL_CACHE)
	if is_active() and _flag(FIXED):
		if not solved:
			_rings.append(STONES[1][1] + Vector2(12, -26))
		elif not _flag(CACHE):
			_rings.append(CACHE_ART)
		if not _flag(VOICE) and _free() and (GAP.has_point(scene.player.position) or scene.player.position.distance_to(STONES_POS) <= STONES_REACH):
			_hear_voice()


func _bridge_data() -> Dictionary:
	for raw in scene.data.interactables:
		if raw.id == BRIDGE_ID:
			return raw
	return {}


## The ground just outside the gap on the side where he stands: the deck to the west or east, or the path to the south.
static func _edge_of_gap(from: Vector2) -> Vector2:
	if from.y > 520.0:
		return Vector2(clampf(from.x, 775.0, 865.0), GAP.end.y + 6.0)
	return Vector2(GAP.position.x - 6.0 if from.x < GAP.get_center().x else GAP.end.x + 6.0, clampf(from.y, 398.0, 464.0))


func _update_blocker(broken: bool) -> void:
	var there: bool = scene.blockers.any(func(b): return b.id == BLOCKER_ID)
	if there == broken:
		return
	if broken:
		scene.blockers.append({"id": BLOCKER_ID, "exit": "", "requires": FIXED, "message": NOTICE_GAP, "art": {},
			"polygon": PackedVector2Array([GAP.position, Vector2(GAP.end.x, GAP.position.y), GAP.end, Vector2(GAP.position.x, GAP.end.y)])})
	else:
		scene.blockers = scene.blockers.filter(func(b): return b.id != BLOCKER_ID)
	scene.refresh_routes()


# ---------------------------------------------------------------- what is done

## Returns what happened, or "" for an action that is not the river's.
func act(action: String) -> String:
	if not action.begins_with("river:"):
		return ""
	var id := action.trim_prefix("river:")
	if PICKUPS.has(id):
		return _take(id)
	match id:
		BRIDGE_ID: return _use_bridge()
		STONES_ID: return _use_stones()
		CACHE_ID: return _use_cache()
	return ""


func _take(id: String) -> String:
	if not _can_take(id):
		return "nothing"
	_grant(PICKUPS[id].flag, [PICKUPS[id].item])
	_say([["Oliver"] + PICKUPS[id].lines])
	return "taken"


func _use_bridge() -> String:
	if not is_broken():
		return "whole"
	if not can_mend():
		_say(BEATS["need_stone" if _has("rope") else "need_rope" if _has("stone") else "broken"])
		return "broken"
	var beat := "mend_rod" if _has("fishing_rod") else "mend_rope"
	_grant(FIXED, [])
	_say(BEATS[beat])
	return beat


func _use_stones() -> String:
	if Puzzle.solved(PUZZLE_STONES):
		_say(BEATS.stones_done)
		return "done"
	if not _flag(FIXED):
		_say(BEATS.stones_early)
		return "early"
	if not _flag(VOICE):
		_hear_voice()
		return "voice"
	if not _flag("river_stones_seen"):
		_grant("river_stones_seen", [])
		_show_stones()
		return "first"
	HudEvents.puzzle_requested.emit(PUZZLE_STONES)
	return "puzzle"


## The first time they talk about the marks, and then the puzzle opens.
func _show_stones() -> void:
	await _say(BEATS.stones)
	HudEvents.puzzle_requested.emit(PUZZLE_STONES)


func _use_cache() -> String:
	if _flag(CACHE):
		_say(BEATS.cache_done)
		return "done"
	_grant(CACHE, ["locket", "child_drawing", "specimen_list"], CLUE)
	_say(BEATS.cache)
	return "opened"


func _hear_voice() -> void:
	_grant(VOICE, [])
	_say(BEATS.voice)


## Sets a flag together with the items and the clue that come with it. The flag and the items are written to the save as one; the
## clue has its own record, and _heal() adds whatever a save is missing.
func _grant(flag: String, items: Array, clue_id: String = "") -> void:
	SaveSystem.state.world_state[flag] = true
	var added := items.filter(func(id): return not _has(id))
	for id in added:
		SaveSystem.add_item(id)
	SaveSystem.save_game()
	if clue_id != "":
		SaveSystem.add_clue(clue_id)
	# A notice replaces the one before it, so several things share one.
	if added.size() == 1:
		HudEvents.notification_requested.emit(NOTICE_ITEM + String(UiData.item(added[0]).get("name", added[0])))
	elif added.size() > 1:
		HudEvents.notification_requested.emit(NOTICE_CACHE)
	_progress()


## Gives again what a save made in the middle of a grant lacks. Nothing here is ever used up.
func _heal() -> void:
	for id in PICKUPS:
		if _flag(PICKUPS[id].flag) and not _has(PICKUPS[id].item):
			_grant(PICKUPS[id].flag, [PICKUPS[id].item])
	var kept := ["locket", "child_drawing", "specimen_list"]
	if _flag(CACHE) and not (kept.all(_has) and SaveSystem.state.collected_clues.has(CLUE)):
		_grant(CACHE, kept, CLUE)


func _progress() -> void:
	SaveSystem.save_game()
	MissionTracker.update()
	_tick.call_deferred()


## Speaker after speaker. The scene is scripted meanwhile, so nothing else can start talking over it.
func _say(parts: Array) -> void:
	scene.scripted = true
	scene.scene_dialogue.conversation(parts)
	for part in parts:
		await scene.scene_dialogue.say(part[0], part.slice(1))
	scene.scripted = false


func _free() -> bool:
	return not (scene.scripted or scene.transitioning or scene.scene_dialogue.is_open or HudEvents.screen_open)


# ---------------------------------------------------------------- drawing (placeholders, over the picture and under Oliver)

func _draw() -> void:
	if scene.woodland_id == "W12":
		_broken.visible = is_broken()
		if is_broken():
			for plank in PLANKS:
				_lay(plank[0], plank[1], plank[3], deg_to_rad(plank[2]))
		if is_started():
			_draw_stones()
		if is_started() and Puzzle.solved(PUZZLE_STONES):
			_draw_cache()
	for centre in _rings:
		draw_arc(centre, 26.0, 0.0, TAU, 40, RING, 2.0, true)


## The deck with its middle planks gone, over the whole bridge of the picture. The stream in the hole runs like the rest of it.
func _make_broken_bridge() -> void:
	_broken = Sprite2D.new()
	_broken.name = "BrokenBridge"
	_broken.texture = BROKEN_BRIDGE
	_broken.centered = false
	_broken.position = BROKEN_AT
	_broken.show_behind_parent = true
	var water: Polygon2D = WaterFlow.new()
	water.setup(_broken.texture, BROKEN_WATER)
	water.name = "GapWater"
	_broken.add_child(water)
	add_child(_broken)


## One of the cut-out things, `width` wide, with its shadow.
func _lay(picture: String, middle: Vector2, width: float, turn := 0.0) -> void:
	var texture: Texture2D = PROPS[picture]
	var size := Vector2(width, width * texture.get_height() / texture.get_width())
	for look in [[Vector2(2, 5), Color(0, 0, 0, 0.4)], [Vector2.ZERO, Color.WHITE]]:
		draw_set_transform(middle + look[0], turn)
		draw_texture_rect(texture, Rect2(-size / 2.0, size), false, look[1])
	draw_set_transform(Vector2.ZERO)


## Three flat stones by the water, each with its mark cut in it.
func _draw_stones() -> void:
	for stone in STONES:
		_lay("river_stone_" + stone[0], stone[1], 58.0 * stone[2])


## The dark gap that opens at the foot of the boulder.
func _draw_cache() -> void:
	for i in 5:
		var hole := PackedVector2Array()
		var grow := 1.0 - i * 0.13
		for k in 24:
			var out := Vector2.from_angle(TAU * k / 24.0)
			hole.append(CACHE_ART + Vector2(0, i * 1.2) + Vector2(out.x * 25.0, out.y * (15.0 if out.y < 0.0 else 9.0)) * grow)
		draw_colored_polygon(hole, Color(0.05, 0.035, 0.02, 0.38))
