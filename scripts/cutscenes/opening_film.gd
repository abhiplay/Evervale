extends CanvasLayer
## The opening film: Amelia, Oliver and Coco come to Evervale at sunset. Four painted shots, each made of flat layers at different depths, with a camera
## that moves through them. Nobody speaks. It plays over the first scene, which stands still behind it (scripts/ui/story_curtain.gd puts it in), and
## then melts into it.
## A TRIAL: to take it out, set FILM to "" in story_curtain.gd; nothing else in the game knows of it.
##
## Everything is measured in the pixels of the paintings (1672 x 941), from the middle of the picture. No class_name: loaded by path.

signal finished

const ART := "res://assets/cutscenes/opening/%s.webp"
const PICTURES := ["hill", "hill_near", "road", "car", "roadside_tree", "roadside_bush", "couple_front", "couple_front_eyes", "couple_back", "gate"]
const HOUSE := "res://assets/environments/backdrops/home_garden.webp"
const PAINTING := "res://scripts/cutscenes/painting.gdshader"
const RAYS := "res://scripts/cutscenes/sun_rays.gdshader"
const SOUNDS := "res://assets/audio/world/%s.res"
const ENGINE := "res://assets/audio/cutscenes/engine.wav"

const SIZE := Vector2(1672, 941)
const VIEW := Vector2(960, 540)
## The shots: how long each one is on. Between two of them the evening light fills the picture, and the next one comes out of it.
const LENGTHS := {"hill": 7.8, "road": 7.0, "faces": 5.0, "house": 8.6}
const LIGHT := Color(1.0, 0.8, 0.5)
const LIGHT_COMES := 0.45
const LIGHT_GOES := 0.8
## The film melts into the game; after Skip it goes faster.
const LEAVE := 1.5
const LEAVE_SKIPPED := 0.6
## The dark bars above and below, in screen pixels.
const BAR := 40.0
## Where the road of its painting vanishes, and how far below that the picture ends (both in the painting's pixels, from its middle).
const VANISH := Vector2(2, -2)
const TREES := 7

var time := 0.0
var length := 0.0
var skip: Button
## The shots by name: {node, start, length}.
var shots := {}
var _parts := {}
var _travel := 0.0
var _running := false
var _leaving := 0.0
var _leave_seconds := LEAVE
var _stage := Node2D.new()
var _bars: Array[ColorRect] = []
var _light := ColorRect.new()
var _sounds := {}
var _soft: GradientTexture2D


func _init() -> void:
	name = "OpeningFilm"
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	for path in _files():
		ResourceLoader.load_threaded_request(path)
	for key in LENGTHS:
		shots[key] = {"start": length, "length": LENGTHS[key]}
		length += LENGTHS[key]


func _files() -> Array:
	return PICTURES.map(func(key: String): return ART % key) + [HOUSE]


func _ready() -> void:
	_soft = GradientTexture2D.new()
	_soft.gradient = Gradient.new()
	_soft.gradient.set_color(0, Color.WHITE)
	_soft.gradient.set_color(1, Color(1, 1, 1, 0))
	_soft.gradient.add_point(0.35, Color(1, 1, 1, 0.42))
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	_soft.width = 128
	_soft.height = 128
	_stage.position = VIEW / 2.0
	_stage.scale = Vector2.ONE * VIEW.x / SIZE.x
	add_child(_stage)
	for key in shots:
		# A group is drawn as one picture, so the last shot melts away whole and its layers do not show through each other.
		var group := CanvasGroup.new()
		group.name = key
		group.fit_margin = 0.0
		group.visible = false
		_stage.add_child(group)
		shots[key].node = group
	_build_hill(shots.hill.node)
	_build_road(shots.road.node)
	_build_faces(shots.faces.node)
	_build_house(shots.house.node)
	_build_frame()
	_show(0.0)


## The curtain calls this when it opens.
func begin() -> void:
	_running = true
	_loop("wind", load(SOUNDS % "loop_wind"))
	_loop("waves", load(SOUNDS % "loop_waves"))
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
	elif time >= length - LEAVE:
		_leave()
	_show(delta)
	if _leaving > 0.0:
		_fade_all(1.0 - smoothstep(0.0, _leave_seconds, _leaving))
		if _leaving >= _leave_seconds:
			queue_free()
			return
	if before < 2.4 and time >= 2.4:
		_once("gull", 0.3)
	var meow: float = shots.road.start + 2.6
	if before < meow and time >= meow and _leaving == 0.0:
		_once("meow", 0.45)


## Puts every layer of the shots that are on where it belongs at this moment.
func _show(delta: float) -> void:
	for key in shots:
		var shot: Dictionary = shots[key]
		var at: float = time - shot.start
		var on: bool = at >= 0.0 and at < shot.length
		if key == "house":
			on = at >= 0.0
		shot.node.visible = on
		if not on:
			continue
		call("_move_" + key, at, clampf(at / shot.length, 0.0, 1.0), delta)
	var filled := 0.0
	for key in shots:
		var since: float = time - shots[key].start
		if shots[key].start > 0.0 and since > -LIGHT_COMES and since < LIGHT_GOES:
			filled = smoothstep(-LIGHT_COMES, 0.0, since) if since < 0.0 else 1.0 - smoothstep(0.0, LIGHT_GOES, since)
	_light.color = Color(LIGHT, filled)
	skip.modulate.a = smoothstep(1.0, 2.0, time) * 0.8
	var out := 1.0 - (smoothstep(0.0, _leave_seconds, _leaving) if _leaving > 0.0 else 0.0)
	_level("wind", 0.28 * smoothstep(0.0, 2.0, time) * out)
	_level("waves", 0.3 * smoothstep(0.0, 2.0, time) * (1.0 - smoothstep(6.5, 8.5, time)))
	var drive: float = time - shots.road.start
	_level("engine", 0.42 * smoothstep(0.0, 1.0, drive) * (1.0 - smoothstep(4.2, 7.2, drive)) * out)


func _fade_all(share: float) -> void:
	for key in shots:
		if shots[key].node.visible:
			shots[key].node.self_modulate.a = share
	_light.color.a *= share
	skip.modulate.a *= share
	_bars[0].position.y = -BAR * (1.0 - share)
	_bars[1].position.y = VIEW.y - BAR * share


# --- Shot 1: the town from the hill, under the old oak ---------------------------------------------------------------------

func _build_hill(shot: Node2D) -> void:
	var far := _painting(shot, "far", "hill")
	_tune(far, {"ground": 0.66, "clouds": 0.3, "water": Vector4(0.8, 0.355, 1.02, 0.62)})
	_parts.lighthouse = _glow(far, Vector2(1309, 452), 150, Color(1.0, 0.75, 0.35))
	_parts.windows = [
		_glow(far, Vector2(768, 505), 210, Color(1.0, 0.6, 0.2)), _glow(far, Vector2(800, 432), 170, Color(1.0, 0.6, 0.2)),
		_glow(far, Vector2(486, 595), 130, Color(1.0, 0.6, 0.2)), _glow(far, Vector2(480, 500), 170, Color(1.0, 0.6, 0.2)),
	]
	_parts.gulls = []
	for i in 6:
		var gull := Line2D.new() # seen from the side and far off: two wings against the light
		gull.default_color = Color(0.24, 0.1, 0.22, 0.85)
		gull.joint_mode = Line2D.LINE_JOINT_ROUND
		gull.width = 5.0
		gull.antialiased = true
		gull.width_curve = Curve.new()
		for point in [[0.0, 0.15], [0.3, 0.7], [0.5, 1.0], [0.7, 0.7], [1.0, 0.15]]:
			gull.width_curve.add_point(Vector2(point[0], point[1]))
		gull.scale = Vector2.ONE * [1.0, 0.8, 0.66, 0.9, 0.55, 0.62][i]
		far.add_child(gull)
		_parts.gulls.append(gull)
	_parts.hill_rays = _rays(shot, 0.36)
	_dust(shot, 26, Color(1.0, 0.85, 0.5, 0.5))
	_painting(shot, "near", "hill_near")


func _move_hill(at: float, share: float, _delta: float) -> void:
	var go := _ease(share)
	# The eye is on the oak first, then on the town.
	var focus := smoothstep(0.7, 2.6, at)
	_look(_parts.far, lerpf(1.05, 1.24, go), Vector2(-20, 24).lerp(Vector2(-40, 58), go))
	_tune(_parts.far, {"shift": Vector2(0.012, 0.03) * (go - 0.5), "drift": at * 0.0035, "blur": 7.0 * (1.0 - focus)})
	_look(_parts.near, lerpf(1.04, 1.75, go), Vector2(40, -30).lerp(Vector2(-10, -70), go))
	_tune(_parts.near, {"blur": 12.0 * focus})
	_shine_from(_parts.hill_rays, _parts.far, Vector2(1478, 305))
	_parts.lighthouse.modulate.a = 0.25 + 0.75 * pow(maxf(sin(at * 1.5 - 1.0), 0.0), 3.0)
	for i in _parts.windows.size():
		_flicker(_parts.windows[i], 0.32, i)
	for i in _parts.gulls.size():
		var gull: Line2D = _parts.gulls[i]
		var turn: float = at * (0.2 + 0.03 * i) + i * 1.3
		gull.position = Vector2(330 + 45 * i, -215 + 13 * i) + Vector2(cos(turn) * (170 + 20 * i), sin(turn) * 26)
		# They beat their wings a few times and then sail.
		var beat := sin(at * 9.0 + i * 1.7) * smoothstep(-0.2, 0.3, sin(at * 1.1 + i * 2.3))
		gull.points = PackedVector2Array([Vector2(-24, 2 - 12 * beat), Vector2(-11, -6 - 4 * beat), Vector2(0, 0), Vector2(11, -6 - 4 * beat), Vector2(24, 2 - 12 * beat)])


# --- Shot 2: the road into town --------------------------------------------------------------------------------------------

func _build_road(shot: Node2D) -> void:
	_painting(shot, "road", "road")
	_tune(_parts.road, {"moving": 1.0, "vanish": Vector2(0.5, 0.5) + VANISH / SIZE, "water": Vector4(0.66, 0.375, 0.76, 0.45)})
	_parts.road_rays = _rays(shot, 0.36)
	_parts.trees = []
	for i in TREES:
		var tree := _layer(shot, ART % ("roadside_tree" if i % 3 != 2 else "roadside_bush"))
		tree.offset.y = -tree.texture.get_height() / 2.0 # it stands on its foot
		_parts.trees.append(tree)
	var car := Node2D.new()
	shot.add_child(car)
	_parts.car = car
	var shadow := _spot(car, Vector2(0, -14), Vector2(760, 130), Color(0.12, 0.05, 0.08, 0.75))
	shadow.show_behind_parent = true
	_parts.body = _layer(car, ART % "car")
	_parts.body.offset.y = -_parts.body.texture.get_height() / 2.0
	_parts.tails = [_glow(car, Vector2(-265, -218), 150, Color(1.0, 0.2, 0.08)), _glow(car, Vector2(262, -218), 150, Color(1.0, 0.2, 0.08))]
	for side in [-1, 1]:
		var dust := _particles(car, 34, Color(0.95, 0.74, 0.5, 0.13))
		dust.position = Vector2(side * 265, -12)
		dust.emission_rect_extents = Vector2(60, 8)
		dust.direction = Vector2(side * 0.5, -0.35)
		dust.spread = 28.0
		dust.initial_velocity_min = 60.0
		dust.initial_velocity_max = 170.0
		dust.scale_amount_min = 0.6
		dust.scale_amount_max = 2.4
		dust.lifetime = 1.3
		dust.preprocess = 1.3


func _move_road(at: float, _share: float, delta: float) -> void:
	# The camera follows the car, then lets it go on alone into the town.
	var alone := smoothstep(3.4, 7.6, at)
	_travel += delta * lerpf(1.5, 0.25, alone)
	_look(_parts.road, 1.05 + at * 0.012, Vector2(0, 0))
	_tune(_parts.road, {"travel": _travel})
	_shine_from(_parts.road_rays, _parts.road, Vector2(1171, 308))
	for i in TREES:
		var tree: Sprite2D = _parts.trees[i]
		# How far off it is (2.0 stands at the lower edge of the picture), and how far below the vanishing point its foot is.
		var side := -1.0 if i % 2 == 0 else 1.0
		var depth := fposmod(i * 0.95 - _travel * 1.0, TREES * 0.95) + 0.9
		var below := SIZE.y / depth
		var bush := i % 3 == 2
		tree.position = _parts.road.position + (VANISH + Vector2(side * below * (2.35 if bush else 3.1), below)) * _parts.road.scale.x
		tree.scale = Vector2.ONE * below * (0.7 if bush else 3.4) / tree.texture.get_height()
		tree.flip_h = i % 4 < 2
		tree.modulate = Color(0.92, 0.86, 0.8, 1.0 - smoothstep(4.0, 5.2, depth))
		tree.visible = depth < 5.2
		tree.z_index = 0
		_tune(tree, {"blur": clampf((3.2 - depth) * 6.0, 0.0, 14.0)})
	var small := lerpf(0.53, 0.22, alone)
	var car: Node2D = _parts.car
	car.position = _parts.road.position + (VANISH + Vector2(sin(at * 0.7) * 16.0, 620.0 * small)) * _parts.road.scale.x
	car.scale = Vector2.ONE * small
	var body: Sprite2D = _parts.body
	body.position.y = (sin(at * 13.0) * 2.0 + sin(at * 7.3) * 3.0) * (1.0 - alone * 0.5)
	body.rotation = sin(at * 4.1) * 0.005 + sin(at * 9.7) * 0.002
	for lamp in _parts.tails:
		lamp.modulate.a = 0.35


# --- Shot 3: their faces ----------------------------------------------------------------------------------------------------

func _build_faces(shot: Node2D) -> void:
	_painting(shot, "behind", "road")
	_tune(_parts.behind, {"blur": 16.0})
	_shine(_rays(shot, 0.5), Vector2(1.04, 0.1))
	_parts.faces = _layer(shot, ART % "couple_front")
	_tune(_parts.faces, {"hair": 0.2})
	_parts.eyes = _layer(_parts.faces, ART % "couple_front_eyes")
	_parts.eyes.position = Vector2(866.5, 291.5) - Vector2(823, 475) # their places in the uncut paintings
	_dust(shot, 40, Color(1.0, 0.86, 0.5, 0.8))


func _move_faces(at: float, share: float, _delta: float) -> void:
	var go := _ease(share)
	_look(_parts.behind, lerpf(1.62, 1.55, go), Vector2(lerpf(-250, -300, go), -110))
	var big := lerpf(0.86, 0.95, go)
	var breath := sin(at * 1.7) * 0.003
	_parts.faces.scale = Vector2(big, big * (1.0 + breath))
	_parts.faces.position = Vector2(lerpf(26, -6, go), 478.0 - 466.0 * _parts.faces.scale.y)
	# The light of the house comes over them.
	_parts.faces.modulate = Color(0.8, 0.74, 0.78).lerp(Color(1.06, 1.02, 0.97), smoothstep(0.6, 2.8, at))
	var closed := 0.0
	for blink in [1.5, 3.9]:
		closed = maxf(closed, 1.0 - smoothstep(0.05, 0.1, absf(at - blink)))
	_parts.eyes.modulate.a = closed


# --- Shot 4: the house ------------------------------------------------------------------------------------------------------

func _build_house(shot: Node2D) -> void:
	_parts.house = _layer(shot, HOUSE)
	_tune(_parts.house, {"ground": 0.64})
	_parts.lamps = []
	for lamp in [[663, 383, 190], [865, 383, 190], [623, 578, 150], [909, 578, 150], [166, 380, 170], [1168, 215, 330], [1142, 425, 380], [1550, 435, 300]]:
		_parts.lamps.append(_glow(_parts.house, Vector2(lamp[0], lamp[1]), lamp[2], Color(1.0, 0.66, 0.25), 1600.0 / SIZE.x))
	_shine(_rays(shot, 0.36), Vector2(0.24, -0.05))
	_dust(shot, 30, Color(1.0, 0.88, 0.5, 0.75))
	var pair := Node2D.new()
	shot.add_child(pair)
	_parts.pair = pair
	_spot(pair, Vector2(-30, -8), Vector2(720, 90), Color(0.1, 0.05, 0.1, 0.6))
	_parts.backs = _layer(pair, ART % "couple_back")
	_parts.backs.offset.y = -_parts.backs.texture.get_height() / 2.0
	_painting(shot, "gate", "gate")
	_parts.gate_lamps = [_glow(_parts.gate, Vector2(103, 244), 420, Color(1.0, 0.62, 0.22)), _glow(_parts.gate, Vector2(1567, 244), 420, Color(1.0, 0.62, 0.22))]


func _move_house(at: float, share: float, _delta: float) -> void:
	var go := _ease(share)
	# At the end the camera goes up and on, over their heads, to the door.
	var over := smoothstep(4.6, 8.6, at)
	var bigger := SIZE.x / 1600.0
	_look(_parts.house, (lerpf(1.04, 1.13, go) + over * 0.14) * bigger, Vector2(-40, -10).lerp(Vector2(-66, -20), go), 1.0 / bigger)
	_tune(_parts.house, {"shift": Vector2(0.0, 0.05) * (go - 0.3)})
	_parts.pair.position = Vector2(lerpf(-60, -76, go), lerpf(372, 392, go) + over * 330.0)
	_parts.pair.scale = Vector2.ONE * (lerpf(0.6, 0.68, go) + over * 0.2)
	_parts.backs.scale = Vector2(1.0, 1.0 + sin(at * 1.7) * 0.0025)
	_tune(_parts.backs, {"blur": over * 5.0})
	_look(_parts.gate, lerpf(1.06, 1.6, go) + over * 0.5, Vector2(0, lerpf(0, -30, go) - over * 90.0))
	_tune(_parts.gate, {"blur": lerpf(1.0, 11.0, go)})
	for i in _parts.lamps.size():
		_flicker(_parts.lamps[i], 0.55 if i < 5 else 0.3, i)
	for i in 2:
		_flicker(_parts.gate_lamps[i], 0.6, i + 4)


# --- The frame round it -----------------------------------------------------------------------------------------------------

func _build_frame() -> void:
	_light.set_anchors_preset(Control.PRESET_FULL_RECT)
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_light)
	for y in [0.0, VIEW.y - BAR]:
		var bar := ColorRect.new()
		bar.color = Color(0.02, 0.015, 0.02)
		bar.position = Vector2(0, y)
		bar.size = Vector2(VIEW.x, BAR)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		_bars.append(bar)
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
	skip.position = Vector2(VIEW.x - 128, VIEW.y - BAR + 3)
	skip.size = Vector2(118, BAR - 6)
	skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip.pressed.connect(leave_early)
	add_child(skip)


# --- Layers, light and sound ------------------------------------------------------------------------------------------------

func _get_picture(path: String) -> Texture2D:
	if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
		return ResourceLoader.load_threaded_get(path)
	return load(path)


func _layer(parent: Node, path: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _get_picture(path)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.material = ShaderMaterial.new()
	sprite.material.shader = load(PAINTING)
	parent.add_child(sprite)
	return sprite


## A whole painting, kept under a name.
func _painting(shot: Node, key: String, picture: String) -> Sprite2D:
	_parts[key] = _layer(shot, ART % picture)
	return _parts[key]


func _tune(sprite: Sprite2D, values: Dictionary) -> void:
	for key in values:
		sprite.material.set_shader_parameter(key, values[key])


## The camera on a full painting: how near, and which point (from the middle) it looks at, but never past the painting's edge.
func _look(painting: Sprite2D, zoom: float, point: Vector2, own := 1.0) -> void:
	painting.scale = Vector2.ONE * zoom
	var room := SIZE * (zoom * own - 1.0) / 2.0
	painting.position = (-point * zoom * own).clamp(-room, room)


## A soft light on a painting; `at` in the painting's pixels from its corner. `own`: the painting's true size, as a share of SIZE.
func _glow(parent: Node, at: Vector2, width: float, colour: Color, own := 1.0) -> Sprite2D:
	var light := _spot(parent, at, Vector2(width, width) * own, colour)
	if parent is Sprite2D:
		light.position = (at - SIZE / 2.0) * own
	light.material = CanvasItemMaterial.new()
	light.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return light


func _spot(parent: Node, at: Vector2, size: Vector2, colour: Color) -> Sprite2D:
	var spot := Sprite2D.new()
	spot.texture = _soft
	spot.position = at
	spot.scale = size / 128.0
	spot.modulate = colour
	parent.add_child(spot)
	return spot


func _flicker(light: Sprite2D, level: float, which: int) -> void:
	light.modulate.a = level * (0.86 + 0.09 * sin(time * 7.0 + which * 2.1) + 0.05 * sin(time * 17.3 + which))


func _rays(shot: Node, strength: float) -> ColorRect:
	var rays := ColorRect.new()
	rays.position = -SIZE / 2.0
	rays.size = SIZE
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.material = ShaderMaterial.new()
	rays.material.shader = load(RAYS)
	rays.material.set_shader_parameter("strength", strength)
	shot.add_child(rays)
	return rays


## Where the sun is on the screen, as a share of it.
func _shine(rays: ColorRect, sun: Vector2) -> void:
	rays.material.set_shader_parameter("sun", sun)


## The sun of a painting (in its pixels, from its corner), wherever the camera has it now.
func _shine_from(rays: ColorRect, painting: Sprite2D, sun: Vector2) -> void:
	_shine(rays, (painting.position + (sun - SIZE / 2.0) * painting.scale) / SIZE + Vector2(0.5, 0.5))


## Motes that float in the evening light.
func _dust(shot: Node, count: int, colour: Color) -> void:
	var motes := _particles(shot, count, colour)
	motes.emission_rect_extents = SIZE / 2.0
	motes.direction = Vector2(1, -0.3)
	motes.spread = 40.0
	motes.initial_velocity_min = 8.0
	motes.initial_velocity_max = 34.0
	motes.scale_amount_min = 0.03
	motes.scale_amount_max = 0.11
	motes.lifetime = 6.0
	motes.preprocess = 6.0


func _particles(parent: Node, count: int, colour: Color) -> CPUParticles2D:
	var some := CPUParticles2D.new()
	some.texture = _soft
	some.amount = count
	some.gravity = Vector2.ZERO
	some.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	some.color_ramp = Gradient.new()
	some.color_ramp.set_color(0, Color(colour, 0.0))
	some.color_ramp.set_color(1, Color(colour, 0.0))
	some.color_ramp.add_point(0.3, colour)
	parent.add_child(some)
	return some


## A camera that is already moving when we see it, and never stops dead.
func _ease(share: float) -> float:
	return lerpf(share, smoothstep(0.0, 1.0, share), 0.5)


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
	var player := AudioStreamPlayer.new()
	player.stream = load(SOUNDS % sound)
	player.bus = &"Sound"
	player.volume_linear = level
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
