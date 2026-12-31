extends CanvasLayer
## The way from the title into a new story: the picture goes black under the sound of a new game (Music.begin_story), and the first scene appears
## on its great chord. It sits above the scenes, so it lives through the change from one to the other, and then goes. No class_name: loaded by path in
## start_screen.gd.
## Between the black and the scene comes the opening film. It is a trial: with FILM = "" the first scene appears on the chord, as before.

const FILM := "res://scripts/cutscenes/opening_film.gd"

const BLACK_SECONDS := 1.7
## The scene is put in as soon as all is black (it takes about a second to build), stands still behind the curtain, and appears on the chord.
## tools/compose_begin.mjs: REVEAL.
const CHANGE_AT := 1.8
const REVEAL := 3.2
const APPEAR_SECONDS := 1.6

var _scene := ""
var _started := 0
var _changed := false
var _shown_for := 0.0
## Tests that only want the first scene turn the film off.
static var with_film := true
var _film: CanvasLayer
var _black := ColorRect.new()


func _init(scene: String) -> void:
	name = "StoryCurtain"
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_scene = scene


func _ready() -> void:
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black) # it takes the clicks while it is here
	ResourceLoader.load_threaded_request(_scene)
	if FILM != "" and with_film:
		_film = load(FILM).new() # it reads its pictures from the disk meanwhile
	_started = Time.get_ticks_msec()


func _process(delta: float) -> void:
	# The true time, as the sound has it: after a slow frame the game's own delta is cut short.
	var time := (Time.get_ticks_msec() - _started) / 1000.0
	if not _changed:
		_black.color.a = smoothstep(0.0, BLACK_SECONDS, time)
		if time >= CHANGE_AT and ResourceLoader.load_threaded_get_status(_scene) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_changed = true
			get_tree().paused = true
			get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(_scene))
			if _film != null:
				get_tree().root.add_child(_film)
		return
	if time < REVEAL or get_tree().current_scene == null:
		return
	if _shown_for == 0.0:
		if _film != null: # the scene stands still behind the film, until that melts away
			_film.finished.connect(get_tree().set_pause.bind(false))
			_film.begin()
		else:
			get_tree().paused = false
	_shown_for += minf(delta, 0.05) # a slow first frame must not swallow the fade
	_black.color.a = 1.0 - smoothstep(0.0, APPEAR_SECONDS, _shown_for)
	if _shown_for >= APPEAR_SECONDS:
		queue_free()
