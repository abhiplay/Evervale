extends CanvasLayer
## The stars over the campground (S12, A Night Under Canvas): Amelia finds three pictures in them, and Oliver joins each one up, star by star.
## Click the next star, or press E to join it; the next one shines a little brighter, so nobody can be stuck. Escape leaves, and what is
## joined so far is kept for as long as the game is open. No class_name; load it by path. side_quests.gd opens it and waits for finished.

## True when all three are joined, false when he has left.
signal finished(done: bool)

## Each picture: its name, what Amelia says when it is found, and its stars in order, on a sheet of 960 x 540.
const SHAPES := [
	{"name": "The Heron", "says": "There. Long legs, long beak. He has been fishing up there the whole time.",
		"stars": [[96, 196], [168, 176], [214, 190], [222, 246], [292, 268], [334, 318], [268, 312], [262, 392]]},
	{"name": "The Open Gate", "says": "A gate, and somebody has left it open. I like that. Nobody is late, then.",
		"stars": [[414, 356], [418, 214], [476, 158], [540, 210], [546, 352], [612, 382], [606, 236], [540, 210]]},
	{"name": "The Sleeping Cat", "says": "And that is Coco. Do not tell her she is only nine stars. She will want more.",
		"stars": [[878, 322], [846, 252], [790, 226], [728, 238], [700, 206], [676, 250], [688, 306], [752, 336], [878, 322]]},
]
const SKY_TOP := Color(0.03, 0.05, 0.15)
const SKY_LOW := Color(0.13, 0.13, 0.3)
const STAR := Color(1.0, 0.96, 0.82)
const LINE := Color(0.78, 0.84, 1.0, 0.8)
const NEAR := 30.0

## Joined so far: the picture he is at, and how many of its stars. Kept between visits.
static var _shape := 0
static var _joined := 0

var _board: Control
var _title: Label
var _words: Label
var _keys: Label
var _time := 0.0
var _dust: Array[Vector3] = []
var _over := false


## Every line the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	return SHAPES.map(func(shape): return [shape.name, shape.says])


## Forgets what is joined.
static func start_again() -> void:
	_shape = 0
	_joined = 0


func _ready() -> void:
	layer = 21
	HudEvents.screen_open = true
	var random := RandomNumberGenerator.new()
	random.seed = 12
	for i in 170:
		_dust.append(Vector3(random.randf(), random.randf(), random.randf()))
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.draw.connect(_draw_sky)
	_board.gui_input.connect(_on_click)
	add_child(_board)
	_title = _line(26, 26)
	_words = _line(-104, 20)
	_keys = _line(-40, 15)
	_keys.modulate.a = 0.75
	_keys.text = "Click the brightest star, or press E, to join it        Esc  Leave"
	_say()


func _exit_tree() -> void:
	HudEvents.screen_open = false


func _line(y: float, size: int) -> Label:
	var label := UiKit.label(size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_preset(Control.PRESET_TOP_WIDE if y >= 0.0 else Control.PRESET_BOTTOM_WIDE)
	label.offset_left = 60
	label.offset_right = -60
	label.offset_top = y
	label.offset_bottom = y + 34.0
	_board.add_child(label)
	return label


func _say() -> void:
	if _joined > 0 or _shape == 0:
		_title.text = "" if _shape >= SHAPES.size() else "The stars over the camp"
	else:
		_title.text = SHAPES[_shape - 1].name
	_words.text = "Amelia: " + (SHAPES[_shape - 1].says if _shape > 0 and _joined == 0 else ("Start with that one. Now follow my finger." if _shape == 0 else "And from there..."))


func _process(delta: float) -> void:
	_time += delta
	_board.queue_redraw()


## Where a star of the sheet is on this screen.
func _at(star: Array) -> Vector2:
	var fit := minf(_board.size.x / 960.0, _board.size.y / 540.0)
	return _board.size / 2.0 + (Vector2(star[0], star[1]) - Vector2(480, 270)) * fit


## The star to join next, or null when all are.
func next_star() -> Variant:
	return null if _shape >= SHAPES.size() else SHAPES[_shape].stars[_joined]


## Joins the next star.
func join() -> void:
	if _over or _shape >= SHAPES.size():
		return
	_joined += 1
	if _joined >= SHAPES[_shape].stars.size():
		_shape += 1
		_joined = 0
	_say()
	if _shape >= SHAPES.size():
		_over = true
		_keys.text = "E  Close the sketchbook"


func _on_click(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _over:
		_leave(true)
	elif event.position.distance_to(_at(next_star())) < NEAR * maxf(1.0, _board.size.y / 540.0):
		join()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _over:
			_leave(true)
		else:
			join()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave(_over)


func _leave(done: bool) -> void:
	set_process_input(false)
	if done:
		start_again()
	finished.emit(done)


func _draw_sky() -> void:
	var size := _board.size
	_board.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([SKY_TOP, SKY_TOP, SKY_LOW, SKY_LOW]))
	for d in _dust:
		_board.draw_circle(Vector2(d.x * size.x, d.y * size.y), 0.6 + d.z * 0.8, Color(1, 1, 1, 0.18 + 0.2 * d.z + 0.08 * sin(_time * (0.6 + d.z) + d.x * 40.0)))
	for s in SHAPES.size():
		var stars: Array = SHAPES[s].stars
		var joined := stars.size() if s < _shape else (_joined if s == _shape else 0)
		for i in range(1, joined):
			_board.draw_line(_at(stars[i - 1]), _at(stars[i]), LINE, 2.0, true)
		for i in stars.size():
			_draw_star(_at(stars[i]), 3.4 if i < joined else 2.6, 0.95 if i < joined else 0.6)
	var next = next_star()
	if next != null:
		var beat := 0.5 + 0.5 * sin(_time * 4.0)
		_draw_star(_at(next), 4.6 + beat * 1.6, 1.0)
		_board.draw_arc(_at(next), 13.0 + beat * 4.0, 0.0, TAU, 32, Color(STAR, 0.5), 1.4, true)


func _draw_star(at: Vector2, size: float, alpha: float) -> void:
	_board.draw_circle(at, size * 2.6, Color(STAR, alpha * 0.12))
	_board.draw_circle(at, size, Color(STAR, alpha))
	for way in [Vector2.RIGHT, Vector2.DOWN]:
		_board.draw_line(at - way * size * 2.4, at + way * size * 2.4, Color(STAR, alpha * 0.5), 1.0, true)
