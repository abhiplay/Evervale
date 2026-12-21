extends PanelContainer
## A value box with an arrow at each end that steps through `options` (a list of words): the reference's Difficulty and
## Resolution boxes. `index` is -1 when none of the options is the current one (the box then shows `shown`).

const S := preload("res://scripts/ui/title_style.gd")

signal changed(index: int)
var options: Array = []
var index := 0
var enabled := true
var _label: Label
var _prev: Button
var _next: Button
var shown := ""

func setup(items: Array, current: int, current_text := "") :
	options = items
	index = current
	shown = current_text
	add_theme_stylebox_override("panel", S.box(S.PANEL_DEEP, S.GOLD_DIM, 2, 8))
	custom_minimum_size = Vector2(150, 34)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 0)
	add_child(line)
	_prev = _arrow("tri_left", -1)
	line.add_child(_prev)
	_label = S.words(line, "", 21, S.CREAM)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.name = "value"
	_next = _arrow("tri_right", 1)
	line.add_child(_next)
	_refresh()
	return self

func _arrow(glyph_id: String, step: int) -> Button:
	var b := Button.new()
	b.name = "prev" if step < 0 else "next"
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(30, 30)
	var none := StyleBoxEmpty.new()
	for state in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, none)
	b.add_theme_stylebox_override("hover", S.box(Color(S.SELECT_FILL, 0.8), Color(0, 0, 0, 0), 0, 6))
	b.add_theme_stylebox_override("focus", S.box(Color(S.SELECT_FILL, 0.8), S.GOLD_BRIGHT, 2, 6))
	b.draw.connect(func():
		var col := S.GOLD_BRIGHT if not b.disabled else Color(S.GOLD_DIM, 0.5)
		S.glyph(b, glyph_id, b.size / 2.0, 14.0, col))
	b.pressed.connect(func(): step_by(step))
	return b

func step_by(delta: int) -> void:
	if options.is_empty() or not enabled:
		return
	choose(posmod(maxi(index, 0) + delta if index >= 0 else (0 if delta > 0 else options.size() - 1), options.size()))

func choose(i: int) -> void:
	index = clampi(i, 0, maxi(options.size() - 1, 0))
	shown = ""
	_refresh()
	changed.emit(index)

func set_enabled(on: bool) -> void:
	enabled = on
	_prev.disabled = not on
	_next.disabled = not on
	_label.add_theme_color_override("font_color", S.CREAM if on else Color(S.CREAM, 0.45))
	_prev.queue_redraw()
	_next.queue_redraw()

func _refresh() -> void:
	_label.text = shown if (index < 0 or index >= options.size()) else str(options[index])
