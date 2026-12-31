extends Control
## The ornate panel of the title screen (see title_style.gd): fill, double gold line, corner brackets, a bottom ornament, and the
## title plate (with a crest above it) straddling the top edge. `top` is where the panel's top edge is, leaving room above it for
## the plate's upper half and the crest. The title is a Label child (title_label) centred in the plate.

const S := preload("res://scripts/ui/title_style.gd")
## Painted gold work (docs/art_requests/ui/ui_pieces.png).
const CORNER := preload("res://assets/ui/title/corner.png")
const ORNAMENT := preload("res://assets/ui/title/ornament.png")
const CREST_TREE := preload("res://assets/ui/title/crest_tree.png")
const CREST_POWER := preload("res://assets/ui/title/crest_power.png")
const CORNER_SIZE := 66.0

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

## The painted bracket at a corner, its ivy inside the panel. (sx, sy) point into the panel.
func _corner(p: Vector2, sx: float, sy: float) -> void:
	draw_set_transform(p - Vector2(sx, sy) * 3.0, 0.0, Vector2(sx, sy))
	draw_texture_rect(CORNER, Rect2(0, 0, CORNER_SIZE, CORNER_SIZE), false)
	draw_set_transform(Vector2.ZERO)

func _bottom_ornament(p: Vector2) -> void:
	_centred(ORNAMENT, p, 28.0)

## A picture that high, with its middle at a point.
func _centred(art: Texture2D, middle: Vector2, high: float) -> void:
	var area := Vector2(art.get_width() * high / art.get_height(), high)
	draw_texture_rect(art, Rect2(middle - area / 2.0, area), false)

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
		_centred(CREST_TREE, Vector2(cx, y0 - 10.0), 26.0)
	elif crest == "power":
		_centred(CREST_POWER, Vector2(cx, y0 - 22.0), 46.0)
