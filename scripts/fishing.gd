extends Node
## Fishing at the lake and the beach (no class_name; load it by path). coast_scene.gd adds one to every scene by the water that has fish in
## data/fish.json: it draws them swimming, and where that file has a spot it lets Oliver fish there once he has a rod from Walter.
##
## A cast goes through these stages (Stage): AIM, a marker runs along a bar and E lets fly, further out for rarer fish; FLY; WAIT, the float
## lies still, perhaps with a nibble that is not a bite; BITE, it goes under and E strikes; REEL, holding E winds in and strains the line,
## letting go eases it: too tight and it breaks, slack for too long and the fish is gone; LAND; SHOW, the fish with its name and weight.
## Esc stops at any time, and B opens the fish book. fishing_log.gd keeps the catches; ui/fishing_panel.gd draws the bars and the card.

const Log := preload("res://scripts/fishing_log.gd")
const Panel_ := preload("res://scripts/ui/fishing_panel.gd")
const SHEET := "res://assets/characters/oliver/fishing/fishing.png"
const SHEET_DATA := "res://data/oliver_fishing.json"
## Oliver's height in a frame, in frame pixels.
const FIGURE := 195.0
const SPOT_ID := "fish_spot"

enum Stage { OFF, AIM, FLY, WAIT, BITE, REEL, LAND, SHOW }

const AIM_RATE := 0.75 # times along the bar a second
const NEAREST := 0.55 # the shortest cast, as a share of the longest
const WAIT_SECONDS := [2.2, 6.0]
const STRIKE_SECONDS := 1.0
const FLY_SECONDS := 0.55
const LAND_SECONDS := 0.6
## The line: how fast it tightens while E is held and eases when it is not, and how much a running fish adds, from the meekest to the wildest.
const TIGHTEN := 0.5
const EASE := 0.72
const RUN_PULL := [0.2, 0.92]
const RUN_SECONDS := [0.6, 1.2]
const REST_SECONDS := [1.3, 2.6]
## Winding in, whole ways a second, for the meekest and the wildest.
const WIND := [0.34, 0.17]
const RUN_LOSS := [0.02, 0.09]
const SLACK_SECONDS := 1.8

var scene: Node2D
var stage: int = Stage.OFF
var rng := RandomNumberGenerator.new()
var panel: Control
var spot := {}
var reach := 0.0
var tension := 0.0
var way := 0.0 # how far in the fish is, 0 to 1
var running := false
var hooked := {}
var weight := 0.0
var result := {}

var _holding := false
var _time := 0.0
var _for := 0.0 # how long this stage lasts
var _nibble := 0.0
var _run_left := 0.0
var _slack := 0.0
var _oliver: Sprite2D
var _frames := {}
var _line: Node2D
var _shoal: Node2D
var _float := Vector2.ZERO
var _aimed := Vector2.ZERO
var _icon: Sprite2D
var _sounds := {}
var _clock := 0.0
var _look := 0.0


static func add_to(host: Node2D) -> void:
	if Log.data().shoals.has(host.SCENE_ID):
		host.add_child(load("res://scripts/fishing.gd").new(host))


func _init(host: Node2D = null) -> void:
	scene = host
	name = "Fishing"


func _ready() -> void:
	rng.randomize()
	_shoal = load("res://scripts/fish_shoal.gd").new(Log.data().shoals[scene.SCENE_ID], scene)
	scene.add_child(_shoal)
	_line = Node2D.new()
	_line.name = "FishingLine"
	_line.z_index = 2
	_line.draw.connect(_draw_line)
	scene.add_child(_line)
	for id in ["cast", "plop", "splash", "reel", "caught", "lost"]:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://assets/audio/fishing/%s.wav" % id)
		player.bus = &"Sound"
		add_child(player)
		_sounds[id] = player
	var reel: AudioStreamWAV = _sounds.reel.stream.duplicate()
	reel.loop_mode = AudioStreamWAV.LOOP_FORWARD
	reel.loop_end = roundi(reel.get_length() * reel.mix_rate)
	_sounds.reel.stream = reel
	var layer := CanvasLayer.new()
	layer.name = "FishingLayer"
	layer.layer = 6 # over the corners of the HUD, under the book and the pause menu
	add_child(layer)
	panel = Panel_.new()
	panel.fishing = self
	layer.add_child(panel)
	_offer()


## The spots of this scene are things to use while he has a rod.
func _offer() -> void:
	var there := func(item): return str(item.id).begins_with(SPOT_ID)
	var rod := Log.has_rod()
	if rod == scene.interactables.any(there):
		return
	if not rod:
		scene.interactables = scene.interactables.filter(func(item): return not there.call(item))
		return
	var spots: Array = Log.data().spots.get(scene.SCENE_ID, [])
	for i in spots.size():
		scene.interactables.append({"id": SPOT_ID + str(i), "pos": Vector2(spots[i].pos[0], spots[i].pos[1]), "label": "Fish", "action": "fish", "spot": i})


# ---------------------------------------------------------------- beginning and ending

## Called by the scene when he uses a spot.
func start(index: int) -> void:
	if stage != Stage.OFF or not Log.has_rod() or HudEvents.screen_open:
		return
	spot = Log.data().spots[scene.SCENE_ID][index]
	scene.scripted = true
	HudEvents.screen_open = true
	scene.click_walker.cancel()
	scene.player.velocity = Vector2.ZERO
	scene.player.position = Vector2(spot.pos[0], spot.pos[1])
	_stand()
	_begin_aim()


func stop() -> void:
	if stage == Stage.OFF:
		return
	_to(Stage.OFF)
	_sounds.reel.stop()
	if _oliver != null:
		_oliver.queue_free()
		_oliver = null
	if _icon != null:
		_icon.queue_free()
		_icon = null
	_shoal.leave()
	scene.sprite.visible = true
	scene.sprite.face((Vector2(spot.cast[0], spot.cast[1]) - scene.player.position))
	HudEvents.screen_open = false
	scene.scripted = false
	_line.queue_redraw()


func _exit_tree() -> void:
	if stage != Stage.OFF:
		HudEvents.screen_open = false


func _stand() -> void:
	if _frames.is_empty():
		_frames = JSON.parse_string(FileAccess.get_file_as_string(SHEET_DATA))
	_oliver = Sprite2D.new()
	_oliver.name = "OliverFishing"
	_oliver.texture = load(SHEET)
	_oliver.hframes = int(_frames.frames)
	_oliver.centered = false
	_oliver.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_oliver.scale = Vector2.ONE * scene.PLAYER_SCALE * PlayerCharacter.HEIGHT / FIGURE
	scene.player.add_child(_oliver)
	scene.sprite.visible = false


## 0 casting, 1 waiting, 2 pulling.
func _pose(which: int) -> void:
	var frame := which + (3 if spot.pose == "back" else 0)
	var feet := Vector2(_frames.feet[frame][0], _frames.feet[frame][1])
	_oliver.frame = frame
	_oliver.flip_h = spot.get("flip", false)
	_oliver.offset = Vector2(feet.x - float(_frames.frame_width) if _oliver.flip_h else -feet.x, -feet.y)


func rod_tip() -> Vector2:
	var frame := _oliver.frame
	var tip := Vector2(_frames.tips[frame][0], _frames.tips[frame][1])
	if _oliver.flip_h:
		tip.x = float(_frames.frame_width) - tip.x
	return scene.player.position + _oliver.position + (tip + _oliver.offset) * _oliver.scale


func _to(next: int, seconds := 0.0) -> void:
	stage = next
	_time = 0.0
	_for = seconds
	panel.refresh()


func _begin_aim() -> void:
	_pose(1)
	reach = 0.0
	hooked = {}
	result = {}
	_float = rod_tip() + Vector2(0, 26)
	_to(Stage.AIM)


# ---------------------------------------------------------------- what the player does

## E, the space bar or the mouse went down or came up.
func press(down: bool) -> void:
	_holding = down
	if not down or panel.book_open:
		return
	match stage:
		Stage.AIM:
			_cast()
		Stage.WAIT:
			_miss("Too soon. It was only a nibble." if _nibble > 0.0 else "Too soon. Wait for the float to go under.")
		Stage.BITE:
			_strike()
		Stage.SHOW:
			go_on()


## After the card: another cast, or his words when somebody was waiting for this fish.
func go_on() -> void:
	if stage != Stage.SHOW:
		return
	var talk: Array = result.get("wanted", {}).get("talk", [])
	var won: bool = result.get("wanted", {}).has("ask")
	if talk.is_empty() and not won:
		_begin_aim()
		return
	stop()
	MissionTracker.update()
	if won:
		HudEvents.notification_requested.emit("The wager is won. Tell Walter.")
		return
	scene.scripted = true
	scene.scene_dialogue.conversation(talk.map(func(part): return [part[0]]))
	for part in talk:
		await scene.scene_dialogue.say(part[0], part.slice(1))
	scene.scripted = false


## Stops from any stage. A fish already on the card is written down; the story hears of it as well.
func leave() -> void:
	if stage == Stage.SHOW and not result.get("wanted", {}).is_empty():
		go_on()
	else:
		stop()


func _input(event: InputEvent) -> void:
	if stage == Stage.OFF or event.is_echo():
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if panel.book_open:
				panel.show_book(false)
			else:
				leave()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_B and (stage == Stage.AIM or stage == Stage.SHOW):
			panel.show_book(not panel.book_open)
			get_viewport().set_input_as_handled()
			return
	var ours: bool = event.is_action("interact") or (event is InputEventKey and event.keycode == KEY_SPACE)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		ours = not event.pressed or not panel.over_button(event.position)
	if ours:
		press(event.is_pressed())
		if not event is InputEventMouseButton or event.pressed:
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- the stages

func _process(delta: float) -> void:
	_clock += delta
	_look += delta
	if _look > 0.3:
		_look = 0.0
		if stage == Stage.OFF:
			_offer()
	_line.queue_redraw()
	if stage == Stage.OFF or panel.book_open:
		return
	_time += delta
	match stage:
		Stage.AIM:
			reach = 0.5 - 0.5 * cos(_time * AIM_RATE * TAU)
			_float = rod_tip() + Vector2(sin(_clock * 2.0) * 2.0, 26)
		Stage.FLY:
			_fly(minf(_time / _for, 1.0))
		Stage.WAIT:
			_wait(delta)
		Stage.BITE:
			_float = _aimed + Vector2(sin(_clock * 31.0) * 1.5, 5.0)
			if _time > _for:
				_miss("It took the bait and went.")
		Stage.REEL:
			_reel(delta)
		Stage.LAND:
			_land(minf(_time / _for, 1.0))
	panel.step(delta)


func _cast() -> void:
	var far := Vector2(spot.cast[0], spot.cast[1])
	_aimed = scene.player.position.lerp(far, lerpf(NEAREST, 1.0, reach)) + Vector2(rng.randf_range(-14, 14), rng.randf_range(-9, 9))
	_pose(0)
	_sounds.cast.play()
	_to(Stage.FLY, FLY_SECONDS)


func _fly(part: float) -> void:
	if part > 0.3:
		_pose(1)
	var from := rod_tip()
	_float = from.lerp(_aimed, part) + Vector2(0, -90.0 * sin(PI * part))
	if part >= 1.0:
		_sounds.plop.play()
		_shoal.ripple(_aimed)
		hooked = Log.pick(spot.water, reach, rng)
		weight = Log.weigh(hooked, rng)
		_nibble = 0.0
		_to(Stage.WAIT, rng.randf_range(WAIT_SECONDS[0], WAIT_SECONDS[1]))
		_shoal.come(hooked, _aimed, _for)


func _wait(delta: float) -> void:
	# Now and then it only tastes the bait: the float twitches, and stays up.
	_nibble = maxf(0.0, _nibble - delta)
	if _time > 1.0 and _time < _for - 0.9 and _nibble == 0.0 and rng.randf() < delta * 0.35:
		_nibble = 0.3
		_shoal.ripple(_aimed)
	_float = _aimed + Vector2(0, sin(_clock * 1.8) * 1.3 + (2.6 * sin(_nibble / 0.3 * PI) if _nibble > 0.0 else 0.0))
	if _time >= _for:
		_sounds.splash.play()
		_shoal.ripple(_aimed)
		_to(Stage.BITE, STRIKE_SECONDS)


func _strike() -> void:
	tension = 0.4
	way = 0.0
	running = false
	_slack = 0.0
	_run_left = 1.2
	_holding = false # he lets go of the strike first
	_pose(2)
	_to(Stage.REEL)


func _reel(delta: float) -> void:
	var wild := float(hooked.fight)
	_run_left -= delta
	if _run_left <= 0.0:
		running = not running
		var span: Array = RUN_SECONDS if running else REST_SECONDS
		_run_left = rng.randf_range(span[0], span[1])
		if running:
			_shoal.ripple(_float)
	tension += (TIGHTEN if _holding else -EASE) * delta
	if running:
		tension += lerpf(RUN_PULL[0], RUN_PULL[1], wild) * delta
	if _holding:
		way += lerpf(WIND[0], WIND[1], wild) * (0.35 if running else 1.0) * delta
	elif running:
		way -= lerpf(RUN_LOSS[0], RUN_LOSS[1], wild) * delta
	way = clampf(way, 0.0, 1.0)
	_slack = _slack + delta if tension <= 0.0 else 0.0
	var end := tension >= 1.0
	tension = clampf(tension, 0.0, 1.0)
	if _holding != _sounds.reel.playing:
		if _holding:
			_sounds.reel.play()
		else:
			_sounds.reel.stop()
	var shake := 3.0 if running else 0.8
	_oliver.position = Vector2(sin(_clock * 43.0) * shake * 0.25, 0)
	var shore: Vector2 = scene.player.position.lerp(_aimed, 0.42)
	_float = _aimed.lerp(shore, way) + Vector2(sin(_clock * 2.3) * 16.0 * (1.0 - way), sin(_clock * (17.0 if running else 5.0)) * shake)
	_shoal.pull(_float)
	if end:
		_miss("The line broke.")
	elif _slack > SLACK_SECONDS:
		_miss("The line went slack, and it slipped the hook.")
	elif way >= 1.0:
		_begin_land()


func _begin_land() -> void:
	_sounds.reel.stop()
	_sounds.splash.play()
	_shoal.ripple(_float)
	_shoal.leave()
	_oliver.position = Vector2.ZERO
	_aimed = _float
	_icon = Sprite2D.new()
	_icon.texture = load(Log.icon(hooked.id))
	_icon.z_index = 3
	_icon.scale = Vector2.ONE * float(hooked.length) * 1.25 / 384.0
	scene.add_child(_icon)
	_to(Stage.LAND, LAND_SECONDS)


func _land(part: float) -> void:
	var hands: Vector2 = scene.player.position + Vector2(0, -52)
	_icon.position = _aimed.lerp(hands, part) + Vector2(0, -60.0 * sin(PI * part))
	_icon.rotation = -1.2 * (1.0 - part)
	_float = _icon.position
	if part >= 1.0:
		_icon.queue_free()
		_icon = null
		_pose(1)
		_float = rod_tip() + Vector2(0, 26)
		result = Log.record(hooked.id, weight)
		_sounds.caught.play()
		_to(Stage.SHOW)
		if result.rank != "":
			HudEvents.notification_requested.emit("People are talking: " + result.rank)


## Nothing on the hook: he winds in and can cast again.
func _miss(why: String) -> void:
	_sounds.reel.stop()
	_sounds.lost.play()
	_shoal.leave()
	_oliver.position = Vector2.ZERO
	_begin_aim()
	panel.say(why)


# ---------------------------------------------------------------- the line and the float

func _draw_line() -> void:
	if stage == Stage.OFF:
		# Where he can fish, once he has a rod: rings come and go on the water.
		if Log.has_rod() and not scene.scripted:
			for place in Log.data().spots.get(scene.SCENE_ID, []):
				var at := Vector2(place.pos[0], place.pos[1]).lerp(Vector2(place.cast[0], place.cast[1]), 0.8)
				_rings(at, 26.0, 0.45)
		return
	if stage == Stage.SHOW:
		return
	var tip := rod_tip()
	var tight := stage in [Stage.REEL, Stage.LAND]
	var slack := 0.0 if tight else (3.0 if stage == Stage.AIM else 22.0)
	var points := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		points.append(tip.lerp(_float, t) + Vector2(0, slack * 4.0 * t * (1.0 - t) * 0.5))
	var tone := Color(0.96, 0.95, 0.88, 0.75)
	if stage == Stage.REEL and tension > 0.75:
		tone = tone.lerp(Color(1.0, 0.35, 0.25, 0.95), (tension - 0.75) * 4.0)
	_line.draw_polyline(points, tone, 1.1, true)
	if stage == Stage.WAIT:
		_rings(_aimed, 12.0, 0.5)
	if stage in [Stage.AIM, Stage.FLY, Stage.WAIT]:
		_line.draw_circle(_float, 3.2, Color("#f3ead6"))
		_line.draw_circle(_float + Vector2(0, -2.2), 2.6, Color("#c8452f"))
	elif stage == Stage.BITE:
		_rings(_aimed, 24.0, 0.9, 1.6)
		_line.draw_circle(_float, 2.4, Color(0.78, 0.27, 0.18, 0.5))
		# A mark over the float that nobody can miss, and one that does not need colour to be read.
		var hop := Vector2(0, -24.0 - 4.0 * absf(sin(_clock * 9.0)))
		_line.draw_circle(_aimed + hop, 11.0, Color(0.13, 0.08, 0.05, 0.9))
		_line.draw_arc(_aimed + hop, 11.0, 0.0, TAU, 28, Color("#e8c77a"), 1.8, true)
		_line.draw_line(_aimed + hop + Vector2(0, -6), _aimed + hop + Vector2(0, 1.5), Color("#fff1c9"), 3.0, true)
		_line.draw_circle(_aimed + hop + Vector2(0, 5.5), 1.9, Color("#fff1c9"))
	elif stage == Stage.REEL:
		_rings(_float, 20.0, 0.8, 1.8 if running else 0.8)


func _rings(at: Vector2, size: float, strength: float, speed := 0.45) -> void:
	_line.draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
	for ring in 2:
		var age := fmod(_clock * speed + ring * 0.5, 1.0)
		_line.draw_arc(Vector2.ZERO, 4.0 + age * size, 0.0, TAU, 28, Color(0.88, 0.96, 0.96, strength * (1.0 - age)), 1.3, true)
	_line.draw_set_transform(Vector2.ZERO)
