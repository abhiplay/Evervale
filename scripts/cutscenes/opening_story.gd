extends CanvasLayer
## The opening film, after the owner's storyboard: twelve paintings in half a minute. Amelia and Oliver leave the city, find the town, and come home.
## It plays over the first scene, which stands still behind it (scripts/ui/story_curtain.gd puts it in), and then melts into it.
## Every painting has a map of near and far (tools/make_story_maps.gd), so the camera moves into it and not only over it (shot.gdshader).
## No class_name: loaded by path.

signal finished

const ART := "res://assets/cutscenes/story/%s.webp"
const MAP := "res://assets/cutscenes/story/%s_map.png"
const SHOT := "res://scripts/cutscenes/shot.gdshader"
const RAYS := "res://scripts/cutscenes/sun_rays.gdshader"
const SOUNDS := "res://assets/audio/world/%s.res"
const ENGINE := "res://assets/audio/cutscenes/engine.wav"
## A line that has been recorded: <name>.wav or .mp3, with <name>.json from tools/make_lip_track.mjs, which says how the mouth goes.
const VOICES := "res://assets/audio/cutscenes/voices/"
const LOGO := "res://assets/ui/evervale_logo.webp"

const SIZE := Vector2(1672, 941)
const VIEW := Vector2(960, 540)

## The storyboard. `zoom` and `look` (from the middle, in the painting's pixels) go from the first value to the second while the shot is on; `shift`
## is how much the near things move meanwhile. `melt`: the seconds in which the shot comes up over the last one; without it, it is a cut.
## `road`: how fast the trees go by. `spots`: hair and the like, [x, y, half width, half height, way x, way y, how fast], in shares of the picture.
const SHOTS := [
	{"name": "city", "length": 2.0, "zoom": [1.04, 1.12], "look": [Vector2(-40, 10), Vector2(30, 16)], "shift": Vector2(-0.009, -0.008),
		"clouds": 0.42},
	{"name": "ask", "length": 2.0, "who": "Oliver", "line": "Do you think we made the right choice?", "melt": 0.45, "road": 1.0,
		"zoom": [1.05, 1.09], "look": [Vector2(-30, -8), Vector2(-6, -8)], "shift": Vector2(-0.014, 0.0),
		"spots": [[0.62, 0.62, 0.08, 0.3, 0.0025, 0.001, 2.3], [0.95, 0.5, 0.08, 0.3, 0.004, 0.0, 2.9], [0.15, 0.32, 0.06, 0.25, 0.002, 0.0, 3.1]]},
	{"name": "hopeful", "length": 3.0, "who": "Amelia", "line": "I think so… a quieter life, closer to nature…", "road": 0.9,
		"zoom": [1.06, 1.13], "look": [Vector2(20, -10), Vector2(50, -26)], "shift": Vector2(0.02, 0.0),
		"spots": [[0.3, 0.5, 0.07, 0.35, 0.004, 0.001, 2.1], [0.8, 0.65, 0.09, 0.3, 0.004, 0.001, 2.7]]},
	{"name": "relief", "length": 2.0, "who": "Oliver", "line": "…and a place we can truly call home.", "road": 1.0,
		"zoom": [1.05, 1.1], "look": [Vector2(-20, -10), Vector2(6, -22)], "shift": Vector2(-0.016, 0.0),
		"spots": [[0.26, 0.35, 0.05, 0.3, 0.003, 0.0, 2.9], [0.63, 0.24, 0.04, 0.2, 0.002, 0.0, 3.3]]},
	{"name": "country", "length": 3.0, "melt": 0.4, "zoom": [1.03, 1.1], "look": [Vector2(0, 0), Vector2(0, 20)], "shift": Vector2(0.0, 0.02)},
	{"name": "sign", "length": 2.0, "melt": 0.3, "zoom": [1.04, 1.1], "look": [Vector2(-20, 0), Vector2(20, -6)], "shift": Vector2(-0.02, 0.0)},
	{"name": "valley", "length": 3.0, "who": "Amelia", "line": "Wow… it’s beautiful.", "melt": 0.4, "zoom": [1.14, 1.03],
		"look": [Vector2(40, 10), Vector2(0, 0)], "shift": Vector2(0.02, 0.01), "clouds": 0.2},
	{"name": "sure", "length": 2.0, "who": "Oliver", "line": "This feels right… Evervale it is.", "road": 0.8,
		"zoom": [1.05, 1.09], "look": [Vector2(10, -10), Vector2(-10, -14)], "shift": Vector2(0.014, 0.0),
		"spots": [[0.51, 0.55, 0.06, 0.3, 0.004, 0.0, 2.2], [0.88, 0.5, 0.08, 0.35, 0.004, 0.0, 2.8], [0.1, 0.35, 0.05, 0.25, 0.002, 0.0, 3.1]]},
	{"name": "arrive", "length": 3.0, "melt": 0.4, "zoom": [1.03, 1.12], "look": [Vector2(0, 0), Vector2(0, -20)], "shift": Vector2(0.0, 0.02)},
	{"name": "pets", "length": 3.0, "road": 0.5, "zoom": [1.05, 1.11], "look": [Vector2(-30, -10), Vector2(30, -16)], "shift": Vector2(-0.024, 0.0),
		# The dog pants, and his ear and the cat's twitch.
		"spots": [[0.45, 0.53, 0.08, 0.13, 0.0, 0.007, 17.0], [0.21, 0.4, 0.06, 0.18, 0.002, 0.003, 5.1], [0.78, 0.47, 0.03, 0.09, 0.004, 0.0, 4.3], [0.41, 0.3, 0.12, 0.2, 0.0, 0.002, 8.5]]},
	{"name": "parked", "length": 2.0, "who": "Amelia", "line": "We’re home…", "zoom": [1.05, 1.11], "look": [Vector2(20, -10), Vector2(60, -26)],
		"shift": Vector2(0.014, 0.0), "spots": [[0.53, 0.5, 0.06, 0.3, 0.002, 0.0, 1.6], [0.86, 0.5, 0.06, 0.3, 0.002, 0.0, 1.9]]},
	{"name": "home", "length": 3.0, "melt": 0.45, "zoom": [1.04, 1.12], "look": [Vector2(0, 0), Vector2(0, -20)], "shift": Vector2(0.0, 0.02), "title": true},
]
## The faces that speak, in the painting's pixels: the mouth and the eyes from corner to corner (shot.gdshader tells the rest).
const FACES := {
	"hopeful": {"mouth": Vector4(881.7, 432.2, 1045, 375.8), "sag": 5.7, "head": [0.57, 0.3, 0.3, 0.5],
		"eye": [Vector4(780, 315, 862, 290.6), Vector4(951, 262.4, 1022, 236)],
		"lid_above": [Vector3(-18.5, -20.5, -13), Vector3(-18, -22, -16.5)], "lid_below": [Vector3(2.3, 0, -2), Vector3(0.4, 1.5, 2.5)]},
}
## The voice begins a little after the picture, and the shot stays a little after the voice.
const BEFORE_VOICE := 0.35
const AFTER_VOICE := 0.45
## How far the lips part at the loudest, in the painting's pixels.
const WIDE := 21.0
const BLINKS := [0.75, 3.1, 5.6]
## The film melts into the game; after Skip it goes faster.
const LEAVE := 1.2
const LEAVE_SKIPPED := 0.6
## The car's own shaking on the road, in the painting's pixels.
const SHAKE := 1.6

var time := 0.0
var length := 0.0
var skip: Button
## The shots of the storyboard whose paintings are here, with their `start`, `node` and `picture`.
var shots: Array[Dictionary] = []
var _running := false
var _leaving := 0.0
var _leave_seconds := LEAVE
var _stage := Node2D.new()
var _shade := TextureRect.new()
var _words := Label.new()
var _title := TextureRect.new()
var _soft: GradientTexture2D
var _cars: Array[Sprite2D] = []
var _sounds := {}
## Where the voices are: another place while a voice is tried out.
static var voices := VOICES


func _init() -> void:
	name = "OpeningFilm"
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	for each in SHOTS:
		if ResourceLoader.exists(ART % each.name):
			var shot: Dictionary = each.duplicate()
			shot.track = _track(shot)
			if not shot.track.is_empty():
				shot.length = maxf(shot.length, BEFORE_VOICE + shot.track.seconds + AFTER_VOICE)
			shot.start = length
			length += shot.length
			shots.append(shot)
	for path in _files():
		ResourceLoader.load_threaded_request(path)


## How the mouth goes with the voice of this shot; empty while it has none.
func _track(shot: Dictionary) -> Dictionary:
	var path: String = voices + shot.name + ".json"
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}


func _files() -> Array:
	return shots.map(func(shot): return ART % shot.name) + shots.map(func(shot): return MAP % shot.name)


func _ready() -> void:
	_soft = GradientTexture2D.new()
	_soft.gradient = Gradient.new()
	_soft.gradient.set_color(0, Color.WHITE)
	_soft.gradient.set_color(1, Color(1, 1, 1, 0))
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	_soft.width = 64
	_soft.height = 64
	_stage.position = VIEW / 2.0
	_stage.scale = Vector2.ONE * VIEW.x / SIZE.x
	add_child(_stage)
	for shot in shots:
		# A group is drawn as one picture, so it melts whole.
		shot.node = CanvasGroup.new()
		shot.node.name = shot.name
		shot.node.fit_margin = 0.0
		shot.node.visible = false
		_stage.add_child(shot.node)
		shot.picture = Sprite2D.new()
		shot.picture.texture = _get_picture(ART % shot.name)
		shot.picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		shot.picture.material = ShaderMaterial.new()
		shot.picture.material.shader = load(SHOT)
		shot.picture.material.set_shader_parameter("map", _get_picture(MAP % shot.name))
		shot.picture.material.set_shader_parameter("clouds", shot.get("clouds", 0.0))
		shot.node.add_child(shot.picture)
		if FACES.has(shot.name):
			for key in ["mouth", "sag", "eye", "lid_above", "lid_below"]:
				shot.picture.material.set_shader_parameter(key, FACES[shot.name][key])
		if shot.name == "city":
			_build_city(shot)
	_build_frame()
	_show()


func _get_picture(path: String) -> Texture2D:
	if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
		return ResourceLoader.load_threaded_get(path)
	return load(path)


## The curtain calls this when it opens.
func begin() -> void:
	_running = true
	_loop("wind", load(SOUNDS % "loop_wind"))
	_loop("woods", load(SOUNDS % "loop_forest"))
	var engine: AudioStreamWAV = load(ENGINE).duplicate()
	engine.loop_mode = AudioStreamWAV.LOOP_FORWARD
	engine.loop_end = engine.data.size() / 2
	_loop("engine", engine)


## Esc or the Skip button.
func leave_early() -> void:
	if _running and _leaving == 0.0:
		_leave_seconds = LEAVE_SKIPPED
		_leave()


func _leave() -> void:
	_leaving = 0.0001
	skip.disabled = true
	finished.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		return # the Skip button needs it; the sheet under the button stops the rest
	if _leaving == 0.0 and event.is_action_pressed("ui_cancel"):
		leave_early()
	get_viewport().set_input_as_handled() # the scene behind and the pause menu hear nothing


func _process(delta: float) -> void:
	if not _running:
		return
	delta = minf(delta, 0.05)
	var before := time
	time += delta
	if _leaving > 0.0:
		_leaving += delta
		if _leaving >= _leave_seconds:
			queue_free()
			return
	elif time >= length - LEAVE:
		_leave()
	_show()
	for shot in shots:
		var speaks: float = shot.start + BEFORE_VOICE
		if not shot.track.is_empty() and before < speaks and time >= speaks and _leaving == 0.0:
			_say(load(voices + shot.track.file))
		if shot.name == "pets" and _leaving == 0.0:
			for call in [[0.5, "bark", 0.3], [1.7, "meow", 0.4]]:
				if before < shot.start + call[0] and time >= shot.start + call[0]:
					_once(call[1], call[2])


## Everything as it is at this moment.
func _show() -> void:
	var gone := smoothstep(0.0, _leave_seconds, _leaving) if _leaving > 0.0 else 0.0
	var words := ""
	var spoken := 0.0
	var titled := 0.0
	for i in shots.size():
		var shot: Dictionary = shots[i]
		var at: float = time - shot.start
		var melt: float = shot.get("melt", 0.0)
		# The one before stays under the one that is coming up; the last stays to the end.
		var over: float = shots[i + 1].get("melt", 0.0) if i + 1 < shots.size() else INF
		shot.node.visible = at >= 0.0 and at < shot.length + over
		if not shot.node.visible:
			continue
		shot.node.self_modulate.a = (smoothstep(0.0, melt, at) if melt > 0.0 and i > 0 else 1.0) * (1.0 - gone)
		_move(shot, at)
		if at < shot.length:
			words = "%s:  “%s”" % [shot.who, shot.line] if shot.has("line") else ""
			spoken = smoothstep(0.0, 0.2, at) * (1.0 - smoothstep(shot.length - 0.15, shot.length, at))
			titled = smoothstep(0.5, 1.4, at) if shot.get("title", false) else 0.0
	_words.text = words
	_words.modulate.a = spoken * (1.0 - gone)
	_shade.modulate.a = 1.0 - gone
	_title.modulate.a = titled * (1.0 - gone)
	skip.modulate.a = smoothstep(1.0, 2.0, time) * 0.8 * (1.0 - gone)
	var inside: float = 0.0
	for shot in shots:
		if shot.has("road") and time >= shot.start and time < shot.start + shot.length:
			inside = 1.0
	var last: Dictionary = shots.back()
	_level("wind", 0.22 * smoothstep(0.0, 1.0, time) * (1.0 - gone))
	_level("woods", 0.35 * smoothstep(9.0, 13.0, time) * (1.0 - gone))
	_level("engine", (0.2 + 0.14 * inside) * smoothstep(1.4, 2.6, time) * (1.0 - smoothstep(last.start - 1.6, last.start - 0.6, time)) * (1.0 - gone))


func _move(shot: Dictionary, at: float) -> void:
	var go: float = _ease(clampf(at / (shot.length + 0.4), 0.0, 1.0))
	var painting: Sprite2D = shot.picture
	var zoom: float = lerpf(shot.zoom[0], shot.zoom[1], go)
	var point: Vector2 = shot.look[0].lerp(shot.look[1], go)
	var road: float = shot.get("road", 0.0)
	point += Vector2(sin(time * 5.3), sin(time * 11.0) + 0.6 * sin(time * 17.0)) * SHAKE * road
	painting.scale = Vector2.ONE * zoom
	# Never past the painting's edge, nor past what the shift bares.
	var room := SIZE * (zoom - 1.0) / 2.0
	painting.position = (-point * zoom).clamp(-room, room)
	painting.material.set_shader_parameter("shift", shot.shift * (go - 0.5))
	painting.material.set_shader_parameter("passing", 0.9 if road > 0.0 else 0.0)
	painting.material.set_shader_parameter("along", time * road)
	painting.material.set_shader_parameter("drift", at * 0.006)
	var places := PackedVector4Array()
	var ways := PackedVector2Array()
	for spot in shot.get("spots", []):
		places.append(Vector4(spot[0], spot[1], spot[2], spot[3]))
		ways.append(Vector2(spot[4], spot[5]) * sin(time * spot[6] + spot[0] * 9.0))
	if FACES.has(shot.name):
		var face: Dictionary = FACES[shot.name]
		var lips := _lips(shot.track, at - BEFORE_VOICE)
		painting.material.set_shader_parameter("open", lips.x * WIDE)
		painting.material.set_shader_parameter("round_lips", lips.y)
		var closed := 0.0
		for blink in BLINKS:
			closed = maxf(closed, 1.0 - smoothstep(0.03, 0.11, absf(at - blink)))
		painting.material.set_shader_parameter("closed", closed)
		if places.size() < 4: # the head goes a little with the words
			places.append(Vector4(face.head[0], face.head[1], face.head[2], face.head[3]))
			ways.append(Vector2(sin(time * 0.9) * 0.003, _lips(shot.track, at - BEFORE_VOICE - 0.12, 9).x * 0.004))
	while places.size() < 4:
		places.append(Vector4.ZERO)
		ways.append(Vector2.ZERO)
	painting.material.set_shader_parameter("spot", places)
	painting.material.set_shader_parameter("swing", ways)
	if shot.name == "city":
		for i in _cars.size():
			_drive(_cars[i], i, at)


## How far the mouth is open and how round it is, 0 to 1. `smooth`: over so many steps of the track to both sides.
func _lips(track: Dictionary, at: float, smooth := 0) -> Vector2:
	if track.is_empty():
		return Vector2.ZERO
	var place: float = at * track.rate
	var sum := Vector2.ZERO
	for i in range(-smooth, smooth + 1):
		var step := floori(place) + i
		if step >= 0 and step + 1 < track.open.size():
			sum += Vector2(track.open[step], track.round[step]).lerp(Vector2(track.open[step + 1], track.round[step + 1]), place - floorf(place))
	return sum / (smooth * 2 + 1)


# --- The city: light on the road, and the sun ---------------------------------------------------------------------------------

## The road through the city, from far off to near, in the painting's pixels from its corner: the middle of the picture's own stream of cars.
const ROAD := [Vector2(975, 690), Vector2(1100, 722), Vector2(1230, 775), Vector2(1330, 830), Vector2(1405, 885)]

func _build_city(shot: Dictionary) -> void:
	for i in 22:
		var lamp := Sprite2D.new()
		lamp.texture = _soft
		lamp.material = CanvasItemMaterial.new()
		lamp.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		lamp.modulate = Color(1.0, 0.35, 0.15) if i % 2 == 0 else Color(1.0, 0.9, 0.65)
		shot.picture.add_child(lamp)
		_cars.append(lamp)
	var rays := ColorRect.new()
	rays.position = -SIZE / 2.0
	rays.size = SIZE
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.material = ShaderMaterial.new()
	rays.material.shader = load(RAYS)
	rays.material.set_shader_parameter("strength", 0.3)
	rays.material.set_shader_parameter("sun", Vector2(0.33, 0.34))
	shot.node.add_child(rays)


func _drive(lamp: Sprite2D, which: int, at: float) -> void:
	var away := which % 2 == 0
	var share := fposmod(which / 22.0 + at * 0.05 * (-1.0 if away else 1.0), 1.0)
	var place := share * (ROAD.size() - 1)
	var from: Vector2 = ROAD[int(place)]
	var to: Vector2 = ROAD[mini(int(place) + 1, ROAD.size() - 1)]
	var side := Vector2(7, -5) * (0.5 + share * 2.0) * (1.0 if away else -1.0)
	lamp.position = from.lerp(to, fposmod(place, 1.0)) + side - SIZE / 2.0
	lamp.scale = Vector2.ONE * lerpf(0.1, 0.32, share)
	lamp.modulate.a = 0.9 * smoothstep(0.0, 0.1, share) * (1.0 - smoothstep(0.9, 1.0, share))


# --- The words, the title and the button ----------------------------------------------------------------------------------------

func _build_frame() -> void:
	# A little darker below, for the words.
	_shade.texture = GradientTexture2D.new()
	_shade.texture.gradient = Gradient.new()
	_shade.texture.gradient.set_color(0, Color(0.04, 0.02, 0.03, 0.0))
	_shade.texture.gradient.set_color(1, Color(0.04, 0.02, 0.03, 0.72))
	_shade.texture.fill_to = Vector2(0, 1)
	_shade.position = Vector2(0, VIEW.y - 130)
	_shade.size = Vector2(VIEW.x, 130)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_words.position = Vector2(60, VIEW.y - 84)
	_words.size = Vector2(VIEW.x - 120, 44)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.add_theme_font_override("font", load("res://scripts/ui/ui_kit.gd").font())
	_words.add_theme_font_size_override("font_size", 30)
	_words.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	_words.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02, 0.85))
	_words.add_theme_constant_override("outline_size", 6)
	add_child(_words)
	_title.texture = load(LOGO)
	_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title.position = Vector2(230, 40)
	_title.size = Vector2(500, 170)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	var sheet := Control.new() # takes the clicks that are not for the button
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sheet)
	skip = Button.new()
	skip.name = "Skip"
	skip.text = "Skip  (Esc)"
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_size_override("font_size", 18)
	skip.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
	skip.add_theme_color_override("font_hover_color", Color(1.0, 0.78, 0.35))
	skip.position = Vector2(VIEW.x - 128, VIEW.y - 38)
	skip.size = Vector2(118, 32)
	skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip.pressed.connect(leave_early)
	add_child(skip)


## A camera that is already moving when we see it, and never stops dead.
func _ease(share: float) -> float:
	return lerpf(share, smoothstep(0.0, 1.0, share), 0.4)


func _loop(key: String, stream: AudioStream) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"Sound"
	player.volume_linear = 0.0
	add_child(player)
	player.play()
	_sounds[key] = player


func _level(key: String, level: float) -> void:
	if _sounds.has(key):
		_sounds[key].volume_linear = level


func _once(sound: String, level: float) -> void:
	_say(load(SOUNDS % sound), level)


func _say(stream: AudioStream, level := 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"Sound"
	player.volume_linear = level
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
