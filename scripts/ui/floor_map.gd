class_name FloorMap
extends Control
## The section map, opened from the Map button: the places of the part of town Oliver is in, as rooms on a plan. The doors and paths
## between them are green when he can go through and red when they are blocked, and a pin is over the place he is in. Closes with
## the Map button again, its Close button or Escape. While it is open, the game takes no movement. The plan and its state come from SectionMap (data/section_maps.json).

const BACKDROP := Color(0.03, 0.022, 0.018, 0.93)
const NAME_SIZE := 13
const LEGEND_Y := 34.0

var _section: Dictionary = {}
var _time := 0.0
var _close: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_close = _button("close", "Close")
	_close.pressed.connect(close)


func _button(node_name: String, text: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size = Vector2(116, 30)
	button.add_theme_font_override("font", UiKit.bold_font())
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", SectionMap.GOLD)
	button.add_theme_color_override("font_hover_color", UiKit.GOLD_LIT)
	for state in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.2, 0.13, 0.08) if state == "normal" else Color(0.33, 0.21, 0.11)
		box.border_color = SectionMap.EDGE if state == "normal" else SectionMap.GOLD
		box.set_border_width_all(2)
		box.set_corner_radius_all(6)
		button.add_theme_stylebox_override(state, box)
	add_child(button)
	return button


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


## Opens a section's map (SectionMap.for_scene), which knows the place he is in.
func show_section(section: Dictionary) -> void:
	_section = section
	# Covers the whole screen: a CanvasLayer is not a Control, so the size is set rather than left to the anchors.
	position = Vector2.ZERO
	size = get_viewport_rect().size
	_close.position = Vector2(size.x - _close.size.x - 16, 14)
	visible = true
	HudEvents.screen_open = true
	queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	HudEvents.screen_open = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	if _section.is_empty():
		return
	var font := UiKit.bold_font()
	var title: String = _section.name
	var half := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x / 2.0
	var middle := size.x / 2.0
	draw_string(font, Vector2(middle - half, 40), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, SectionMap.GOLD)
	for side in [-1.0, 1.0]:
		# A thin rule with a small diamond on each side of the name.
		var from := Vector2(middle + side * (half + 16.0), 31)
		draw_line(from, from + Vector2(side * 86.0, 0), SectionMap.EDGE, 1.5)
		draw_colored_polygon(PackedVector2Array([from + Vector2(-5, 0), from + Vector2(0, -5), from + Vector2(5, 0), from + Vector2(0, 5)]), SectionMap.GOLD)
	SectionMap.paint(self, _section, Rect2(16, 54, size.x - 32, size.y - 54 - LEGEND_Y - 6), NAME_SIZE, _time)
	_draw_legend()


func _draw_legend() -> void:
	var entries := ["Open", "Blocked", "You are here"]
	if _section.get("discover", false):
		entries.append("Not found yet")
	var font := UiKit.font()
	var wide := 0.0
	for entry in entries:
		wide += font.get_string_size(entry, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 58.0
	var at := Vector2((size.x - wide + 30.0) / 2.0, size.y - LEGEND_Y / 2.0 - 2.0)
	for entry in entries:
		match entry:
			"Open", "Blocked":
				SectionMap._paint_door(self, at, Vector2(20, 11), SectionMap.OPEN if entry == "Open" else SectionMap.BLOCKED, entry == "Open")
			"You are here":
				SectionMap._paint_pin(self, at + Vector2(2, 9), 0.62, 0.0)
			_:
				draw_rect(Rect2(at - Vector2(10, 7), Vector2(20, 14)), SectionMap.EDGE_FAINT, false, 1.5)
				draw_string(font, at + Vector2(-3, 5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(SectionMap.TEXT, 0.6))
		draw_string(font, at + Vector2(17, 5), entry, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, SectionMap.TEXT)
		at.x += font.get_string_size(entry, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 58.0
