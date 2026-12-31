extends RefCounted
## The look of the title screen's panels (docs/title_menus_reference.webp): a dark brown panel with a double gold line, gold
## corner brackets and a gold title plate with a small crest over its top edge; gold-outlined pill buttons with small line
## glyphs; a column of tabs with line icons; rows with the label at the left and the value (a slider, an On/Off switch, a
## stepper) at the right. The border is drawn in code (Frame), not taken from assets/ui/pause_frame.webp: that picture is a
## two-page book with ivy and a parchment page, which cannot be stretched into the reference's single dark panel.
## The colours were sampled from the reference image. Loaded by preload path (no class_name).

## --- The palette (sampled from docs/title_menus_reference.webp) ---
const PANEL_FILL := Color("#180f0b")
const PANEL_DEEP := Color("#0e0806")
const PLATE_FILL := Color("#120b07")
const GOLD_BRIGHT := Color("#fcc986")
const GOLD := Color("#e2ab57")
const GOLD_MID := Color("#c3935c")
const GOLD_DIM := Color("#966b4e")
const SELECT_FILL := Color("#372814")
const BTN_FILL := Color("#1d140e")
const BTN_HOVER := Color("#2c1d10")
const AMBER := Color("#d18536")
const KNOB := Color("#fbe3ae")
const TRACK := Color("#78694a")
const TILE_FILL := Color("#1a1613")
const CREAM := Color("#efe6d6")
const CREAM_SOFT := Color("#c4b8a2")
const ROW_LINE := Color(0.76, 0.58, 0.36, 0.26)

## The faces tried for every word, in order (the same list as the title screen's menu).
const FONT_NAMES := ["Gabriola", "Sitka Text", "Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "serif"]

static var _fonts := {}


## The title screen's face (Gabriola first), with `spacing` extra pixels between letters.
static func font(spacing := 0) -> FontVariation:
	if not _fonts.has(spacing):
		var face := SystemFont.new()
		face.font_names = PackedStringArray(FONT_NAMES)
		face.font_weight = 700
		var variation := FontVariation.new()
		variation.base_font = face
		variation.spacing_glyph = spacing
		_fonts[spacing] = variation
	return _fonts[spacing]


static func words(parent: Control, text: String, size: int, colour: Color = CREAM, spacing := 0) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font(spacing))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size.y = size * 1.25
	if parent != null:
		parent.add_child(label)
	return label


static func box(fill: Color, edge: Color, width := 2, radius := 16) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	return style


static func _glow(style: StyleBoxFlat, strength := 0.35, size := 7) -> StyleBoxFlat:
	style.shadow_color = Color(AMBER, strength)
	style.shadow_size = size
	return style


# --- Line glyphs ----------------------------------------------------------------------------------------------------------

## A glyph drawn on a canvas item, centred on `c`, about `s` pixels across, in `col`.
static func glyph(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color, w := 2.0) -> void:
	var u := s * 0.5
	match id:
		"back":
			ci.draw_polyline(PackedVector2Array([c + Vector2(u * 0.35, -u * 0.6), c + Vector2(-u * 0.35, 0), c + Vector2(u * 0.35, u * 0.6)]), col, w, true)
		"tri_left":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.5, 0), c + Vector2(u * 0.4, -u * 0.6), c + Vector2(u * 0.4, u * 0.6)]), col)
		"tri_right":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(u * 0.5, 0), c + Vector2(-u * 0.4, -u * 0.6), c + Vector2(-u * 0.4, u * 0.6)]), col)
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(u * 0.6, 0), c + Vector2(-u * 0.45, -u * 0.7), c + Vector2(-u * 0.45, u * 0.7)]), col)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-u * 0.7, u * 0.05), c + Vector2(-u * 0.2, u * 0.55), c + Vector2(u * 0.75, -u * 0.5)]), col, w, true)
		"x":
			ci.draw_line(c + Vector2(-u * 0.55, -u * 0.55), c + Vector2(u * 0.55, u * 0.55), col, w, true)
			ci.draw_line(c + Vector2(u * 0.55, -u * 0.55), c + Vector2(-u * 0.55, u * 0.55), col, w, true)
		"reset":
			ci.draw_arc(c, u * 0.62, -0.6, TAU - 1.2, 24, col, w, true)
			var tip := c + Vector2.from_angle(-0.6) * u * 0.62
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(u * 0.42, -u * 0.05), tip + Vector2(-u * 0.12, -u * 0.5), tip + Vector2(-u * 0.12, u * 0.4)]), col)
		"power":
			ci.draw_arc(c + Vector2(0, u * 0.08), u * 0.62, -PI / 2.0 + 0.65, -PI / 2.0 + TAU - 0.65, 24, col, w, true)
			ci.draw_line(c + Vector2(0, -u * 0.75), c + Vector2(0, u * 0.05), col, w, true)
		"gamepad":
			var body := box(col, Color(0, 0, 0, 0), 0, int(u * 0.5))
			ci.draw_style_box(body, Rect2(c + Vector2(-u * 0.95, -u * 0.5), Vector2(u * 1.9, u * 1.0)))
			var hole := PANEL_FILL
			ci.draw_line(c + Vector2(-u * 0.58, -u * 0.04), c + Vector2(-u * 0.2, -u * 0.04), hole, maxf(1.5, w * 0.8))
			ci.draw_line(c + Vector2(-u * 0.39, -u * 0.25), c + Vector2(-u * 0.39, u * 0.2), hole, maxf(1.5, w * 0.8))
			ci.draw_circle(c + Vector2(u * 0.28, -u * 0.12), u * 0.1, hole)
			ci.draw_circle(c + Vector2(u * 0.55, u * 0.1), u * 0.1, hole)
		"gamepad_line":
			# The large outline version (the settings hub), drawn as a line icon like the others.
			ci.draw_style_box(box(Color(0, 0, 0, 0), col, maxi(1, roundi(w)), int(u * 0.5)), Rect2(c + Vector2(-u * 0.95, -u * 0.5), Vector2(u * 1.9, u * 1.0)))
			ci.draw_line(c + Vector2(-u * 0.58, -u * 0.04), c + Vector2(-u * 0.2, -u * 0.04), col, w * 0.8)
			ci.draw_line(c + Vector2(-u * 0.39, -u * 0.25), c + Vector2(-u * 0.39, u * 0.2), col, w * 0.8)
			ci.draw_circle(c + Vector2(u * 0.28, -u * 0.12), u * 0.1, col)
			ci.draw_circle(c + Vector2(u * 0.55, u * 0.1), u * 0.1, col)
		"speaker":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.9, -u * 0.3), c + Vector2(-u * 0.4, -u * 0.3), c + Vector2(u * 0.1, -u * 0.8), c + Vector2(u * 0.1, u * 0.8), c + Vector2(-u * 0.4, u * 0.3), c + Vector2(-u * 0.9, u * 0.3)]), col)
			ci.draw_arc(c + Vector2(u * 0.1, 0), u * 0.45, -0.9, 0.9, 10, col, w * 0.8, true)
			ci.draw_arc(c + Vector2(u * 0.1, 0), u * 0.85, -0.9, 0.9, 12, col, w * 0.8, true)
		"monitor":
			ci.draw_rect(Rect2(c + Vector2(-u * 0.9, -u * 0.7), Vector2(u * 1.8, u * 1.15)), col, false, w)
			ci.draw_line(c + Vector2(0, u * 0.45), c + Vector2(0, u * 0.8), col, w)
			ci.draw_line(c + Vector2(-u * 0.5, u * 0.82), c + Vector2(u * 0.5, u * 0.82), col, w)
		"keyboard":
			ci.draw_rect(Rect2(c + Vector2(-u * 0.95, -u * 0.55), Vector2(u * 1.9, u * 1.1)), col, false, w)
			for row in 2:
				for k in 4:
					ci.draw_rect(Rect2(c + Vector2(-u * 0.68 + k * u * 0.4, -u * 0.28 + row * u * 0.34), Vector2(u * 0.22, u * 0.14)), col, true)
			ci.draw_line(c + Vector2(-u * 0.5, u * 0.34), c + Vector2(u * 0.5, u * 0.34), col, w * 0.8)
		"picture":
			ci.draw_rect(Rect2(c + Vector2(-u * 0.85, -u * 0.7), Vector2(u * 1.7, u * 1.4)), col, false, w)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-u * 0.85, u * 0.5), c + Vector2(-u * 0.25, -u * 0.1), c + Vector2(u * 0.1, u * 0.3), c + Vector2(u * 0.4, -u * 0.05), c + Vector2(u * 0.85, u * 0.5)]), col, w * 0.8, true)
			ci.draw_circle(c + Vector2(u * 0.4, -u * 0.35), u * 0.12, col)
		"film":
			ci.draw_rect(Rect2(c + Vector2(-u * 0.8, -u * 0.7), Vector2(u * 1.6, u * 1.4)), col, false, w)
			ci.draw_line(c + Vector2(-u * 0.38, -u * 0.7), c + Vector2(-u * 0.38, u * 0.7), col, w * 0.8)
			ci.draw_line(c + Vector2(u * 0.38, -u * 0.7), c + Vector2(u * 0.38, u * 0.7), col, w * 0.8)
			for k in 3:
				var y := -u * 0.42 + k * u * 0.42
				ci.draw_rect(Rect2(c + Vector2(-u * 0.68, y), Vector2(u * 0.18, u * 0.16)), col, true)
				ci.draw_rect(Rect2(c + Vector2(u * 0.5, y), Vector2(u * 0.18, u * 0.16)), col, true)
		"lock":
			ci.draw_style_box(box(col, Color(0, 0, 0, 0), 0, 3), Rect2(c + Vector2(-u * 0.6, -u * 0.1), Vector2(u * 1.2, u * 0.95)))
			ci.draw_arc(c + Vector2(0, -u * 0.12), u * 0.38, PI, TAU, 14, col, w, true)
			ci.draw_line(c + Vector2(-u * 0.38, -u * 0.12), c + Vector2(-u * 0.38, -u * 0.05), col, w)
			ci.draw_line(c + Vector2(u * 0.38, -u * 0.12), c + Vector2(u * 0.38, -u * 0.05), col, w)


# --- Buttons --------------------------------------------------------------------------------------------------------------

## The looks of a button: "primary" (bright gold outline and a glow: Apply, Begin, Continue, Quit), "secondary" (a dimmer
## outline: Back, Reset, Cancel) or "tab" (no outline until chosen, then a gold pill).
static func _looks(kind: String) -> Dictionary:
	var edge := GOLD_BRIGHT if kind == "primary" else GOLD_MID
	var normal := box(BTN_FILL, edge, 2, 17)
	var hover := _glow(box(BTN_HOVER, GOLD_BRIGHT, 2, 17), 0.35, 7)
	var pressed := box(SELECT_FILL, GOLD_BRIGHT, 2, 17)
	var focus := _glow(box(BTN_HOVER, Color("#fff1c9"), 3, 17), 0.5, 9)
	var selected := _glow(box(SELECT_FILL, GOLD, 2, 17), 0.3, 6)
	if kind == "primary":
		normal = _glow(normal, 0.28, 6)
	if kind == "tab":
		normal = box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 17)
		hover = box(Color(SELECT_FILL, 0.55), GOLD_DIM, 2, 17)
	return {"normal": normal, "hover": hover, "pressed": pressed, "focus": focus, "selected": selected,
		"ink": CREAM, "selected_ink": GOLD_BRIGHT if kind == "tab" else CREAM}


## A pill button. `kind` as above; `glyph_id` is drawn at the left of the words ("back", "check", "reset", "x", "play",
## "power", or a tab's icon). Tabs keep their words at the left, the others centre glyph and words together.
static func button(text: String, kind := "secondary", glyph_id := "", size := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font(1))
	b.add_theme_font_size_override("font_size", size)
	var looks := _looks(kind)
	b.set_meta("kind", kind)
	b.set_meta("looks", looks)
	b.set_meta("selected", false)
	b.set_meta("glyph", glyph_id)
	var tab := kind == "tab"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if tab else HORIZONTAL_ALIGNMENT_CENTER
	var lead := 0.0
	if glyph_id != "":
		lead = 40.0 if tab else float(size) * 0.9 + 6.0
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _pad(looks[state], lead, tab))
	var off: StyleBoxFlat = _pad(looks["normal"], lead, tab)
	off.bg_color = Color(off.bg_color, off.bg_color.a * 0.5)
	off.border_color = Color(off.border_color, 0.3)
	off.shadow_size = 0
	b.add_theme_stylebox_override("disabled", off)
	for colour_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(colour_name, looks["ink"])
	b.add_theme_color_override("font_disabled_color", Color(CREAM, 0.4))
	b.custom_minimum_size = Vector2(0, 36)
	if glyph_id != "":
		b.set_meta("lead", lead)
		b.draw.connect(func(): _draw_button_glyph(b, size, tab))
	return b


static func _pad(style: StyleBoxFlat, lead: float, tab: bool) -> StyleBoxFlat:
	var out: StyleBoxFlat = style.duplicate()
	out.content_margin_left = (lead + 8.0) if tab else (14.0 + lead)
	out.content_margin_right = 14.0
	out.content_margin_top = 6.0 # the letters of this face sit high in their line
	out.content_margin_bottom = 2.0
	return out


static func _draw_button_glyph(b: Button, size: int, tab: bool) -> void:
	var selected: bool = b.get_meta("selected", false)
	var looks: Dictionary = b.get_meta("looks")
	var colour: Color = GOLD_BRIGHT if (selected or b.has_focus() or b.is_hovered()) else GOLD
	if b.disabled:
		colour = Color(colour, 0.4)
	var gs := float(size) * 0.8
	var id := str(b.get_meta("glyph"))
	if tab:
		glyph(b, id, Vector2(22, b.size.y / 2.0), gs * 1.1, colour, 2.0)
	else:
		var text_w := font(1).get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var total := gs + 6.0 + text_w
		var left := (b.size.x - total) / 2.0
		glyph(b, id, Vector2(left + gs / 2.0, b.size.y / 2.0), gs, colour, 2.0)
	if looks.is_empty():
		return


## Marks a tab as the chosen one (the gold pill), or clears it.
static func set_selected(b: Button, on: bool) -> void:
	b.set_meta("selected", on)
	var looks: Dictionary = b.get_meta("looks")
	var lead: float = float(b.get_meta("lead", 0.0))
	var tab := str(b.get_meta("kind")) == "tab"
	b.add_theme_stylebox_override("normal", _pad(looks["selected"] if on else looks["normal"], lead, tab))
	if on:
		var focus: StyleBoxFlat = _pad(looks["selected"], lead, tab)
		focus.border_color = Color("#fff1c9")
		focus.set_border_width_all(3)
		b.add_theme_stylebox_override("hover", _pad(looks["selected"], lead, tab))
		b.add_theme_stylebox_override("focus", focus)
	else:
		for state in ["hover", "focus"]:
			b.add_theme_stylebox_override(state, _pad(looks[state], lead, tab))
	var ink: Color = looks["selected_ink"] if on else looks["ink"]
	for colour_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(colour_name, ink)
	b.queue_redraw()


# --- Rows and their controls ----------------------------------------------------------------------------------------------

## A row of a page: the label at the left, the value control (added by the caller) at the right, and a thin line under it.
static func row(parent: Control, label_text: String, row_name := "") -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.custom_minimum_size = Vector2(0, 46)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if row_name != "":
		line.name = row_name
	parent.add_child(line)
	var label := words(line, label_text, 23, CREAM)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.custom_minimum_size.x = 60
	label.name = "row_label"
	rule(parent)
	return line


## A thin horizontal gold-brown line.
static func rule(parent: Control) -> ColorRect:
	var line := ColorRect.new()
	line.color = ROW_LINE
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(line)
	return line


## The row line comes after the control, so the value control goes before it: this adds `control` to a row made by row().
static func put(line: HBoxContainer, control: Control) -> Control:
	line.add_child(control)
	return control


## A slider in the reference's look: a thin track (gold up to the knob, dim after) and a round cream knob.
static func style_slider(slider: HSlider) -> void:
	var track := box(TRACK, Color(0, 0, 0, 0), 0, 3)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	var filled := box(GOLD, Color(0, 0, 0, 0), 0, 3)
	filled.content_margin_top = 2
	filled.content_margin_bottom = 2
	var knob := _knob_texture(26, KNOB, GOLD)
	var knob_lit := _knob_texture(26, Color("#fff1c9"), GOLD_BRIGHT)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled)
	slider.add_theme_icon_override("grabber", knob)
	slider.add_theme_icon_override("grabber_highlight", knob_lit)
	slider.add_theme_icon_override("grabber_disabled", knob)
	slider.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), Color(GOLD_BRIGHT, 0.7), 2, 12))


static func _knob_texture(diameter: int, fill: Color, edge: Color) -> ImageTexture:
	var image := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	var c := (diameter - 1) / 2.0
	var r := diameter / 2.0 - 1.0
	for y in diameter:
		for x in diameter:
			var d := Vector2(x - c, y - c).length()
			var col := Color(0, 0, 0, 0)
			if d <= r - 3.0:
				col = fill
			elif d <= r:
				col = edge
			elif d <= r + 1.0:
				col = Color(edge, r + 1.0 - d)
			image.set_pixel(x, y, col)
	return ImageTexture.create_from_image(image)


## An On/Off switch: a pill with a round knob, amber when on. A toggle Button, so it has `toggled` and `button_pressed`.
static func switch(switch_name: String, on: bool) -> Button:
	var b := Button.new()
	b.name = switch_name
	b.toggle_mode = true
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(54, 30)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var none := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, none)
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), Color("#fff1c9"), 2, 16))
	b.draw.connect(func():
		var pill := Rect2(Vector2(2, 3), b.size - Vector2(4, 6))
		var lit := b.button_pressed
		var edge := GOLD_BRIGHT if lit else GOLD_DIM
		var style := box(AMBER if lit else Color("#2a1d12"), edge, 2, int(pill.size.y / 2.0))
		if lit:
			_glow(style, 0.3, 5)
		b.draw_style_box(style, pill)
		var r := pill.size.y / 2.0 - 3.0
		var x := pill.end.x - r - 4.0 if lit else pill.position.x + r + 4.0
		b.draw_circle(Vector2(x, pill.get_center().y), r, KNOB if lit else GOLD_MID))
	b.toggled.connect(func(_on: bool): b.queue_redraw())
	return b

