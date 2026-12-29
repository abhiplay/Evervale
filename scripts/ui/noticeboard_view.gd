class_name NoticeboardView
extends Control
## The village noticeboard up close, with four notices to read at once: over the darkened scene, until the next press. SceneDialogue
## shows it (read_board), so it takes the same keys, clicks and taps as a line. The pictures: assets/ui/noticeboard/.

const ART := "res://assets/ui/noticeboard/%s.webp"
const HIGH := 520.0
const INK := Color("#3b2714")
const INK_SOFT := Color("#7a4a14")
## The free parchment of each notice, as shares of the picture: all of it on the plain board, and beside the drawing on the everyday one.
const PLAIN := [Rect2(0.108, 0.183, 0.362, 0.275), Rect2(0.526, 0.183, 0.35, 0.275), Rect2(0.108, 0.538, 0.362, 0.297), Rect2(0.526, 0.538, 0.362, 0.297)]
const BESIDE := [Rect2(0.276, 0.183, 0.196, 0.275), Rect2(0.69, 0.183, 0.196, 0.275), Rect2(0.276, 0.538, 0.196, 0.297), Rect2(0.692, 0.538, 0.204, 0.297)]

var board: TextureRect


## `picture`: "everyday" (with drawings) or "plain". `notices`: up to four of {title, text, note}; the note is small and slanted.
func _init(picture: String, notices: Array) -> void:
	name = "NoticeboardView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.03, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	board = UiKit.picture(load(ART % picture))
	board.name = "Board"
	board.size = Vector2(HIGH * 1.5, HIGH)
	add_child(board)
	var spots: Array = BESIDE if picture == "everyday" else PLAIN
	for i in mini(notices.size(), spots.size()):
		_write(notices[i], Rect2(spots[i].position * board.size, spots[i].size * board.size))


func _write(notice: Dictionary, where: Rect2) -> void:
	var column := VBoxContainer.new()
	column.name = "Notice"
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(column)
	column.position = where.position
	column.size = where.size
	for part in [["title", 18, UiKit.bold_font(), INK], ["text", 16, UiKit.font(), INK], ["note", 14, UiKit.italic_font(), INK_SOFT]]:
		var words := str(notice.get(part[0], ""))
		if words == "":
			continue
		var label := UiKit.label(part[1], part[3])
		label.text = words
		label.add_theme_font_override("font", part[2])
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		label.add_theme_constant_override("line_spacing", 0)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(label)


## Fills the screen with the board in the middle.
func lay_out(view: Vector2) -> void:
	position = Vector2.ZERO
	size = view
	board.position = (view - board.size) / 2.0
