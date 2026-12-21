extends RefCounted
## Small builders for the pause menu (pause_menu.gd): the colours, the styled buttons (gold pills, dark leather pills) with
## their hover, pressed, selected and focus looks, the little line icons drawn on them, the flourished titles and dividers, the
## checkboxes, the compass rose, the paper clip, the drawn house sketch, the blurred backdrop, the scroll bars and their
## fades, and a texture loader that also reads a picture that
## has not been imported yet (and keeps what it read). Loaded by preload path (no class_name), so it needs no editor scan.

const INK := Color("#3b2714")
const INK_SOFT := Color("#6b4a2a")
const INK_HEADING := Color("#7a4a14")
const GOLD := Color("#e8c77a")
const GOLD_EDGE := Color("#c9a25a")
const GOLD_LIT := Color("#fff1c9")
const GOLD_FILL := Color("#e2b252")
const CREAM := Color("#f3e3c3")
const DARK_INK := Color("#2b1a0e")
const LEATHER := Color(0.13, 0.08, 0.05, 0.94)
## The brown the gold flourish pictures are tinted to on the parchment.
const FLOURISH_TINT := Color(0.62, 0.42, 0.24)
## The left margin of a pill button's words, clear of its icon, and the colour slots of a button's words.
const NAV_TEXT_MARGIN := 92.0
const FONT_COLOURS := ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]
const FLOURISH_LEFT := "res://assets/ui/hud/Decorations/flourish_left.png"
const FLOURISH_RIGHT := "res://assets/ui/hud/Decorations/flourish_right.png"
const DIVIDER := "res://assets/ui/hud/Decorations/divider_line.png"

static var _textures := {}
static var _crops := {}
static var _backdrop: ShaderMaterial


## A picture by path. An imported one loads as usual; one that is on disk but not imported yet (the editor has not scanned it)
## is read from the file, so the menu still draws in a headless run. Each picture is read once.
static func texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _textures.has(path):
		return _textures[path]
	var out: Texture2D = null
	if ResourceLoader.exists(path):
		out = load(path) as Texture2D
	else:
		var on_disk := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(on_disk):
			var image := Image.load_from_file(on_disk)
			if image != null and not image.is_empty():
				out = ImageTexture.create_from_image(image)
	_textures[path] = out
	return out


## A part of a picture (a rectangle in fractions of its size: x, y, w, h), as its own small texture at most `width` pixels
## wide. Used for the photograph, the sketch and the save thumbnails. Kept once made.
static func crop(path: String, part: Rect2, width := 640) -> Texture2D:
	var key := "%s|%s|%d" % [path, str(part), width]
	if _crops.has(key):
		return _crops[key]
	var whole := texture(path)
	var out: Texture2D = whole
	if whole != null:
		var image := whole.get_image()
		if image != null and not image.is_empty():
			if image.is_compressed():
				image.decompress()
			var full := Vector2(image.get_size())
			var region := Rect2i(Vector2i(full * part.position), Vector2i(full * part.size))
			region = region.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
			if region.size.x > 0 and region.size.y > 0:
				image = image.get_region(region)
				if image.get_width() > width:
					image.resize(width, maxi(1, roundi(image.get_height() * float(width) / image.get_width())), Image.INTERPOLATE_BILINEAR)
				out = ImageTexture.create_from_image(image)
	_crops[key] = out
	return out


## The material of the backdrop behind the book: the game, blurred (a wide soft blur from many samples of the screen, as
## the Compatibility renderer has no screen mipmaps) and darkened by the backdrop's own colour.
static func backdrop_material() -> ShaderMaterial:
	if _backdrop == null:
		var shader := Shader.new()
		shader.code = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float radius = 3.5;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * radius;
	vec3 sum = vec3(0.0);
	float weight = 0.0;
	for (int x = -3; x <= 3; x++) {
		for (int y = -3; y <= 3; y++) {
			float w = exp(-float(x * x + y * y) / 8.0);
			sum += texture(screen, SCREEN_UV + vec2(float(x), float(y)) * px).rgb * w;
			weight += w;
		}
	}
	vec3 blurred = sum / weight;
	float grey = dot(blurred, vec3(0.3, 0.59, 0.11));
	blurred = mix(blurred, vec3(grey), 0.25);
	COLOR = vec4(mix(blurred, COLOR.rgb, COLOR.a), 1.0);
}
"""
		_backdrop = ShaderMaterial.new()
		_backdrop.shader = shader
	return _backdrop


## A scroll bar in the book's look: a thin brown groove and a rounded brown grabber, darker under the mouse.
static func style_scroll(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	var groove := box(Color(0.48, 0.33, 0.17, 0.16), Color(0, 0, 0, 0), 0, 5)
	groove.content_margin_left = 5
	groove.content_margin_right = 5
	bar.add_theme_stylebox_override("scroll", groove)
	bar.add_theme_stylebox_override("scroll_focus", groove)
	var grab := box(Color(0.48, 0.33, 0.17, 0.6), Color(0, 0, 0, 0), 0, 5)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", box(Color(0.42, 0.27, 0.12, 0.85), Color(0, 0, 0, 0), 0, 5))
	bar.add_theme_stylebox_override("grabber_pressed", box(INK_HEADING, Color(0, 0, 0, 0), 0, 5))
	scroll.add_theme_constant_override("scrollbar_h_separation", 6)


## A gradient from the parchment's colour to clear: at the top (solid at the top) or the bottom (solid at the bottom).
static func fade_texture(colour: Color, top: bool) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(colour, 1.0) if top else Color(colour, 0.0))
	gradient.set_color(1, Color(colour, 0.0) if top else Color(colour, 1.0))
	var art := GradientTexture2D.new()
	art.gradient = gradient
	art.width = 8
	art.height = 64
	art.fill_from = Vector2(0, 0)
	art.fill_to = Vector2(0, 1)
	return art


## A pencil sketch drawn on the parchment, in the brown ink of the page: a cottage with a chimney, windows and a door, a big
## tree beside it, a fence and grass. Drawn, not a picture, so it is the same line drawing at any size (the Story page and the
## question cards).
static func house_sketch(side: Vector2) -> Control:
	var art := Control.new()
	art.name = "sketch"
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.custom_minimum_size = side
	art.size = side
	art.draw.connect(func():
		var k := minf(side.x / 300.0, side.y / 150.0)
		var o := Vector2((side.x - 300.0 * k) / 2.0, (side.y - 150.0 * k) / 2.0)
		var ink := Color(0.33, 0.21, 0.1, 0.85)
		var soft := Color(0.33, 0.21, 0.1, 0.45)
		var w := maxf(1.5, 2.2 * k)
		var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * k
		var line := func(pts: Array, colour: Color, width: float) -> void:
			var packed := PackedVector2Array()
			for q in pts:
				packed.append(p.call(q[0], q[1]))
			art.draw_polyline(packed, colour, width, true)
		# The ground, with a few strokes of grass.
		line.call([[8, 132], [70, 130], [150, 133], [230, 130], [292, 132]], ink, w)
		for gx in [20, 34, 52, 236, 254, 270, 284]:
			line.call([[gx, 132], [gx - 2, 124]], soft, w * 0.8)
			line.call([[gx + 3, 132], [gx + 5, 125]], soft, w * 0.8)
		# The house: walls, the roof with its overhang, a chimney, and a gable window.
		line.call([[118, 131], [118, 78], [222, 78], [222, 131]], ink, w)
		line.call([[108, 82], [170, 38], [232, 82]], ink, w * 1.1)
		line.call([[112, 79], [170, 42], [228, 79]], soft, w * 0.7)
		line.call([[198, 56], [198, 30], [210, 30], [210, 64]], ink, w)
		line.call([[196, 30], [212, 30]], ink, w * 1.2)
		for i in 5:
			var t := 46.0 + i * 7.0
			line.call([[150 + i * 2.0, t + 22], [190 - i * 2.0, t + 22]], soft, w * 0.5)
		art.draw_arc(p.call(170, 62), 6.5 * k, 0, TAU, 20, ink, w * 0.8, true)
		# The door, and the windows with their crosses.
		line.call([[160, 131], [160, 102], [180, 102], [180, 131]], ink, w)
		art.draw_circle(p.call(176, 117), 1.4 * k, ink)
		for wx in [130, 196]:
			line.call([[wx, 112], [wx, 92], [wx + 16, 92], [wx + 16, 112], [wx, 112]], ink, w * 0.9)
			line.call([[wx + 8, 92], [wx + 8, 112]], soft, w * 0.7)
			line.call([[wx, 102], [wx + 16, 102]], soft, w * 0.7)
		# Shading on the wall beside the door.
		for i in 6:
			line.call([[122 + i * 5.0, 131], [126 + i * 5.0, 121]], soft, w * 0.5)
		# The tree at the left: a trunk and a cloud of leaves.
		line.call([[66, 131], [70, 96], [66, 78]], ink, w * 1.1)
		line.call([[78, 131], [76, 98], [82, 80]], ink, w * 1.1)
		line.call([[72, 96], [56, 84]], ink, w * 0.8)
		var crown := [[40, 76, 18], [58, 58, 20], [84, 54, 20], [100, 72, 17], [72, 76, 16], [52, 40, 14], [78, 36, 15]]
		for c in crown:
			art.draw_arc(p.call(c[0], c[1]), c[2] * k, PI * 0.85, PI * 2.25, 18, ink, w * 0.9, true)
		# A low fence to the right, and a small bush.
		for fx in [238, 252, 266, 280]:
			line.call([[fx, 131], [fx, 112]], ink, w * 0.9)
		line.call([[232, 118], [288, 118]], ink, w * 0.8)
		line.call([[232, 125], [288, 125]], ink, w * 0.8)
		art.draw_arc(p.call(100, 126), 9.0 * k, PI, TAU, 12, ink, w * 0.8, true)
		art.draw_arc(p.call(112, 127), 7.0 * k, PI, TAU, 12, ink, w * 0.8, true))
	return art


static func box(fill: Color, edge: Color, width := 2, radius := 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	return style


static func place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size


## The gold pill: Resume, the chosen sub-item, a chosen toggle and the button that says yes.
static func _gold(radius: int, edge_width := 3) -> StyleBoxFlat:
	var style := box(GOLD_FILL, GOLD_LIT, edge_width, radius)
	style.shadow_color = Color(0.95, 0.75, 0.3, 0.35)
	style.shadow_size = 6
	return style


## A hover look with a soft gold glow round it.
static func _hover_glow(style: StyleBoxFlat) -> StyleBoxFlat:
	style.shadow_color = Color(0.95, 0.75, 0.3, 0.28)
	style.shadow_size = 7
	return style


## The looks of a kind of button: its fill and edge in each state, and the colour of its words.
static func styles(kind: String) -> Dictionary:
	match kind:
		"resume", "gold":
			var r := 14 if kind == "resume" else 12
			var lit := _gold(r)
			lit.bg_color = Color("#f2c869")
			var pressed := _gold(r)
			pressed.bg_color = Color("#c3913a")
			var focus := _gold(r, 4)
			focus.bg_color = Color("#f2c869")
			focus.border_color = Color.WHITE
			return {"normal": _gold(r), "hover": lit, "pressed": pressed, "selected": _gold(r), "focus": focus,
				"ink": DARK_INK, "selected_ink": DARK_INK}
		"nav", "sub":
			# Dark leather; a chosen sub-item turns into the gold pill.
			var selected := _gold(12)
			var focus := box(Color(0.24, 0.15, 0.08, 0.98), GOLD_LIT, 4, 12)
			return {
				"normal": box(LEATHER, Color("#7d5c32"), 2, 12),
				"hover": _hover_glow(box(Color(0.3, 0.19, 0.09, 0.98), GOLD, 3, 12)),
				"pressed": box(Color(0.32, 0.2, 0.1, 1.0), GOLD, 3, 12),
				"selected": selected if kind == "sub" else box(Color(0.3, 0.19, 0.09, 0.98), GOLD, 3, 12),
				"focus": focus,
				"ink": CREAM, "selected_ink": DARK_INK if kind == "sub" else GOLD_LIT,
			}
		"pill":
			# A toggle on the parchment (Active / Completed): dark when off, gold when chosen.
			return {
				"normal": box(Color(0.3, 0.19, 0.1, 0.92), Color("#7d5c32"), 2, 22),
				"hover": box(Color(0.38, 0.24, 0.12, 0.95), GOLD_EDGE, 2, 22),
				"pressed": box(Color(0.42, 0.27, 0.12, 1.0), GOLD, 3, 22),
				"selected": _gold(22),
				"focus": box(Color(0.38, 0.24, 0.12, 0.95), GOLD_LIT, 4, 22),
				"ink": CREAM, "selected_ink": DARK_INK,
			}
		"slot":
			# An inventory square on the parchment.
			return {
				"normal": box(Color(0.55, 0.4, 0.22, 0.16), Color(0.48, 0.33, 0.17, 0.7), 2, 10),
				"hover": box(Color(0.6, 0.45, 0.24, 0.28), INK_SOFT, 2, 10),
				"pressed": box(Color(0.6, 0.45, 0.24, 0.36), INK, 3, 10),
				"selected": box(Color(0.95, 0.8, 0.45, 0.55), Color("#b8862e"), 4, 10),
				"focus": box(Color(0.6, 0.45, 0.24, 0.28), INK, 4, 10),
				"ink": INK, "selected_ink": INK,
			}
		"back":
			# The discreet way back at the foot of the left page: words only, lit when hovered or focused.
			var none := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 10)
			var hover := box(Color(0.22, 0.14, 0.08, 0.6), Color(0.79, 0.63, 0.35, 0.6), 2, 10)
			var focus := box(Color(0.22, 0.14, 0.08, 0.6), GOLD_LIT, 3, 10)
			return {"normal": none, "hover": hover, "pressed": hover, "selected": none, "focus": focus,
				"ink": GOLD_EDGE, "selected_ink": GOLD_EDGE}
		_:
			# "dark": a dark leather button with a gold edge on the parchment, for Cancel, View, + and -.
			return {
				"normal": box(Color(0.24, 0.14, 0.08), GOLD_EDGE, 2, 12),
				"hover": box(Color(0.33, 0.21, 0.11), GOLD, 2, 12),
				"pressed": box(Color(0.42, 0.27, 0.12), GOLD_LIT, 3, 12),
				"selected": box(Color(0.33, 0.21, 0.11), GOLD, 2, 12),
				"focus": box(Color(0.33, 0.21, 0.11), GOLD_LIT, 4, 12),
				"ink": CREAM, "selected_ink": GOLD_LIT,
			}


## A button of one kind ("resume", "nav", "sub", "gold", "dark", "pill", "slot", "back") with every state styled. A nav or sub
## button leaves room at its left for the icon that decorate() draws.
static func button(text: String, kind: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", UiKit.font())
	b.add_theme_font_size_override("font_size", font_size)
	var looks := styles(kind)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if _has_icon(kind) else HORIZONTAL_ALIGNMENT_CENTER
	b.set_meta("kind", kind)
	b.set_meta("looks", looks)
	b.set_meta("selected", false)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _margined(b, looks[state]))
	var disabled: StyleBoxFlat = (looks["normal"] as StyleBoxFlat).duplicate()
	disabled.bg_color = Color(disabled.bg_color, disabled.bg_color.a * (0.45 if kind in ["gold", "resume", "pill"] else 0.85))
	disabled.border_color = Color(disabled.border_color, 0.35)
	disabled.shadow_size = 0
	b.add_theme_stylebox_override("disabled", _margined(b, disabled))
	var ink: Color = looks["ink"]
	for colour_name in FONT_COLOURS:
		b.add_theme_color_override(colour_name, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.4))
	return b


static func _has_icon(kind: String) -> bool:
	return kind in ["nav", "resume", "sub"]


## A copy of a look with the words kept clear of the icon (left) and the chevron (right) on pill buttons.
static func _margined(b: Button, style: StyleBoxFlat) -> StyleBoxFlat:
	var out: StyleBoxFlat = style.duplicate()
	if _has_icon(str(b.get_meta("kind", ""))):
		out.content_margin_left = float(b.get_meta("text_margin", NAV_TEXT_MARGIN))
		out.content_margin_right = 52.0
	else:
		out.content_margin_left = 12.0
		out.content_margin_right = 12.0
	return out


## Marks a button as the chosen one (the sub-item or toggle shown), or clears it. The chosen look replaces its resting look,
## and stays when the chosen button is hovered, pressed or focused (focus adds a bright edge).
static func set_selected(b: Button, on: bool) -> void:
	b.set_meta("selected", on)
	var looks: Dictionary = b.get_meta("looks")
	b.add_theme_stylebox_override("normal", _margined(b, looks["selected"] if on else looks["normal"]))
	if on:
		var lit: StyleBoxFlat = _margined(b, looks["selected"])
		var focus: StyleBoxFlat = lit.duplicate()
		focus.border_color = Color.WHITE if b.get_meta("kind") in ["sub", "pill", "gold", "resume"] else GOLD_LIT
		focus.set_border_width_all(4)
		b.add_theme_stylebox_override("hover", lit)
		b.add_theme_stylebox_override("pressed", lit)
		b.add_theme_stylebox_override("focus", focus)
	else:
		for state in ["hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, _margined(b, looks[state]))
	var ink: Color = looks["selected_ink"] if on else looks["ink"]
	for colour_name in FONT_COLOURS:
		b.add_theme_color_override(colour_name, ink)
	b.queue_redraw()


## A filled round knob with an edge, for the slider's grabber.
static func knob(diameter: int, fill: Color, edge: Color) -> ImageTexture:
	var image := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	var c := (diameter - 1) / 2.0
	var r := diameter / 2.0 - 1.0
	for y in diameter:
		for x in diameter:
			var d := Vector2(x - c, y - c).length()
			var col := Color(0, 0, 0, 0)
			if d <= r - 4.0:
				col = fill.lerp(GOLD_LIT, clampf(0.5 - (y - c) / diameter, 0.0, 0.6) * 0.6)
			elif d <= r:
				col = edge
			elif d <= r + 1.0:
				col = Color(edge, r + 1.0 - d)
			image.set_pixel(x, y, col)
	return ImageTexture.create_from_image(image)


## A switch picture: a rounded pill with a round knob at the left (off) or the right (on). On is gold, off is dark.
static func switch_texture(on: bool) -> ImageTexture:
	var w := 84
	var h := 44
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var fill := GOLD_FILL if on else Color(0.24, 0.14, 0.08)
	var edge := DARK_INK if on else GOLD_EDGE
	var knob_fill := DARK_INK if on else GOLD_EDGE
	var knob_x := w - 22.0 if on else 22.0
	var rr := h / 2.0
	for y in h:
		for x in w:
			var px := Vector2(x + 0.5, y + 0.5)
			var nearest := Vector2(clampf(px.x, rr, w - rr), rr)
			var d := px.distance_to(nearest)
			var col := Color(0, 0, 0, 0)
			if d <= rr - 0.5:
				col = edge if d > rr - 4.0 else fill
			if px.distance_to(Vector2(knob_x, rr)) <= 13.0:
				col = knob_fill
			image.set_pixel(x, y, col)
	return ImageTexture.create_from_image(image)


## A slider in the menu's look: a dark track with a gold edge, gold up to the knob, and a round gold knob.
static func style_slider(slider: HSlider) -> void:
	# Godot maps a click to a value across the slider's width less the knob (half a knob in from each end), so the track is
	# drawn inset by half a knob too: a click on the drawn track at a quarter of its length sets 25%.
	var inset := -20.0
	var track := box(Color(0.24, 0.14, 0.08), Color("#8a6a3a"), 2, 9)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	track.expand_margin_left = inset
	track.expand_margin_right = inset
	var filled := box(GOLD_FILL, Color("#b8862e"), 2, 9)
	filled.content_margin_top = 8
	filled.content_margin_bottom = 8
	filled.expand_margin_left = inset
	var filled_lit: StyleBoxFlat = filled.duplicate()
	filled_lit.bg_color = Color("#f2c869")
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled_lit)
	slider.add_theme_icon_override("grabber", knob(40, GOLD_FILL, Color("#6b4a1a")))
	slider.add_theme_icon_override("grabber_highlight", knob(40, Color("#f6d27e"), DARK_INK))
	slider.add_theme_icon_override("grabber_disabled", knob(40, GOLD_EDGE, DARK_INK))
	slider.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), INK_HEADING, 3, 12))


## Draws an icon at the left of a pill button, and a chevron at its right when it leads further. The icon is one of the HUD's
## pictures or a small line drawing in the words' colour.
static func decorate(b: Button, icon_id: String, chevron: bool) -> void:
	b.set_meta("icon", icon_id)
	b.draw.connect(func():
		var h := b.size.y
		var selected: bool = b.get_meta("selected", false)
		var looks: Dictionary = b.get_meta("looks")
		var kind := str(b.get_meta("kind"))
		var colour: Color = looks["selected_ink"] if selected else (looks["ink"] if kind == "resume" else GOLD)
		if b.disabled:
			colour = Color(colour, 0.4)
		var side := minf(44.0, h * 0.62)
		var left := float(b.get_meta("icon_x", 30.0))
		draw_icon(b, icon_id, Vector2(left, h * 0.5), side, colour, selected or kind == "resume")
		if chevron:
			var x := b.size.x - 34.0
			var arrow := PackedVector2Array([Vector2(x - 7, h * 0.5 - 12), Vector2(x + 7, h * 0.5), Vector2(x - 7, h * 0.5 + 12)])
			b.draw_polyline(arrow, DARK_INK if selected and kind == "sub" else GOLD, 4.0, true))


## An icon drawn on a canvas item, its left edge at c.x and centred on c.y, `s` pixels square. Pictures from the HUD are
## used where one exists; the rest are line drawings in `colour`. `dark` tints a HUD picture for a gold pill.
static func draw_icon(b: CanvasItem, icon_id: String, c: Vector2, s: float, colour: Color, dark := false) -> void:
	var pictures := {
		"journal": UiAssets.ICON_JOURNAL, "inventory": UiAssets.ICON_INVENTORY, "map": UiAssets.ICON_MAP,
		"settings": UiAssets.ICON_SETTINGS, "all": UiAssets.TAB_ALL, "key": UiAssets.TAB_KEY, "documents": UiAssets.TAB_DOCUMENTS,
		"clues": UiAssets.TAB_CLUES, "personal": UiAssets.TAB_PERSONAL, "pin": UiAssets.DIR + "Icons/icon_map_pin.png",
	}
	if pictures.has(icon_id):
		var art := texture(pictures[icon_id])
		if art != null:
			var tint := Color(0.25, 0.15, 0.06) if dark and icon_id in ["all", "key", "documents", "clues", "personal"] else Color.WHITE
			b.draw_texture_rect(art, Rect2(c + Vector2(0, -s * 0.5), Vector2(s, s)), false, tint)
			return
	var o := c + Vector2(s * 0.5, 0)
	var w := maxf(2.5, s * 0.075)
	var u := s * 0.42
	match icon_id:
		"resume":
			b.draw_colored_polygon(PackedVector2Array([o + Vector2(-u * 0.7, -u), o + Vector2(u, 0), o + Vector2(-u * 0.7, u)]), colour)
		"game", "save_disk":
			b.draw_rect(Rect2(o + Vector2(-u, -u), Vector2(u * 2, u * 2)), colour, false, w)
			b.draw_rect(Rect2(o + Vector2(-u * 0.55, -u), Vector2(u * 1.1, u * 0.7)), colour, true)
			b.draw_rect(Rect2(o + Vector2(-u * 0.62, u * 0.15), Vector2(u * 1.24, u * 0.85)), colour, false, w * 0.8)
		"leave":
			b.draw_polyline(PackedVector2Array([o + Vector2(-u * 0.1, -u), o + Vector2(-u, -u), o + Vector2(-u, u), o + Vector2(-u * 0.1, u)]), colour, w)
			b.draw_line(o + Vector2(-u * 0.3, 0), o + Vector2(u, 0), colour, w)
			b.draw_polyline(PackedVector2Array([o + Vector2(u * 0.45, -u * 0.5), o + Vector2(u, 0), o + Vector2(u * 0.45, u * 0.5)]), colour, w)
		"story":
			# A quill.
			var tip := o + Vector2(-u, u)
			var top := o + Vector2(u, -u)
			b.draw_colored_polygon(PackedVector2Array([tip, o + Vector2(u * 0.05, -u * 0.55), top, o + Vector2(u * 0.55, u * 0.05)]), colour)
			b.draw_line(tip, o + Vector2(u * 0.3, -u * 0.3), Color(0.15, 0.09, 0.04, 0.55) if not dark else Color(1, 0.9, 0.6, 0.6), w * 0.6)
		"missions":
			# A box with a tick.
			b.draw_rect(Rect2(o + Vector2(-u * 0.85, -u * 0.85), Vector2(u * 1.7, u * 1.7)), colour, false, w)
			b.draw_polyline(PackedVector2Array([o + Vector2(-u * 0.45, 0), o + Vector2(-u * 0.1, u * 0.4), o + Vector2(u * 0.55, -u * 0.45)]), colour, w * 1.2)
		"discoveries":
			# A leaf.
			var leaf := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				leaf.append(o + Vector2(lerpf(-u, u, t), lerpf(u, -u, t)) + Vector2(1, 1).normalized() * sin(t * PI) * u * 0.55)
			for i in range(12, -1, -1):
				var t := i / 12.0
				leaf.append(o + Vector2(lerpf(-u, u, t), lerpf(u, -u, t)) - Vector2(1, 1).normalized() * sin(t * PI) * u * 0.55)
			b.draw_colored_polygon(leaf, colour)
			b.draw_line(o + Vector2(-u, u), o + Vector2(u * 0.6, -u * 0.6), Color(0.15, 0.09, 0.04, 0.6) if not dark else Color(1, 0.9, 0.6, 0.7), w * 0.5)
		"notes":
			# A page with lines.
			b.draw_rect(Rect2(o + Vector2(-u * 0.75, -u), Vector2(u * 1.5, u * 2)), colour, false, w)
			for k in 3:
				var y := -u * 0.45 + k * u * 0.45
				b.draw_line(o + Vector2(-u * 0.4, y), o + Vector2(u * 0.4, y), colour, w * 0.7)
		"world":
			# A folded map.
			var pts := PackedVector2Array([o + Vector2(-u, -u * 0.7), o + Vector2(-u * 0.33, -u), o + Vector2(u * 0.33, -u * 0.7), o + Vector2(u, -u),
				o + Vector2(u, u * 0.7), o + Vector2(u * 0.33, u), o + Vector2(-u * 0.33, u * 0.7), o + Vector2(-u, u), o + Vector2(-u, -u * 0.7)])
			b.draw_polyline(pts, colour, w)
			b.draw_line(o + Vector2(-u * 0.33, -u), o + Vector2(-u * 0.33, u * 0.7), colour, w * 0.7)
			b.draw_line(o + Vector2(u * 0.33, -u * 0.7), o + Vector2(u * 0.33, u), colour, w * 0.7)
		"area":
			# A map pin.
			b.draw_circle(o + Vector2(0, -u * 0.3), u * 0.62, colour)
			b.draw_colored_polygon(PackedVector2Array([o + Vector2(-u * 0.5, 0), o + Vector2(u * 0.5, 0), o + Vector2(0, u)]), colour)
			b.draw_circle(o + Vector2(0, -u * 0.3), u * 0.24, DARK_INK if not dark else GOLD_FILL)
		"save":
			# An arrow down into a tray.
			b.draw_line(o + Vector2(0, -u), o + Vector2(0, u * 0.3), colour, w * 1.2)
			b.draw_polyline(PackedVector2Array([o + Vector2(-u * 0.45, -u * 0.1), o + Vector2(0, u * 0.35), o + Vector2(u * 0.45, -u * 0.1)]), colour, w * 1.2)
			b.draw_polyline(PackedVector2Array([o + Vector2(-u, u * 0.2), o + Vector2(-u, u), o + Vector2(u, u), o + Vector2(u, u * 0.2)]), colour, w)
		"load":
			# An arrow up out of a tray.
			b.draw_line(o + Vector2(0, u * 0.35), o + Vector2(0, -u), colour, w * 1.2)
			b.draw_polyline(PackedVector2Array([o + Vector2(-u * 0.45, -u * 0.5), o + Vector2(0, -u), o + Vector2(u * 0.45, -u * 0.5)]), colour, w * 1.2)
			b.draw_polyline(PackedVector2Array([o + Vector2(-u, u * 0.2), o + Vector2(-u, u), o + Vector2(u, u), o + Vector2(u, u * 0.2)]), colour, w)
		"audio":
			# A speaker with two waves.
			b.draw_colored_polygon(PackedVector2Array([o + Vector2(-u, -u * 0.35), o + Vector2(-u * 0.45, -u * 0.35), o + Vector2(u * 0.05, -u * 0.85),
				o + Vector2(u * 0.05, u * 0.85), o + Vector2(-u * 0.45, u * 0.35), o + Vector2(-u, u * 0.35)]), colour)
			b.draw_arc(o + Vector2(u * 0.1, 0), u * 0.45, -0.9, 0.9, 10, colour, w * 0.8)
			b.draw_arc(o + Vector2(u * 0.1, 0), u * 0.85, -0.9, 0.9, 12, colour, w * 0.8)
		"graphics":
			# A screen on a stand.
			b.draw_rect(Rect2(o + Vector2(-u, -u * 0.8), Vector2(u * 2, u * 1.25)), colour, false, w)
			b.draw_line(o + Vector2(0, u * 0.45), o + Vector2(0, u * 0.8), colour, w)
			b.draw_line(o + Vector2(-u * 0.5, u * 0.85), o + Vector2(u * 0.5, u * 0.85), colour, w)
		"controls":
			# A game pad.
			b.draw_rect(Rect2(o + Vector2(-u, -u * 0.5), Vector2(u * 2, u * 1.1)), colour, false, w)
			b.draw_line(o + Vector2(-u * 0.75, 0.05 * u), o + Vector2(-u * 0.25, 0.05 * u), colour, w)
			b.draw_line(o + Vector2(-u * 0.5, -u * 0.2), o + Vector2(-u * 0.5, u * 0.3), colour, w)
			b.draw_circle(o + Vector2(u * 0.4, -u * 0.12), u * 0.11, colour)
			b.draw_circle(o + Vector2(u * 0.62, u * 0.15), u * 0.11, colour)
		"gameplay":
			# Three sliders.
			for k in 3:
				var y := -u * 0.7 + k * u * 0.7
				b.draw_line(o + Vector2(-u, y), o + Vector2(u, y), colour, w * 0.8)
				b.draw_circle(o + Vector2([-0.4, 0.45, -0.05][k] * u, y), u * 0.2, colour)
		"menu":
			# A house.
			b.draw_colored_polygon(PackedVector2Array([o + Vector2(-u, -u * 0.05), o + Vector2(0, -u), o + Vector2(u, -u * 0.05)]), colour)
			b.draw_rect(Rect2(o + Vector2(-u * 0.7, -u * 0.1), Vector2(u * 1.4, u * 1.05)), colour, false, w)
			b.draw_rect(Rect2(o + Vector2(-u * 0.2, u * 0.35), Vector2(u * 0.4, u * 0.6)), colour, true)
		"exit":
			# A power symbol.
			# A ring open at the top, and a stroke down into the gap.
			b.draw_arc(o + Vector2(0, u * 0.1), u * 0.8, -PI * 0.5 + 0.6, PI * 1.5 - 0.6, 24, colour, w)
			b.draw_line(o + Vector2(0, -u), o + Vector2(0, u * 0.05), colour, w * 1.1)
		"back":
			b.draw_polyline(PackedVector2Array([o + Vector2(u * 0.3, -u * 0.6), o + Vector2(-u * 0.3, 0), o + Vector2(u * 0.3, u * 0.6)]), colour, w)


## A title on the parchment: the words centred, with a gold flourish (tinted brown) at each side.
static func flourish_title(text: String, font_size: int, width: float, height: float) -> Control:
	var holder := Control.new()
	holder.name = "title"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(width, height)
	holder.size = Vector2(width, height)
	var label := UiKit.label(font_size, INK)
	label.name = "title_label"
	label.add_theme_font_override("font", UiKit.bold_font())
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	place(label, Rect2(0, 0, width, height))
	holder.add_child(label)
	var text_w := UiKit.bold_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var arm := clampf((width - text_w) / 2.0 - 24.0, 0.0, 190.0)
	if arm > 40.0:
		for side in [-1, 1]:
			# The pictures' leaves point outwards: the left one is mirrored so its leaves are at the outer end too.
			var art := UiKit.picture(texture(FLOURISH_RIGHT), false)
			art.modulate = FLOURISH_TINT
			var h := arm * 0.32
			var x: float = width / 2.0 + text_w / 2.0 + 14.0 if side == 1 else width / 2.0 - text_w / 2.0 - 14.0 - arm
			place(art, Rect2(x, height / 2.0 - h / 2.0 + 2.0, arm, h))
			art.flip_h = side == -1
			holder.add_child(art)
	return holder


## A thin ornamental line (the gold divider), for the leather page or, tinted, the parchment.
static func divider(width: float, tinted := false) -> TextureRect:
	var art := UiKit.picture(texture(DIVIDER), false)
	art.custom_minimum_size = Vector2(width, 14)
	art.size = Vector2(width, 14)
	if tinted:
		art.modulate = FLOURISH_TINT
	return art


## An open square for a task, ticked when it is done. Gold-lit when it is the task on now.
static func checkbox(ticked: bool, side := 30.0) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(side, side)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.draw.connect(func():
		var r := Rect2(Vector2(2, 2), Vector2(side - 4, side - 4))
		holder.draw_rect(r, Color(1, 0.97, 0.88, 0.55), true)
		holder.draw_rect(r, INK, false, 2.5)
		if ticked:
			holder.draw_polyline(PackedVector2Array([Vector2(side * 0.22, side * 0.52), Vector2(side * 0.43, side * 0.74), Vector2(side * 0.84, side * 0.18)]), Color("#2d5a1e"), 4.0, true))
	return holder


## A compass rose: four long gold points, four short ones, a ring, and N E S W.
static func compass(side: float) -> Control:
	var rose := Control.new()
	rose.name = "compass"
	rose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rose.custom_minimum_size = Vector2(side, side)
	rose.size = Vector2(side, side)
	rose.draw.connect(func():
		var c := Vector2(side, side) / 2.0
		var r := side * 0.34
		rose.draw_arc(c, r * 0.62, 0, TAU, 40, Color(GOLD_EDGE, 0.8), 2.0, true)
		rose.draw_arc(c, r * 0.7, 0, TAU, 40, Color(GOLD_EDGE, 0.5), 1.5, true)
		for k in 8:
			var a := k * PI / 4.0 - PI / 2.0
			var long := k % 2 == 0
			var tip := c + Vector2(cos(a), sin(a)) * (r if long else r * 0.55)
			var side_a := a + PI / 2.0
			var half := r * (0.13 if long else 0.09)
			var l := c + Vector2(cos(side_a), sin(side_a)) * half
			var rr := c - Vector2(cos(side_a), sin(side_a)) * half
			rose.draw_colored_polygon(PackedVector2Array([c, l, tip]), GOLD if long else GOLD_EDGE)
			rose.draw_colored_polygon(PackedVector2Array([c, tip, rr]), Color("#9a7434") if long else Color("#7d5c32"))
		rose.draw_circle(c, r * 0.07, DARK_INK)
		var font := UiKit.bold_font()
		var fs := 26
		for pair in [["N", Vector2(0, -1)], ["E", Vector2(1, 0)], ["S", Vector2(0, 1)], ["W", Vector2(-1, 0)]]:
			var at: Vector2 = c + (pair[1] as Vector2) * (r + 20.0)
			var w := font.get_string_size(pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			rose.draw_string(font, at + Vector2(-w / 2.0, fs * 0.36), pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD))
	return rose


## A paper clip, drawn standing up: steel with a warm light on it.
static func paper_clip(height: float) -> Control:
	var clip := Control.new()
	clip.name = "paper_clip"
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := height * 0.34
	clip.custom_minimum_size = Vector2(w + 10, height + 10)
	clip.size = clip.custom_minimum_size
	clip.draw.connect(func():
		var o := Vector2(5, 5)
		var pts := PackedVector2Array()
		# The inner end, up and over a small top loop, down and round the bottom loop, up and over the big top loop, down.
		pts.append(o + Vector2(w * 0.3, height * 0.68))
		pts.append_array(_arc(o + Vector2(w * 0.5, w * 0.42), w * 0.2, PI, TAU))
		pts.append_array(_arc(o + Vector2(w * 0.35, height - w * 0.35), w * 0.35, 0.0, PI))
		pts.append_array(_arc(o + Vector2(w * 0.5, w * 0.5), w * 0.5, PI, TAU))
		pts.append(o + Vector2(w, height * 0.78))
		clip.draw_polyline(pts, Color(0.2, 0.15, 0.1, 0.45), 7.0, true)
		clip.draw_polyline(pts, Color("#b9ab92"), 4.5, true)
		clip.draw_polyline(pts, Color(1, 0.96, 0.88, 0.75), 1.5, true))
	return clip


static func _arc(c: Vector2, r: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 17:
		var a := lerpf(from, to, i / 16.0)
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out
