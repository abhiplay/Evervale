extends Node
## The music (autoloaded as Music). It looks at which scene is on and plays that scene's piece (data/music.json), so no scene has to
## ask for it. The same piece goes on from scene to scene; another one fades in while the old one fades out. It steps back while
## people talk, and goes on while the game is paused.

const DATA := "res://data/music.json"
const PIECE := "res://assets/audio/music/%s.res"
const BUS := &"Music"
## How loud it is under a scene, and under a conversation (a share of the piece's full level).
const LEVEL := 0.6
const TALK_LEVEL := 0.35
const FADE := 2.5
const DUCK := 0.8
## The sound of a new game (tools/compose_begin.mjs), how loud it is, and when the scene's piece comes in under its last chord.
const BEGIN := "res://assets/audio/begin.wav"
const BEGIN_LEVEL := 0.85
const BEGIN_HOLDS := 5.5
## The sounds of the story's tense moments (tools/compose_story_sounds.mjs), and how long the pieces stay quiet under each.
const TENSE := "res://assets/audio/story/%s.wav"
const TENSE_HOLDS := {"dread": 9.0, "shock": 4.0, "unease": 3.0, "release": 7.0}

## The piece that plays now, or is on its way in; "" is quiet.
var piece := ""
var _scenes := {}
var _nights := {}
var _players := {}
var _loading := ""
var _talking := false
var _duck := LEVEL
var _shown: Node
## Seconds the pieces still wait for the sound of a new game or of a scene.
var _held := 0.0
var _tense: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_scenes = data.scenes
	_nights = data.night
	get_node("/root/HudEvents").dialogue_changed.connect(func(is_open: bool): _talking = is_open)


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != null: # null for the moment between two scenes: the piece goes on
		if scene != _shown:
			_shown = scene
			_let_go()
			_talking = false
		play(piece_for(scene))
	_arrive()
	_held = maxf(_held - delta, 0.0)
	_duck = move_toward(_duck, TALK_LEVEL if _talking else LEVEL, delta * (LEVEL - TALK_LEVEL) / DUCK)
	for id in _players.keys():
		var player: AudioStreamPlayer = _players[id]
		var share: float = move_toward(player.get_meta("share"), 1.0 if id == piece and _held == 0.0 else 0.0, delta / FADE)
		player.set_meta("share", share)
		player.volume_linear = share * _duck
		if share == 0.0 and id != piece:
			_players.erase(id)
			player.queue_free()


## A new game begins: its sound plays over the change of scenes, and the first piece fades in as it dies away.
func begin_story() -> void:
	var player := AudioStreamPlayer.new()
	player.name = "Begin"
	player.stream = load(BEGIN)
	player.bus = BUS
	player.volume_linear = BEGIN_LEVEL
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	_held = BEGIN_HOLDS


## The pieces fade out for a while: a scene has a sound of its own.
func hush(seconds: float) -> void:
	_held = maxf(_held, seconds)


## A tense moment: its sound, and the pieces fade out under it. A new one takes the place of the last. A line of a talk asks for it with
## "tense" (SceneDialogue), a scene by calling this.
func tense(id: String) -> void:
	_let_go()
	_tense = AudioStreamPlayer.new()
	_tense.name = "Tense"
	_tense.stream = load(TENSE % id)
	_tense.bus = &"Sound"
	_tense.process_mode = Node.PROCESS_MODE_PAUSABLE
	_tense.set_meta("id", id)
	add_child(_tense)
	_tense.finished.connect(_tense.queue_free)
	_tense.play()
	hush(TENSE_HOLDS[id])


## Fades out what is left of the last one.
func _let_go() -> void:
	if is_instance_valid(_tense) and not _tense.is_queued_for_deletion():
		_tense.name = "TenseBefore"
		var out := _tense.create_tween()
		out.tween_property(_tense, "volume_linear", 0.0, 0.5)
		out.tween_callback(_tense.queue_free)
	_tense = null


## The piece for a scene: its night piece while the scene has its night on.
func piece_for(scene: Node) -> String:
	var id := scene.scene_file_path.get_file().get_basename()
	if _nights.has(id) and scene.has_node("NightTint"):
		return _nights[id]
	return _scenes.get(id, "")


func play(id: String) -> void:
	if id == piece:
		return
	piece = id
	if id != "" and not _players.has(id):
		_loading = id
		ResourceLoader.load_threaded_request(PIECE % id)


## Starts the piece that was asked for, once it has been read from the disk (the game does not wait for it).
func _arrive() -> void:
	if _loading == "":
		return
	var state := ResourceLoader.load_threaded_get_status(PIECE % _loading)
	if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if state == ResourceLoader.THREAD_LOAD_LOADED:
		var stream: AudioStream = ResourceLoader.load_threaded_get(PIECE % _loading)
		if _loading == piece and not _players.has(piece):
			var player := AudioStreamPlayer.new()
			player.name = "Piece_" + piece
			player.stream = stream
			player.bus = BUS
			player.volume_linear = 0.0
			player.set_meta("share", 0.0)
			add_child(player)
			player.play()
			_players[piece] = player
	_loading = ""
