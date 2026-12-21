extends Control
## The ornate panel of the title screen (see title_style.gd): fill, double gold line, corner brackets, a bottom ornament, and the
## title plate (with a crest above it) straddling the top edge. `top` is where the panel's top edge is, leaving room above it for
## the plate's upper half and the crest. The title is a Label child (title_label) centred in the plate.

const S := preload("res://scripts/ui/title_style.gd")

var top := 44.0
## "tree" (a small fir with two beside it), "power" (a ringed power glyph) or "none".
var crest := "tree"
var title_label: Label
var plate_w := 190.0
var _title := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	title_label = Label.new()
	title_label.name = "plate_title"
	title_label.add_theme_font_override("font", S.font(2))
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", S.CREAM)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_label)

func set_title(text: String) -> void:
	_title = text
	title_label.text = text.to_upper()
	var width := S.font(2).get_string_size(title_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	plate_w = maxf(170.0, width + 96.0)
	_place_title()
	queue_redraw()

func set_crest(kind: String, top_edge: float) -> void:
	crest = kind
	top = top_edge
	_place_title()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place_title()
		queue_redraw()

func _place_title() -> void:
	if title_label == null:
		return
	title_label.position = Vector2((size.x - plate_w) / 2.0, top - 19.0)
	title_label.size = Vector2(plate_w, 38.0)

func _draw() -> void:
	var m := 6.0
	var body := Rect2(m, top, size.x - m * 2.0, size.y - top - m)
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0, 0, 0, 0)
	shadow.set_corner_radius_all(16)
	shadow.shadow_color = Color(0, 0, 0, 0.6)
	shadow.shadow_size = 12
	draw_style_box(shadow, body)
	var fill := S.box(S.PANEL_FILL, S.GOLD, 2, 16)
	draw_style_box(fill, body)
	draw_style_box(S.box(Color(S.PANEL_DEEP, 0.55), Color(0, 0, 0, 0), 0, 10), body.grow(-10.0))
	var inner := S.box(Color(0, 0, 0, 0), Color(S.GOLD_DIM, 0.9), 1, 12)
	draw_style_box(inner, body.grow(-6.0))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			_corner(Vector2(body.position.x if sx > 0 else body.end.x, body.position.y if sy > 0 else body.end.y), sx, sy)
	_bottom_ornament(Vector2(body.get_center().x, body.end.y))
	_plate(body)

## A bracket at a corner: a second gold line round the rounded corner a little way out, short rails along both edges, a
## small diamond on the corner itself and a dot at the end of each rail. (sx, sy) point into the panel.
func _corner(p: Vector2, sx: float, sy: float) -> void:
	var a := Vector2(sx, 0.0)
	var b := Vector2(0.0, sy)
	var centre := p + (a + b) * 16.0
	var from := atan2(-sy, -sx) - PI / 4.0
	draw_arc(centre, 16.0 + 4.0, from, from + PI / 2.0, 14, S.GOLD_MID, 1.5, true)
	draw_line(p + a * 24.0 + b * 3.0, p + a * 58.0 + b * 3.0, Color(S.GOLD_MID, 0.85), 1.5, true)
	draw_line(p + b * 24.0 + a * 3.0, p + b * 58.0 + a * 3.0, Color(S.GOLD_MID, 0.85), 1.5, true)
	draw_circle(p + a * 62.0 + b * 3.0, 2.0, S.GOLD_BRIGHT)
	draw_circle(p + b * 62.0 + a * 3.0, 2.0, S.GOLD_BRIGHT)
	var d := p + (a + b) * 7.0
	draw_colored_polygon(PackedVector2Array([d + Vector2(0, -4), d + Vector2(4, 0), d + Vector2(0, 4), d + Vector2(-4, 0)]), S.GOLD_BRIGHT)

func _bottom_ornament(p: Vector2) -> void:
	draw_line(p + Vector2(-46, 0), p + Vector2(-9, 0), S.GOLD_BRIGHT, 2.0, true)
	draw_line(p + Vector2(9, 0), p + Vector2(46, 0), S.GOLD_BRIGHT, 2.0, true)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(7, 0), p + Vector2(0, 6), p + Vector2(-7, 0)]), S.PANEL_FILL)
	draw_polyline(PackedVector2Array([p + Vector2(0, -6), p + Vector2(7, 0), p + Vector2(0, 6), p + Vector2(-7, 0), p + Vector2(0, -6)]), S.GOLD_BRIGHT, 1.5, true)
	draw_circle(p + Vector2(-54, 0), 2.0, S.GOLD)
	draw_circle(p + Vector2(54, 0), 2.0, S.GOLD)

func _plate(body: Rect2) -> void:
	var cx := body.get_center().x
	var x0 := cx - plate_w / 2.0
	var x1 := cx + plate_w / 2.0
	var y0 := top - 19.0
	var y1 := top + 19.0
	var pts := PackedVector2Array([Vector2(x0 + 14, y0), Vector2(x1 - 14, y0), Vector2(x1, top), Vector2(x1 - 14, y1), Vector2(x0 + 14, y1), Vector2(x0, top)])
	draw_colored_polygon(pts, S.PLATE_FILL)
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, S.GOLD, 2.0, true)
	var inset := PackedVector2Array([Vector2(x0 + 17, y0 + 4), Vector2(x1 - 17, y0 + 4), Vector2(x1 - 6, top), Vector2(x1 - 17, y1 - 4), Vector2(x0 + 17, y1 - 4), Vector2(x0 + 6, top), Vector2(x0 + 17, y0 + 4)])
	draw_polyline(inset, Color(S.GOLD_DIM, 0.8), 1.0, true)
	for side in [-1.0, 1.0]:
		var tip := Vector2(cx + side * (plate_w / 2.0 + 10.0), top)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -5), tip + Vector2(5, 0), tip + Vector2(0, 5), tip + Vector2(-5, 0)]), S.GOLD_BRIGHT)
		draw_line(tip + Vector2(side * 7.0, 0), tip + Vector2(side * 30.0, 0), S.GOLD, 1.5, true)
	if crest == "tree":
		_tree_crest(Vector2(cx, y0 - 1.0))
	elif crest == "power":
		_power_crest(Vector2(cx, y0 - 22.0))

## A small fir with a smaller one on each side, standing on a short line, over the plate.
func _tree_crest(base: Vector2) -> void:
	var firs := [[0.0, 18.0, 1.0], [-17.0, 11.0, 0.7], [17.0, 11.0, 0.7]]
	for fir in firs:
		var x: float = base.x + fir[0]
		var h: float = fir[1]
		var wide: float = h * 0.34
		for tier in 3:
			var y_top := base.y - h + tier * h * 0.28
			var y_bot := base.y - h * 0.18 - (2 - tier) * h * 0.14
			draw_colored_polygon(PackedVector2Array([Vector2(x, y_top), Vector2(x + wide * (0.55 + tier * 0.25), y_bot), Vector2(x - wide * (0.55 + tier * 0.25), y_bot)]), S.GOLD)
		draw_line(Vector2(x, base.y - h * 0.2), Vector2(x, base.y), S.GOLD, 2.0)
	draw_line(base + Vector2(-26, 0), base + Vector2(26, 0), S.GOLD_MID, 1.5, true)

## A ring with the power glyph, wings at its sides, standing on the plate (the Quit card).
func _power_crest(c: Vector2) -> void:
	var r := 24.0
	for side in [-1.0, 1.0]:
		draw_polyline(PackedVector2Array([c + Vector2(side * (r + 4.0), 6.0), c + Vector2(side * (r + 20.0), 2.0), c + Vector2(side * (r + 34.0), 10.0)]), S.GOLD, 1.5, true)
		draw_circle(c + Vector2(side * (r + 36.0), 10.0), 2.0, S.GOLD_BRIGHT)
	draw_circle(c, r, S.PLATE_FILL)
	draw_arc(c, r, 0.0, TAU, 40, S.GOLD, 2.0, true)
	draw_arc(c, r - 4.0, 0.0, TAU, 40, Color(S.GOLD_DIM, 0.9), 1.0, true)
	S.glyph(self, "power", c, 24.0, S.GOLD_BRIGHT, 2.5)

