extends Control
## The symbol puzzle screen (EV-PZ-001 and any puzzle in data/puzzles.json): a row of slots, a row of symbol buttons, a Try
## button, Reset, a hint line and a text alternative. Pick a symbol and it goes into the next free slot; click a filled slot to
## clear it. Keyboard: 1/2/3 choose a symbol, Backspace clears the last, Enter tries (from a symbol or slot, not from Reset/Close/Text), R resets, Esc closes, T toggles the text alternative.
## A solved lock closes the screen. Opened by HudEvents.puzzle_requested (main_hud.gd); holds HudEvents.screen_open while shown.
## The symbols are drawn in code (placeholder art) by the static draw_symbol, which other scenes may reuse. Loaded by path.

signal solved(puzzle_id: String)
signal closed

const SIZE := Vector2(720, 512)
const PANEL_FILL := Color(0.165, 0.114, 0.082, 0.97)
const PANEL_EDGE := Color("#c9a25a")
const SLOT_FILL := Color(0.09, 0.06, 0.045, 0.9)
const SYMBOL_INK := Color("#e8c77a")
const SYMBOL_DIM := Color(0.5, 0.45, 0.35, 0.5)
const SLOT_SIZE := Vector2(110, 110)
const PUZZLE_PATH := "res://scripts/puzzle.gd"

var puzzle_id := ""
var _def: Dictionary = {}
var _puzzle
var _slots: Array = []
var _slot_buttons: Array = []
var _symbol_buttons: Array = []
var _symbol_captions: Array = []
var _title: Label
var _prompt: Label
var _feedback: Label
var _hint: Label
var _alt_panel: PanelContainer
var _alt_text: Label
var _try_button: Button
var _reset_button: Button
var _alt_button: Button
var _flash: ColorRect


## Draws a symbol (an id: "leaf", "fence" or "lens") inside rect on a CanvasItem, in its colour. Call it from a draw handler.
static func draw_symbol(canvas: CanvasItem, symbol_id: String, rect: Rect2, color: Color) -> void:
	var c := rect.get_center()
	var r := minf(rect.size.x, rect.size.y) * 0.5
	var w := maxf(2.0, r * 0.09)
	match symbol_id:
		"leaf":
			# A leaf outline: pointed at both ends, fatter in the middle, with a stem and a midrib.
			var top := c + Vector2(0.0, -r * 0.8)
			var bottom := c + Vector2(0.0, r * 0.7)
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			for i in 13:
				var t := float(i) / 12.0
				var y := lerpf(top.y, bottom.y, t)
				var half := sin(t * PI) * r * 0.52 * (1.0 - 0.25 * t)
				left.append(Vector2(c.x - half, y))
				right.append(Vector2(c.x + half, y))
			var outline := PackedVector2Array(left)
			right.reverse()
			outline.append_array(right)
			outline.append(left[0])
			canvas.draw_polyline(outline, color, w, true)
			canvas.draw_line(top, bottom + Vector2(0.0, r * 0.2), color, w, true)
			for k in [0.35, 0.55]:
				var yy := lerpf(top.y, bottom.y, k)
				var half2 := sin(k * PI) * r * 0.34
				canvas.draw_line(Vector2(c.x, yy), Vector2(c.x - half2, yy - r * 0.18), color, w * 0.7, true)
				canvas.draw_line(Vector2(c.x, yy), Vector2(c.x + half2, yy - r * 0.18), color, w * 0.7, true)
		"fence":
			# Three posts with pointed tops and two rails.
			var post_w := r * 0.3
			for i in 3:
				var x := c.x + (i - 1) * r * 0.62
				var top_y := c.y - r * 0.55
				var bottom_y := c.y + r * 0.7
				var pts := PackedVector2Array([
					Vector2(x - post_w / 2.0, bottom_y), Vector2(x - post_w / 2.0, top_y + post_w / 2.0),
					Vector2(x, top_y - post_w * 0.2), Vector2(x + post_w / 2.0, top_y + post_w / 2.0),
					Vector2(x + post_w / 2.0, bottom_y), Vector2(x - post_w / 2.0, bottom_y)])
				canvas.draw_polyline(pts, color, w, true)
			for ry in [-0.1, 0.35]:
				canvas.draw_line(Vector2(c.x - r * 0.85, c.y + r * ry), Vector2(c.x + r * 0.85, c.y + r * ry), color, w * 0.8, true)
		"lens":
			# An eye shape (a lens): two arcs meeting at points, with a ring in the middle.
			var upper := PackedVector2Array()
			var lower := PackedVector2Array()
			for i in 17:
				var t := float(i) / 16.0
				var x := lerpf(c.x - r * 0.9, c.x + r * 0.9, t)
				var bulge := sin(t * PI) * r * 0.5
				upper.append(Vector2(x, c.y - bulge))
				lower.append(Vector2(x, c.y + bulge))
			canvas.draw_polyline(upper, color, w, true)
			canvas.draw_polyline(lower, color, w, true)
			canvas.draw_arc(c, r * 0.24, 0.0, TAU, 24, color, w, true)
			canvas.draw_circle(c, r * 0.09, color)
		_:
			canvas.draw_rect(rect.grow(-r * 0.3), color, false, w)


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_puzzle = load(PUZZLE_PATH)
	_fit_to_viewport()
	get_viewport().size_changed.connect(_fit_to_viewport)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.fill(shade))
	var panel := Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -SIZE.x / 2.0
	panel.offset_top = -SIZE.y / 2.0
	panel.offset_right = SIZE.x / 2.0
	panel.offset_bottom = SIZE.y / 2.0
	add_child(panel)
	var edge := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_FILL
	style.border_color = PANEL_EDGE
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	edge.add_theme_stylebox_override("panel", style)
	panel.add_child(UiKit.fill(edge))
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(UiKit.fill(_flash))

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 24
	box.offset_right = -24
	box.offset_top = 16
	box.offset_bottom = -16
	panel.add_child(box)

	_title = UiKit.label(26, UiKit.GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_prompt = UiKit.label(16)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_prompt)

	var slot_row := HBoxContainer.new()
	slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slot_row.add_theme_constant_override("separation", 22)
	box.add_child(slot_row)
	var symbol_row := HBoxContainer.new()
	symbol_row.alignment = BoxContainer.ALIGNMENT_CENTER
	symbol_row.add_theme_constant_override("separation", 22)
	box.add_child(symbol_row)
	slot_row.name = "Slots"
	symbol_row.name = "Symbols"

	_feedback = UiKit.label(18, UiKit.GOLD_LIT)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_feedback)
	_hint = UiKit.label(15)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_hint)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)
	_try_button = _make_button("Try  (Enter)", buttons, _on_try)
	_reset_button = _make_button("Reset  (R)", buttons, _on_reset)
	_alt_button = _make_button("Text description  (T)", buttons, _toggle_alt)
	_make_button("Close  (Esc)", buttons, hide_puzzle)

	_alt_panel = PanelContainer.new()
	_alt_panel.visible = false
	_alt_text = UiKit.label(14)
	_alt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_alt_panel.custom_minimum_size = Vector2(0, 124) # room for five lines plus a margin, so the last line clears the border
	var alt_margin := MarginContainer.new()
	for side in ["left", "right"]:
		alt_margin.add_theme_constant_override("margin_" + side, 14)
	for side in ["top", "bottom"]:
		alt_margin.add_theme_constant_override("margin_" + side, 10)
	alt_margin.add_child(_alt_text)
	_alt_panel.add_child(alt_margin)
	box.add_child(_alt_panel)
	# Row nodes are filled when a puzzle is shown (the slot count and symbols come from the data).
	set_meta("slot_row", slot_row)
	set_meta("symbol_row", symbol_row)


func _make_button(text: String, parent: Node, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", UiKit.font())
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(handler)
	parent.add_child(button)
	return button


func _fit_to_viewport() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size


## Opens the lock for a puzzle id. Ignored for an unknown puzzle or while another screen holds the game's input.
func show_puzzle(id: String) -> void:
	if visible or HudEvents.screen_open:
		return
	if _puzzle == null:
		_puzzle = load(PUZZLE_PATH)
	_def = _puzzle.definition(id)
	if _def.is_empty():
		return
	puzzle_id = id
	_title.text = str(_def.get("title", id))
	_prompt.text = str(_def.get("prompt", ""))
	_build_rows()
	var saved: Array = _puzzle.arrangement(id)
	_slots = []
	for i in _def.answer.size():
		_slots.append(str(saved[i]) if i < saved.size() else "")
	_alt_panel.visible = false
	_feedback.text = ""
	_refresh()
	visible = true
	HudEvents.screen_open = true
	if not _symbol_buttons.is_empty():
		_symbol_buttons[0].grab_focus.call_deferred()


func hide_puzzle() -> void:
	if not visible:
		return
	visible = false
	HudEvents.screen_open = false
	closed.emit()


func _build_rows() -> void:
	var slot_row: Control = get_meta("slot_row")
	var symbol_row: Control = get_meta("symbol_row")
	for row in [slot_row, symbol_row]:
		for child in row.get_children():
			row.remove_child(child)
			child.queue_free()
	_slot_buttons = []
	_symbol_buttons = []
	_symbol_captions = []
	for i in _def.answer.size():
		var slot := Button.new()
		slot.name = "Slot%d" % (i + 1)
		slot.custom_minimum_size = SLOT_SIZE
		slot.pressed.connect(_on_slot.bind(i))
		slot.add_child(_make_canvas(i, true))
		var number := UiKit.label(15, UiKit.GOLD)
		number.text = str(i + 1)
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		number.position = Vector2(8, 4)
		slot.add_child(number)
		slot_row.add_child(slot)
		_slot_buttons.append(slot)
	var index := 0
	for symbol in _def.symbols:
		var button := Button.new()
		button.name = "Symbol_%s" % symbol
		button.custom_minimum_size = Vector2(90, 90)
		button.tooltip_text = "%s  (%d)" % [_def.get("names", {}).get(symbol, symbol), index + 1]
		button.pressed.connect(_choose.bind(str(symbol)))
		button.add_child(_make_canvas(index, false))
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		column.add_child(button)
		var caption := UiKit.label(15)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.set_meta("base_text", "%d %s" % [index + 1, _def.get("names", {}).get(symbol, symbol)])
		caption.text = caption.get_meta("base_text")
		column.add_child(caption)
		symbol_row.add_child(column)
		_symbol_buttons.append(button)
		_symbol_captions.append(caption)
		index += 1


## A control that draws the symbol of a slot (is_slot) or of a symbol button, over its parent button.
func _make_canvas(index: int, is_slot: bool) -> Control:
	var canvas := Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(func():
		var id := ""
		var colour := SYMBOL_INK
		if is_slot:
			id = _slots[index] if index < _slots.size() else ""
		else:
			id = str(_def.symbols[index])
			if _slots.has(id):
				colour = SYMBOL_DIM
		var rect := Rect2(Vector2.ZERO, canvas.size).grow(-14.0)
		if id != "":
			draw_symbol(canvas, id, rect, colour)
		elif is_slot:
			canvas.draw_rect(rect.grow(-20.0), Color(1, 1, 1, 0.12), false, 2.0))
	return canvas


func _redraw() -> void:
	# A placed symbol is dimmed and also says "placed" (not colour alone).
	for i in _symbol_captions.size():
		var placed: bool = _slots.has(str(_def.symbols[i]))
		_symbol_captions[i].text = str(_symbol_captions[i].get_meta("base_text")) + ("  (placed)" if placed else "")
	for button in _slot_buttons + _symbol_buttons:
		for child in button.get_children():
			child.queue_redraw()


func _refresh() -> void:
	var is_solved: bool = _puzzle.solved(puzzle_id)
	if is_solved:
		_slots = _puzzle.arrangement(puzzle_id)
		_feedback.text = "The marks are in place."
	_try_button.disabled = is_solved
	_reset_button.disabled = is_solved
	for button in _slot_buttons + _symbol_buttons:
		button.disabled = is_solved
	_hint.text = _puzzle.hint_text(puzzle_id)
	_redraw()


## Picks a symbol: it goes into the next free slot. A symbol already on the lock is left where it is.
func _choose(symbol: String) -> void:
	if not visible or _puzzle.solved(puzzle_id) or _slots.has(symbol):
		return
	var free := _slots.find("")
	if free < 0:
		return
	_slots[free] = symbol
	_feedback.text = ""
	_puzzle.set_arrangement(puzzle_id, _slots)
	_redraw()


func _on_slot(index: int) -> void:
	if not visible or _puzzle.solved(puzzle_id) or index >= _slots.size() or _slots[index] == "":
		return
	_slots[index] = ""
	_feedback.text = ""
	_puzzle.set_arrangement(puzzle_id, _slots)
	_redraw()


func _clear_last() -> void:
	for i in range(_slots.size() - 1, -1, -1):
		if _slots[i] != "":
			_on_slot(i)
			return


func _on_try() -> void:
	if not visible or _puzzle.solved(puzzle_id):
		return
	if _slots.has(""):
		_feedback.text = "Place all %d marks first." % _slots.size()
		return
	var result: Dictionary = _puzzle.attempt(puzzle_id, _slots)
	if result.ok:
		_pulse(Color(1.0, 0.95, 0.7, 0.35))
		HudEvents.notification_requested.emit("The marks fall into place.")
		solved.emit(puzzle_id)
		hide_puzzle()
		return
	_feedback.text = "%d of %d in place" % [result.correct_positions, _slots.size()]
	_pulse(Color(1, 1, 1, 0.12))
	_refresh()


func _on_reset() -> void:
	if not visible or _puzzle.solved(puzzle_id):
		return
	_puzzle.soft_reset(puzzle_id)
	for i in _slots.size():
		_slots[i] = ""
	_feedback.text = ""
	_redraw()


func _toggle_alt() -> void:
	_alt_panel.visible = not _alt_panel.visible
	if _alt_panel.visible:
		_alt_text.text = "\n".join(PackedStringArray(_puzzle.reveal_alternative(puzzle_id)))


## A quiet flash over the panel, no sound.
func _pulse(colour: Color) -> void:
	_flash.color = colour
	var tween := create_tween()
	tween.tween_property(_flash, "color:a", 0.0, 0.4)


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key: int = event.keycode
	var handled := true
	if key == KEY_ESCAPE:
		hide_puzzle()
	elif key == KEY_ENTER or key == KEY_KP_ENTER:
		# Enter tries only from a symbol, a slot or nothing; on Reset, Close or Text the focused button takes it.
		var owner := get_viewport().gui_get_focus_owner()
		if owner == null or owner in _symbol_buttons or owner in _slot_buttons:
			_on_try()
		else:
			handled = false
	elif key == KEY_R:
		_on_reset()
	elif key == KEY_BACKSPACE:
		_clear_last()
	elif key == KEY_T:
		_toggle_alt()
	elif key >= KEY_1 and key <= KEY_9 and key - KEY_1 < _def.get("symbols", []).size():
		_choose(str(_def.symbols[key - KEY_1]))
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()
