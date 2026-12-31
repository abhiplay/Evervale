class_name MiniMap
extends Control
## The small map at the top right while exploring: the section map (SectionMap) round the place Oliver is in, its ways green or red and a
## pin over him, with the place's name under it. A click or tap on it asks for the map, which opens the section map (MainHUD).
## Not there where there is no section, while someone talks, in a scripted scene, or under another screen. When Oliver walks under it
## or close to it, it fades and lets clicks through, so that it never hides him or the way he is going.

const MAP_SIZE := Vector2(120, 74)
const NAME_HEIGHT := 17.0
const EDGE := 4.0
## The doors' size on it, and the least size of the plan (SectionMap.paint_near).
const DOOR_SIZE := 7
const PLAN_SCALE := 0.35
## Within this many screen pixels of Oliver it fades to FADED, this much a second.
const NEAR := 110.0
const FADED := 0.18
const FADE_SPEED := 4.0
## How often the map looks whether something has opened, in seconds.
const REFRESH := 0.5

var talk_open := false
var _section: Dictionary = {}
var _scene_id := ""
var _wait := 0.0
var _hover := false
var _near := false
var _drawing: Control


func _ready() -> void:
	custom_minimum_size = Vector2(MAP_SIZE.x, MAP_SIZE.y + NAME_HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Open the map"
	visible = false
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	_drawing = Control.new()
	_drawing.position = Vector2(EDGE, EDGE)
	_drawing.size = MAP_SIZE - Vector2(EDGE, EDGE) * 2.0
	_drawing.clip_contents = true
	_drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawing.draw.connect(_draw_map)
	add_child(_drawing)


func _set_hover(on: bool) -> void:
	_hover = on
	queue_redraw()


## Called every frame by the HUD with the scene that is on.
func follow(scene: Node, delta: float) -> void:
	var id := SectionMap.id_of(scene)
	_wait -= delta
	if id != _scene_id or _wait <= 0.0:
		_wait = REFRESH
		_scene_id = id
		var now := SectionMap.for_scene(id)
		if now != _section:
			_section = now
			queue_redraw()
			_drawing.queue_redraw()
	visible = not _section.is_empty() and not talk_open and not HudEvents.screen_open \
			and scene.get("scripted") != true and scene.get("transitioning") != true
	_set_near(_covers(scene))
	modulate.a = move_toward(modulate.a, FADED if _near else 1.0, FADE_SPEED * delta)


## Whether Oliver, from his feet to his hair, is under the map or close to it.
func _covers(scene: Node) -> bool:
	var player = scene.get("player") if scene != null else null
	if not (player is Node2D) or not player.is_inside_tree():
		return false
	var feet: Vector2 = player.get_global_transform_with_canvas().origin
	var tall := PlayerCharacter.SCREEN_HEIGHT
	var body := Rect2(feet.x - tall * 0.2, feet.y - tall, tall * 0.4, tall)
	return get_global_rect().grow(NEAR).intersects(body)


func _set_near(on: bool) -> void:
	if on != _near:
		_near = on
		mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
		_set_hover(false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			HudEvents.screen_requested.emit("map")


func _here() -> Dictionary:
	return _section.rooms.filter(func(room): return room.id == _section.here)[0]


func _draw() -> void:
	if _section.is_empty():
		return
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.06, 0.04, 0.94)
	box.border_color = UiKit.GOLD_LIT if _hover else SectionMap.GOLD
	box.set_border_width_all(2)
	box.set_corner_radius_all(7)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 5
	draw_style_box(box, Rect2(Vector2.ZERO, custom_minimum_size))
	var font := UiKit.bold_font()
	var text: String = _here().name
	var letters := 11
	while letters > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > MAP_SIZE.x - 8.0:
		letters -= 1
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	draw_string(font, Vector2((MAP_SIZE.x - wide) / 2.0, MAP_SIZE.y + 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, UiKit.GOLD_LIT if _hover else UiKit.CREAM)


func _draw_map() -> void:
	if not _section.is_empty():
		SectionMap.paint_near(_drawing, _section, Rect2(Vector2.ZERO, _drawing.size), DOOR_SIZE, PLAN_SCALE)
