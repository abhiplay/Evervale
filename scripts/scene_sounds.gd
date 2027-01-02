extends Node
## What a place sounds like (autoloaded as SceneSounds): the loops of a scene (water, birds, a fire), a call now and then (an owl), his
## steps on its ground, its doors, the pets, and a few moments of the story. Like the music it watches which scene is on, so no scene
## has to ask for anything: data/scene_sounds.json says what is heard where. A sound is assets/audio/world/<name>.res, or
## <name>_1.res, <name>_2.res ... for one that has several takes; tools/cut_sounds.mjs cuts them. All on the Sound volume.

const DATA := "res://data/scene_sounds.json"
const FOLDER := "res://assets/audio/world/"
const BUS := &"Sound"
const FADE := 1.6
## The loops step back while people talk.
const TALK_LEVEL := 0.55
const DUCK := 0.8
## Seconds between two steps at the usual pace.
const STEP := 0.4
const VOICES := 6
## How loud the birds are on a new morning, heard in the house.
const MORNING := 0.5

## The loops that are on or on their way in: name -> how loud.
var loops := {}
## The last single sound, and how many there have been (for the tests).
var last := ""
var count := 0
var _data := {}
var _takes := {}
var _players := {}
var _voices: Array[AudioStreamPlayer] = []
var _voice := 0
var _scene_id := 0
var _scene := ""
var _next := {}
var _step := 0.0
var _take := -1
var _talking := false
var _duck := 1.0
var _flags := {}
var _missions := 0
var _night := false
## The birds of a new day: heard in the house from the moment he wakes until he goes out (morning()).
var _morning := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		_voices.append(player)
	get_node("/root/HudEvents").dialogue_changed.connect(_on_talk)


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.get_instance_id() != _scene_id: # null for the moment between two scenes: the sounds go on
		_enter(scene)
	if scene != null and scene.has_node("NightTint") != _night: # it has got dark, or light, while he is here
		_set_loops(scene)
	for id in loops:
		if not _players.has(id):
			_begin(id)
	_duck = move_toward(_duck, TALK_LEVEL if _talking else 1.0, delta * (1.0 - TALK_LEVEL) / DUCK)
	for id in _players.keys():
		var player: AudioStreamPlayer = _players[id]
		var level: float = move_toward(player.get_meta("level"), loops.get(id, 0.0), delta / FADE)
		player.set_meta("level", level)
		player.volume_linear = level * _duck
		if level == 0.0 and not loops.has(id):
			_players.erase(id)
			player.queue_free()
	if scene == null or get_tree().paused:
		return
	_call_now_and_then(delta)
	_walk(scene, delta)
	_watch_story()


## A new scene: its loops, the door between the two, and the first wait for its calls.
func _enter(scene: Node) -> void:
	_scene_id = scene.get_instance_id()
	var before := _scene
	_scene = scene.scene_file_path.get_file().get_basename()
	_talking = false
	_step = 0.0
	if _data.buildings.get(_scene, "") != "home":
		_morning = false
	_set_loops(scene)
	_next = {}
	for id in _data.calls.get(_scene, []):
		_next[id] = _wait_for(id) * _rng.randf_range(0.2, 0.7)
	var from: String = _data.buildings.get(before, "")
	var to: String = _data.buildings.get(_scene, "")
	if before != "" and from != to:
		play("chime" if from in _data.chimes or to in _data.chimes else "door", 0.8)


## The loops of the scene, by day or by night.
func _set_loops(scene: Node) -> void:
	_night = scene.has_node("NightTint")
	loops = {}
	var wanted: Dictionary = _data.night[_scene] if _night and _data.night.has(_scene) else _data.loops.get(_scene, {})
	for id in wanted:
		loops[id] = float(wanted[id]) * float(_data.soften.get(id, 1.0))
	if _morning:
		loops["forest"] = MORNING


## He wakes up: birds outside the window.
func morning() -> void:
	_morning = true
	loops["forest"] = MORNING


func _begin(id: String) -> void:
	var player := AudioStreamPlayer.new()
	player.name = "Loop_" + id
	player.stream = load(FOLDER + "loop_%s.res" % id)
	player.bus = BUS
	player.volume_linear = 0.0
	player.set_meta("level", 0.0)
	add_child(player)
	player.play(_rng.randf() * player.stream.get_length())
	_players[id] = player


## Plays a single sound; one with several takes never plays the same one twice running.
func play(id: String, loud: float = 1.0) -> void:
	var takes := _takes_of(id)
	if takes.is_empty():
		push_error("[SceneSounds] There is no sound '%s'." % id)
		return
	var at := _rng.randi() % takes.size()
	if at == _take and takes.size() > 1:
		at = (at + 1) % takes.size()
	_take = at
	last = id
	count += 1
	var player := _voices[_voice]
	_voice = (_voice + 1) % VOICES
	player.stream = takes[at]
	player.volume_linear = loud
	player.play()


func _takes_of(id: String) -> Array:
	if not _takes.has(id):
		_takes[id] = []
		if ResourceLoader.exists(FOLDER + id + ".res"):
			_takes[id].append(load(FOLDER + id + ".res"))
		var n := 1
		while ResourceLoader.exists(FOLDER + "%s_%d.res" % [id, n]):
			_takes[id].append(load(FOLDER + "%s_%d.res" % [id, n]))
			n += 1
	return _takes[id]


## How long until a call comes again: around the seconds the data gives it.
func _wait_for(id: String) -> float:
	return float(_data.every.get(id, 40)) * _rng.randf_range(0.6, 1.5)


func _call_now_and_then(delta: float) -> void:
	for id in _next:
		_next[id] -= delta
		if _next[id] <= 0.0:
			_next[id] = _wait_for(id)
			if not _talking:
				play(id, _rng.randf_range(0.45, 0.8))


## His steps: heard while he really moves, on the ground of the scene, a little faster with the walking pace.
func _walk(scene: Node, delta: float) -> void:
	var player = scene.get("player")
	if not player is CharacterBody2D or not _data.ground.has(_scene):
		return
	if player.velocity.length() < 5.0 or player.get_position_delta().length() < 0.2:
		_step = minf(_step, STEP * 0.3)
		return
	_step -= delta * lerpf(1.0, HudEvents.walk_multiplier(), 0.5)
	if _step <= 0.0:
		_step = STEP
		play("step_" + _data.ground[_scene], _rng.randf_range(0.75, 1.0))


## Talk quietens the loops; a pet that is petted answers.
func _on_talk(is_open: bool) -> void:
	if is_open and not _talking:
		var scene := get_tree().current_scene
		var near = scene.get("nearby") if scene != null else null
		var pet: String = near.get("id", "") if near is Dictionary else ""
		if _data.pets.has(pet):
			var says: Array = _data.pets[pet]
			play(says[_rng.randi() % says.size()], 0.8)
	_talking = is_open


## Moments of the story: a flag of the save that is set while he plays (a lock opens, a picture is taken), and a mission that is done.
## A save that is loaded is only taken note of.
func _watch_story() -> void:
	var state: Dictionary = SaveSystem.state
	var world: Dictionary = state.world_state
	var fresh: bool = not is_same(state, get_meta("state", {}))
	if fresh:
		set_meta("state", state)
		_missions = state.completed_missions.size()
	for flag in _data.flags:
		var on: bool = world.get(flag, false) == true
		if on and not fresh and not _flags.get(flag, false):
			play(_data.flags[flag])
		_flags[flag] = on
	if state.completed_missions.size() > _missions and not fresh:
		HudEvents.menu_sound.emit("complete")
	_missions = state.completed_missions.size()
