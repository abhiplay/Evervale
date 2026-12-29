extends Control
## A look at every character of the game (open tools/character_preview.tscn and press F6). Everyone walks and turns through their
## directions. Click a person to see them large in every direction; click again or press Esc to go back. Space: stand or walk.
## Arrow keys: everyone faces that way; Tab: turning by themselves again. Not part of the game.

const LEADS := {"Oliver": ["oliver", 1.30], "Amelia": ["character", 1.0], "Evelyn": ["evelyn", 1.0], "Hooded woman": ["hooded_woman", 1.352]}
const PEOPLE := {
	"Henry": "henry_collins", "Rose": "rose_west", "Elder Ashby": "ashby", "Townsman": "townsman", "Townswoman": "townswoman",
	"Guest 1": "cafe_guest_1", "Guest 2": "cafe_guest_2", "Browser": "bookshop_browser", "Customer": "florist_customer",
	"Reader 1": "library_reader_1", "Reader 2": "library_reader_2",
}
const TURN := [Vector2.DOWN, Vector2(1, 1), Vector2.RIGHT, Vector2(1, -1), Vector2.UP, Vector2(-1, -1), Vector2.LEFT, Vector2(-1, 1)]
const TURN_SECONDS := 1.6
const SMALL := 165.0
const LARGE := 200.0

var _walking := true
var _held := Vector2.ZERO
var _time := 0.0
var _single := ""
var _board: Control
## Figure -> the direction it always shows (large view), or zero to turn with the others.
var _figures := {}


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	_show_all()


func _clear(title: String) -> void:
	if _board != null:
		_board.queue_free()
	_figures.clear()
	_board = Control.new()
	_board.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_board)
	var ground := ColorRect.new()
	ground.color = Color("#8d7a68")
	ground.size = Vector2(960, 540)
	ground.mouse_filter = MOUSE_FILTER_IGNORE
	_board.add_child(ground)
	_text(title, Vector2(480, 8), 18)


func _text(words: String, at: Vector2, size_px: int) -> void:
	var label := UiKit.label(size_px)
	label.text = words
	_board.add_child(label)
	label.position = at - Vector2(label.get_minimum_size().x / 2.0, 0)


func _show_all() -> void:
	_single = ""
	_clear("Click a character to see every direction.  Space: stand or walk.  Arrows: turn.  Tab: turn by themselves.")
	var names := LEADS.keys() + PEOPLE.keys() + ["Walter Brooks", "Charlie"]
	for i in names.size():
		var at := Vector2(56 + i % 9 * 106, 240 + i / 9 * 245)
		_add(names[i], at, SMALL, Vector2.ZERO)
		_text(names[i], at + Vector2(0, 16), 14)


func _show_one(who: String) -> void:
	_single = who
	_clear(who + "   (click or Esc: back)")
	var ways: Array = TURN if LEADS.has(who) else [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
	if who == "Walter Brooks":
		ways = [Vector2.DOWN]
	if who == "Charlie":
		# His four directions, and below them lying down and a belly rub.
		ways += [Vector2.INF, Vector2.INF]
	for i in ways.size():
		var columns := 4 if ways.size() > 1 else 1
		var at := Vector2(960.0 / columns * (i % columns + 0.5), 260 + i / 4 * 250 if ways.size() > 4 else 380)
		var figure := _add(who, at, LARGE if ways.size() > 4 else 320.0, ways[i])
		if i == 5 and who == "Charlie":
			figure.animation_finished.connect(figure.belly_rub)
			figure.belly_rub()


func _add(who: String, at: Vector2, height: float, way: Vector2) -> Node2D:
	var figure: Node2D
	if LEADS.has(who):
		var lead := CharacterSprite.new()
		lead.animations_path = "res://data/%s_animations.json" % LEADS[who][0]
		lead.character_scale = height / PlayerCharacter.HEIGHT * LEADS[who][1]
		figure = lead
	elif PEOPLE.has(who):
		var person := NpcSprite.new()
		person.sheet_base = "res://assets/characters/npcs/" + PEOPLE[who]
		person.figure_height = height * 0.94
		figure = person
	elif who == "Charlie":
		var dog := DogSprite.new()
		dog.oliver_height = height * 1.05 if height == SMALL else height * 1.55
		figure = dog
	else:
		var angler := Angler.new()
		angler.figure_scale = height / PlayerCharacter.HEIGHT * Angler.FIGURE_SCALE
		angler.float_at *= angler.figure_scale / 0.4
		figure = angler
	figure.position = at
	_board.add_child(figure)
	_figures[figure] = way
	return figure


func _process(delta: float) -> void:
	_time += delta
	var turning: Vector2 = _held if _held != Vector2.ZERO else TURN[int(_time / TURN_SECONDS) % 8]
	for figure in _figures:
		var way: Vector2 = _figures[figure] if _figures[figure] != Vector2.ZERO else turning
		if figure is CharacterSprite:
			if _walking:
				figure.update_movement(way.normalized())
			else:
				figure.face(way)
		elif figure is DogSprite:
			if _figures[figure] == Vector2.INF:
				continue
			if _walking:
				figure.walk(way)
			else:
				figure.stand(way)
		elif figure is NpcSprite:
			# Four directions: a slanted way shows the side.
			if way.x != 0.0:
				way = Vector2(way.x, 0)
			if _walking and figure.sprite_frames.has_animation("walk_down"):
				figure.walk(way)
			else:
				figure.face(way)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _single != "":
			_show_all()
			return
		var names := LEADS.keys() + PEOPLE.keys() + ["Walter Brooks", "Charlie"]
		var spot: Vector2 = event.position
		var i := clampi(int((spot.x - 3.0) / 106.0), 0, 8) + (9 if spot.y > 270 else 0)
		if i < names.size():
			_show_one(names[i])
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: _show_all()
			KEY_SPACE: _walking = not _walking
			KEY_TAB: _held = Vector2.ZERO
			KEY_LEFT: _held = Vector2.LEFT
			KEY_RIGHT: _held = Vector2.RIGHT
			KEY_UP: _held = Vector2.UP
			KEY_DOWN: _held = Vector2.DOWN
		get_viewport().set_input_as_handled()
