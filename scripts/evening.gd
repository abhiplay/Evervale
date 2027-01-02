extends Node
## Night over a scene while the story asks Oliver to go home and rest (no class_name; load it by path). exterior_home.gd, the base of every
## walkable scene, adds one to each, and so does the world map. It falls as soon as he is asked, wherever he is, and is over once he has slept.
## A side quest can also make it night in one place (side_quests.gd, night_in).
## The tint is "NightTint", the name DialogueStage and Music look for. A scene that has its own night (lantern evening, the ending) keeps that.

const NAME := "Evening"
const OUTDOORS := Color(0.5, 0.5, 0.8)
const INDOORS := Color(0.74, 0.67, 0.84)
const FALLS := 3.0
const INSIDE := ["bedroom_upstairs", "home_floor1", "bookstore", "cafe", "emporium", "florist", "hale_cabin_interior", "cave_interior", "temple_interior", "silas_study"]
## The lamps and lit windows painted in the pictures at home: x, y and how far their light reaches. In the dark they glow.
const LAMPS := {
	"exterior_home": [[672, 280, 110], [820, 280, 110], [672, 446, 80], [818, 446, 80], [643, 745, 120], [865, 745, 120], [643, 842, 90], [865, 842, 90],
		[250, 408, 80], [1044, 126, 130], [1026, 274, 150], [1318, 384, 110]],
	"home_floor1": [[553, 97, 150], [893, 97, 150], [991, 235, 150], [296, 360, 150], [238, 780, 190]],
	"bedroom_upstairs": [[525, 305, 210], [907, 305, 210]],
	"campground": [[828, 452, 260], [774, 100, 70], [888, 117, 70], [998, 103, 70], [486, 196, 130]],
	"town_hall": [[252, 375, 140], [1277, 378, 140], [683, 240, 50], [916, 240, 50],
		[363, 163, 60], [464, 163, 60], [565, 163, 60], [1035, 163, 60], [1139, 163, 60], [1239, 163, 60],
		[363, 287, 60], [464, 287, 60], [565, 287, 60], [1035, 287, 60], [1139, 287, 60], [1239, 287, 60]],
}
## The panes that show the garden in daylight: at night they are dark.
const PANES := {
	"home_floor1": [Rect2(650, 58, 150, 74)],
	"bedroom_upstairs": [Rect2(550, 110, 354, 78)],
}
const PANE := Color(0.05, 0.07, 0.2, 0.78)

var _host: Node2D
var _tint: CanvasModulate
var _lights: Node2D
var _wait := 0.0
var _forced := false
## He has slept here: it is day from now on, though the missions only hear of it when Amelia has said good morning.
var _slept := false


func _init(host: Node2D = null) -> void:
	_host = host
	name = NAME


## Whether the objective now is to go home and sleep: the neighbours are met (first_evening.gd), the garden plot is watered and Amelia's plan waits for the morning, the hooded woman has run from the shed (shed_stranger.gd), or the beds in the lane need a night.
static func is_night() -> bool:
	if load("res://scripts/lantern_evening.gd").is_on():
		return false # that evening has its own light
	if load("res://scripts/first_evening.gd").is_on():
		return true
	if load("res://scripts/shed_stranger.gd").is_night():
		return true
	var world: Dictionary = SaveSystem.state.world_state
	if MissionTracker.active_mission() == "EV-MQ-002" and world.get("garden_plot_watered", false) == true and world.get("garden_quest_given", false) != true:
		return true
	return MissionTracker.active_side().has("S02") and world.has("plot_watered_day") and world.get("plot_seen", false) != true \
			and int(SaveSystem.state.day) <= int(world.plot_watered_day)


func _ready() -> void:
	_look(true)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.3
		_look(false)


## The night of a sleep, asked for or not: on while the two of them are in bed, then morning.
func force(on: bool) -> void:
	_forced = on
	_slept = not on
	_look(true)


func _look(at_once: bool) -> void:
	var on: bool = _forced or ((is_night() or load("res://scripts/side_quests.gd").night_in(str(_host.get("SCENE_ID")))) and not _slept)
	if on and _tint == null and not _host.has_node("NightTint"):
		_fall(0.0 if at_once else FALLS)
	elif not on and _tint != null:
		for node in [_tint, _lights]:
			node.name = "Over"
			node.queue_free()
		_tint = null
		_lights = null


func _fall(seconds: float) -> void:
	var id := str(_host.get("SCENE_ID")) if _host.get("SCENE_ID") != null else ""
	var night: Color = INDOORS if id in INSIDE or id.begins_with("library") else OUTDOORS
	_tint = CanvasModulate.new()
	_tint.name = "NightTint"
	_host.add_child(_tint)
	_lights = Node2D.new()
	_lights.name = "NightLights"
	_host.add_child(_lights)
	for pane in PANES.get(id, []):
		var dark := ColorRect.new()
		dark.color = PANE
		dark.position = pane.position
		dark.size = pane.size
		dark.z_index = -5 # over the picture, under everyone in the room
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lights.add_child(dark)
	var glow := _glow()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for lamp in LAMPS.get(id, []):
		var light := Sprite2D.new()
		light.texture = glow
		light.position = Vector2(lamp[0], lamp[1])
		light.scale = Vector2.ONE * lamp[2] * 2.0 / glow.width
		light.material = add
		light.z_index = 40
		_lights.add_child(light)
	if seconds <= 0.0:
		_tint.color = night
		return
	_lights.modulate.a = 0.0
	var dusk := create_tween().set_parallel(true)
	dusk.tween_property(_tint, "color", night, seconds)
	dusk.tween_property(_lights, "modulate:a", 1.0, seconds)


static func _glow() -> GradientTexture2D:
	var light := GradientTexture2D.new()
	light.gradient = Gradient.new()
	light.gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.5, 1.0])
	light.gradient.colors = PackedColorArray([Color(1.0, 0.82, 0.5, 0.62), Color(1.0, 0.7, 0.35, 0.36), Color(0.8, 0.45, 0.18, 0.12), Color(0.5, 0.25, 0.05, 0.0)])
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.width = 160
	light.height = 160
	return light
