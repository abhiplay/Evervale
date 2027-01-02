extends CanvasLayer
## The way into a saved game, from the title (Continue, Load Game) or from the pause menu: the picture goes black, a painting of the place he was in
## comes up with its name, the day and what he was about to do, and the place opens when all is read. It sits above the scenes, so it lives through the
## change from one to the other, and then goes. No class_name: loaded by path. A new story has its own way in (story_curtain.gd).

const Facts := preload("res://scripts/ui/pause_menu_facts.gd")
const Style := preload("res://scripts/ui/title_style.gd")
const Cast := preload("res://scripts/cast_pictures.gd")
const BACKDROPS := "res://data/dialogue_backdrops.json"
const MAP_PICTURE := "res://assets/map/town_map.webp"
const BLACK_SECONDS := 0.35
const SHOW_SECONDS := 0.4
## The card stays at least this long, so that it can be read and does not flash by.
const READ_SECONDS := 1.5
const OPEN_SECONDS := 0.6
## Frames the new place gets behind the card to settle its first pictures.
const SETTLE_FRAMES := 4

enum Part { DARKEN, READ, CHANGE, OPEN }

var _scene := ""
var _scene_id := ""
var _part := Part.DARKEN
var _time := 0.0
var _frames := 0
var _share := 0.0
var _cast: Node
var _black := ColorRect.new()
var _card := Control.new()
var _picture: TextureRect
var _bar := ColorRect.new()


func _init(scene: String) -> void:
	name = "LoadingScreen"
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_scene = scene
	_scene_id = str(SaveSystem.state.resume.get("id", "")) if str(SaveSystem.state.resume.get("scene", "")) == scene else ""


func _ready() -> void:
	# The old scene stands still from here on: nothing in it may touch the save that has just been loaded.
	get_tree().paused = true
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	ResourceLoader.load_threaded_request(_scene)
	_cast = Cast.ready_in(get_tree())
	_build_card()


## Keys and clicks do nothing until the place is open.
func _input(event: InputEvent) -> void:
	if _part != Part.OPEN and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()


func _build_card() -> void:
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.modulate.a = 0.0
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.clip_contents = true
	add_child(_card)
	_picture = TextureRect.new()
	_picture.texture = load(painting(_scene_id, SaveSystem.state))
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.add_child(_picture)
	# Dark at the foot, where the words are.
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color(0.02, 0.02, 0.03, 0.25), Color(0.02, 0.02, 0.03, 0.25), Color(0.02, 0.02, 0.03, 0.94)])
	var ramp := GradientTexture2D.new()
	ramp.gradient = gradient
	ramp.fill_from = Vector2(0, 0)
	ramp.fill_to = Vector2(0, 1)
	shade.texture = ramp
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.add_child(shade)
	var words := VBoxContainer.new()
	words.name = "Words"
	words.add_theme_constant_override("separation", 0)
	words.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	words.offset_left = 48
	words.offset_right = -48
	words.offset_bottom = -40
	_card.add_child(words)
	var texts := card_words(_scene_id, SaveSystem.state)
	Style.words(words, texts[0], 46, Style.GOLD_BRIGHT, 1).name = "Place"
	Style.words(words, texts[1], 24, Style.CREAM).name = "When"
	if texts[2] != "":
		Style.words(words, texts[2], 24, Style.CREAM_SOFT).name = "Next"
	# A thin gold line along the foot fills as the place is read.
	var rail := ColorRect.new()
	rail.color = Color(Style.GOLD_DIM, 0.35)
	rail.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	rail.offset_left = 48
	rail.offset_right = -48
	rail.offset_top = -28
	rail.offset_bottom = -25
	_card.add_child(rail)
	_bar.color = Style.GOLD
	_bar.anchor_bottom = 1.0
	_bar.anchor_right = 0.0
	rail.add_child(_bar)


## The place, the chapter and day, and what the story asks next ("" when it asks nothing).
static func card_words(scene_id: String, state: Dictionary) -> Array:
	var info := Facts.summary(state)
	var place := "On the road" if scene_id == "world_map" else Facts.place_name(scene_id, state)
	if scene_id.begins_with("woodland_"): # one part of the forest: by its name on the section map
		for section in Facts.json("res://data/section_maps.json").sections.values():
			for room in section.rooms:
				if room.scene == scene_id:
					place = room.name
	var step := MissionTracker.current_step()
	return [place, "%s  ·  Day %d" % [info.chapter, info.day], "Next: " + str(step.title) if str(step.get("title", "")) != "" else ""]


## The painting behind the card: the one conversations have in that place, else the picture of the place on the map.
static func painting(scene_id: String, state: Dictionary) -> String:
	if scene_id == "world_map":
		return MAP_PICTURE
	var data: Dictionary = Facts.json(BACKDROPS)
	var seen: Array = state.get("cutscenes_viewed", [])
	for entry in data.get("backdrops", []):
		if entry.get("scene", "") == scene_id and ResourceLoader.exists(str(entry.get("image", ""))) \
				and not (entry.has("after") and not seen.has(entry.after)) and not (entry.has("before") and seen.has(entry.before)):
			return entry.image
	return Facts.picture_of_place(str(state.get("current_location", "home")))[0]


func _process(delta: float) -> void:
	_time += minf(delta, 0.05) # a slow frame must not swallow a fade
	_picture.pivot_offset = _picture.size / 2.0
	_picture.scale += Vector2.ONE * minf(delta, 0.05) * 0.008
	match _part:
		Part.DARKEN:
			_black.color.a = smoothstep(0.0, BLACK_SECONDS, _time)
			if _time >= BLACK_SECONDS:
				_next(Part.READ)
		Part.READ:
			_card.modulate.a = smoothstep(0.0, SHOW_SECONDS, _time)
			var progress := [0.0]
			var status := ResourceLoader.load_threaded_get_status(_scene, progress)
			var read: float = 1.0 if status == ResourceLoader.THREAD_LOAD_LOADED else float(progress[0])
			_share = move_toward(_share, (read + _cast.share()) / 2.0, delta / READ_SECONDS)
			_bar.anchor_right = _share
			if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS and _cast.share() >= 1.0 and _time >= READ_SECONDS and _share >= 1.0:
				_next(Part.CHANGE)
				if status == ResourceLoader.THREAD_LOAD_LOADED:
					get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(_scene))
				else:
					get_tree().change_scene_to_file(_scene)
		Part.CHANGE:
			_frames += 1 if get_tree().current_scene != null else 0
			if _frames >= SETTLE_FRAMES:
				_black.visible = false
				_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
				get_tree().paused = false
				_next(Part.OPEN)
		Part.OPEN:
			_card.modulate.a = 1.0 - smoothstep(0.0, OPEN_SECONDS, _time)
			if _time >= OPEN_SECONDS:
				queue_free()


func _next(part: Part) -> void:
	_part = part
	_time = 0.0
