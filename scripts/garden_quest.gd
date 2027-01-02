extends Node
## The cottage front garden for "A Garden of Our Own" (EV-MQ-002), added to the exterior_home scene as a child node
## (no class_name; see docs/GARDEN_QUEST.md). Three things, all hidden until the opening is over (opening_stage "done"):
##   1. The garden plot on the left lawn: water it with the starter kit (flag garden_plot_watered).
##   2. Three decoration sockets: each takes one wildflower (1 bluebell, 2 daisy, 3 lavender) once the flowers are all
##      gathered (flag garden_flowers_done) and Oliver has the old watering can. Amelia comments on each.
##   3. The finale when the third socket is planted, exactly once: garden_decorated, Amelia +15, "greenhouse" discovered,
##      evt010_ready, a notification and the border dressing (pots, planter, flower border, string lights, house sign).
## ART: the plot, the planted flowers and the border pieces are the textures in assets/environments/garden/ (see
## docs/GARDEN_ART.md). Only each socket's bare soil mound is still drawn in code (no texture exists for it).
## Amelia comments in dialogue only (she does not walk over): a StaticBody2D walker could block the garden's own spots.
## Everything shown is rebuilt from SaveSystem.state.world_state, so it survives leaving and re-entering the scene.

const ART_DIR := "res://assets/environments/garden/"
const PLOT_RECT := Rect2(480, 560, 100, 60)
## Where Oliver stands to water the plot (in front of it).
const PLOT_SPOT := Vector2(530, 652)
## The plot sprite (204x139) is drawn at this scale, centred on PLOT_RECT.
const PLOT_SCALE := 0.52
const POUR := preload("res://assets/audio/garden/pour.wav")
## How long the water is poured before he speaks again.
const POUR_SECONDS := 1.9
## Seconds the freshly watered soil shows before the sprouts appear.
const SPROUT_DELAY := 1.4
## The sockets: id, where the flower stands (foot point), the item it takes, the flower's name and its planted picture.
const SOCKETS := [
	{"id": "1", "pos": Vector2(440, 500), "item": "wildflower_bluebell", "name": "bluebells", "art": "planted_bluebell"},
	{"id": "2", "pos": Vector2(400, 600), "item": "wildflower_daisy", "name": "daisies", "art": "planted_daisy"},
	{"id": "3", "pos": Vector2(450, 700), "item": "wildflower_lavender", "name": "lavender", "art": "planted_lavender"},
]
## The planted flowers (about 114 px wide) are drawn at this scale.
const PLANTED_SCALE := 0.6
## The finale's border dressing, each {pos (foot point), art, scale, overhead}. What stands on the lawn is solid (_solid). All of it lies clear of the path
## corridor (x 640-820, y 430-840) and of the solids (data/exterior_home_collision.json); "overhead" pieces hang above the player.
const BORDER := [
	{"pos": Vector2(590, 478), "art": "pots_pair", "scale": 0.55},
	{"pos": Vector2(525, 498), "art": "planter_box", "scale": 0.6},
	{"pos": Vector2(1010, 440), "art": "flower_border_lights", "scale": 0.7},
	{"pos": Vector2(868, 478), "art": "pot_pink", "scale": 0.5},
	{"pos": Vector2(912, 488), "art": "pot_white", "scale": 0.5},
	{"pos": Vector2(753, 742), "art": "string_lights", "scale": 1.45, "overhead": true},
	{"pos": Vector2(658, 345), "art": "house_sign", "scale": 0.55, "hangs": true},
]

var _host: Node2D
var _busy := false
var _key := ""
var _plot_node: Sprite2D
var _socket_ground := {}
var _flower_nodes := {}
## The marks over the spots where something is to be done now: interactable id -> Mark.
var marks := {}
var _border_nodes: Array = []
## The plot stays dry in the picture until the water is on it.
var _still_dry := false
var _pour := AudioStreamPlayer.new()
## Solids that wait until Oliver has stepped off their place: each {"shape", "area"}.
var _waiting: Array = []


## The plot: dry soil, dark watered soil for a moment after watering, then the sprouts. `wet` is true from the watering on.
class PlotSprite extends Sprite2D:
	var wet := false
	var _shown := ""

	func show_state(is_wet: bool, animate: bool) -> void:
		wet = is_wet
		if not is_wet:
			_use("plot_dry")
		elif animate and _shown == "plot_dry":
			_use("plot_watered")
			var timer := get_tree().create_timer(SPROUT_DELAY)
			timer.timeout.connect(func():
				if is_instance_valid(self) and wet:
					_use("plot_sprout"))
		elif _shown != "plot_watered":
			_use("plot_sprout")

	func _use(art: String) -> void:
		_shown = art
		texture = load(ART_DIR + art + ".png")


## A socket's bare soil, a flattened mound drawn in code.
class Mound extends Node2D:
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 26.0, Color("#8a6a4a"))
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 24, Color(0, 0, 0, 0.3), 2.0)


## Shows where to plant or water: a gold ring that breathes round the spot, over the grass and the flowers, the flower that belongs there
## seen faintly, and an arrow pointing down at it until Oliver is close.
class Mark extends Node2D:
	const GOLD := Color("#ffd76a")
	const INK := Color(0.16, 0.09, 0.03)
	const CLOSE := 75.0
	var half := Vector2(38, 19)
	var host: Node2D
	var _time := 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var breath := 0.5 + 0.5 * sin(_time * 3.4)
		draw_colored_polygon(_ring(0.0).slice(0, 40), Color(GOLD, 0.28 + 0.22 * breath))
		draw_polyline(_ring(0.0), Color(INK, 0.7), 8.0, true)
		draw_polyline(_ring(0.0), GOLD.lightened(0.25 * breath), 4.5, true)
		draw_polyline(_ring(5.0 + 10.0 * breath), Color(GOLD, 0.8 * (1.0 - breath)), 3.0, true)
		if host.player.position.distance_to(position) < CLOSE:
			return
		var tip := Vector2(0, -half.y - 42.0 - 7.0 * breath)
		var shape := PackedVector2Array([tip, tip + Vector2(-17, -19), tip + Vector2(-7, -19), tip + Vector2(-7, -38), tip + Vector2(7, -38), tip + Vector2(7, -19), tip + Vector2(17, -19)])
		draw_colored_polygon(shape, GOLD)
		shape.append(shape[0])
		draw_polyline(shape, INK, 2.5, true)

	func _ring(wider: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 41:
			points.append(Vector2.from_angle(TAU * i / 40.0) * (half + Vector2(wider, wider * 0.6)))
		return points


func _init(host: Node2D) -> void:
	_host = host


func _ready() -> void:
	_pour.stream = POUR
	_pour.bus = &"Sound"
	add_child(_pour)
	_sync()


func _physics_process(_delta: float) -> void:
	_sync()
	for solid in _waiting.duplicate():
		if not _under_feet(solid.area):
			solid.shape.disabled = false
			_waiting.erase(solid)


## Makes the foot of something on the lawn solid, so that Oliver walks round it. If he stands there (he plants the flowers at his feet, or a
## save has him there) it waits until he is off it.
func _solid(area: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = area.get_center()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = area.size
	shape.disabled = true
	body.add_child(shape)
	_host.add_child(body)
	_waiting.append({"shape": shape, "area": area})


## The ground his feet cover (CharacterSprite.feet_collider: a capsule 18 wide and 12 deep, before its scale).
func _under_feet(area: Rect2) -> bool:
	var size: Vector2 = Vector2(18, 12) * _host.PLAYER_SCALE / CharacterSprite.FEET_REFERENCE_SCALE
	return area.intersects(Rect2(_host.player.position - Vector2(size.x / 2.0, size.y), size).grow(1.0))


## The foot of a piece as it lies on the lawn: its lower half, a little narrower than the picture.
func _foot(sprite: Sprite2D) -> Rect2:
	var size := sprite.texture.get_size() * sprite.scale
	return Rect2(sprite.position.x - size.x * 0.42, sprite.position.y - size.y * 0.4, size.x * 0.84, size.y * 0.47)


## Oliver planted this where he stands: he takes a step back from it, to its near side.
func _step_off(flower: Sprite2D) -> void:
	var area := _foot(flower)
	if _under_feet(area):
		var deep: float = 12.0 * _host.PLAYER_SCALE / CharacterSprite.FEET_REFERENCE_SCALE
		create_tween().tween_property(_host.player, "position:y", area.end.y + deep + 3.0, 0.3)


func _world() -> Dictionary:
	return SaveSystem.state.world_state


func _active() -> bool:
	return str(_world().get("opening_stage", "")) == "done"


func _plot_available() -> bool:
	return _active() and (_world().get("garden_plot_watered", false) == true or MissionTracker.active_mission() == "EV-MQ-002")


func _sockets_shown() -> bool:
	# Nothing is drawn or offered on the lawn before the flowers are gathered (day 2 shows no unlabelled spots).
	return _active() and (_world().get("garden_flowers_done", false) == true or not _done_sockets().is_empty() or _world().get("garden_decorated", false) == true)


func _done_sockets() -> Array:
	var done = _world().get("garden_sockets", [])
	return done if done is Array else []


## Rebuilds what is shown when the saved state it depends on has changed.
func _sync() -> void:
	var world := _world()
	var key := "%s|%s|%s|%s|%s|%s|%s|%s" % [_ready_to_plant(), _still_dry, _plot_available(), world.get("garden_plot_watered", false), _sockets_shown(), str(_done_sockets()), world.get("garden_decorated", false), _active()]
	if key == _key:
		return
	_key = key
	_rebuild_interactables()
	_rebuild_sprites()
	_rebuild_marks()


func _rebuild_interactables() -> void:
	var kept: Array = []
	for item in _host.interactables:
		if not str(item.get("id", "")).begins_with("garden_"):
			kept.append(item)
	if _plot_available() and _world().get("garden_plot_watered", false) != true:
		kept.append({"id": "garden_plot", "pos": PLOT_SPOT, "label": "Water the garden plot"})
	if _sockets_shown():
		for socket in SOCKETS:
			if not _done_sockets().has(socket.id):
				kept.append({"id": "garden_socket_" + socket.id, "pos": socket.pos, "label": "Plant %s here" % socket.name})
	_host.interactables = kept


## The sockets he can plant now: with the can, and the flower that belongs there.
func _ready_to_plant() -> Array:
	var bag: Dictionary = SaveSystem.state.inventory
	if not _sockets_shown() or int(bag.get("watering_can", 0)) <= 0:
		return []
	return SOCKETS.filter(func(s): return not _done_sockets().has(s.id) and int(bag.get(s.item, 0)) > 0).map(func(s): return s.id)


func _rebuild_marks() -> void:
	for id in marks:
		marks[id].queue_free()
	marks = {}
	if _plot_available() and _world().get("garden_asked", false) == true and _world().get("garden_plot_watered", false) != true:
		marks["garden_plot"] = _mark(PLOT_RECT.get_center(), Vector2(72, 44))
	for id in _ready_to_plant():
		var socket := _socket(id)
		var mark := _mark(socket.pos, Vector2(38, 19))
		var ghost := Sprite2D.new()
		ghost.texture = load(ART_DIR + socket.art + ".png")
		ghost.scale = Vector2.ONE * PLANTED_SCALE
		ghost.offset = Vector2(0, -ghost.texture.get_height() * 0.4)
		ghost.modulate = Color(1, 1, 1, 0.65)
		mark.add_child(ghost)
		marks["garden_socket_" + id] = mark


func _mark(at: Vector2, half: Vector2) -> Mark:
	var mark := Mark.new()
	mark.host = _host
	mark.half = half
	mark.position = at
	# On the ground, over the grass, the bare soil and the plot, under everybody's feet.
	mark.z_index = -1
	_host.add_child(mark)
	return mark


func _rebuild_sprites() -> void:
	if not _active():
		return
	if _plot_available():
		var wet: bool = _world().get("garden_plot_watered", false) == true and not _still_dry
		var fresh := _plot_node == null
		if fresh:
			_plot_node = PlotSprite.new()
			_plot_node.name = "GardenPlot"
			_plot_node.position = PLOT_RECT.get_center()
			_plot_node.scale = Vector2.ONE * PLOT_SCALE
			_plot_node.z_index = -1
			_host.add_child(_plot_node)
			_solid(PLOT_RECT)
			_plot_node.show_state(false, false)
		# Watered just now (the plot was shown dry): the dark soil first, the sprouts a moment later.
		_plot_node.show_state(wet, not fresh)
	if _sockets_shown():
		for socket in SOCKETS:
			if not _socket_ground.has(socket.id):
				var mound := Mound.new()
				mound.position = socket.pos
				mound.z_index = -1
				_host.add_child(mound)
				_socket_ground[socket.id] = mound
			if _done_sockets().has(socket.id) and not _flower_nodes.has(socket.id):
				_flower_nodes[socket.id] = _piece(socket.pos, socket.art, PLANTED_SCALE, false)
				_solid(_foot(_flower_nodes[socket.id]))
				_socket_ground[socket.id].visible = false  # the planted flower stands on it
	if _world().get("garden_decorated", false) == true and _border_nodes.is_empty():
		for entry in BORDER:
			var node := _piece(entry.pos, entry.art, entry.scale, entry.get("overhead", false))
			_border_nodes.append(node)
			if not entry.get("overhead", false) and not entry.get("hangs", false):
				_solid(_foot(node))


## A picture standing on the lawn, its foot point at `pos` (the picture's lower part), sorted with the player; an overhead one
## hangs above everything instead.
func _piece(pos: Vector2, art: String, scale: float, overhead: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = "Garden_" + art
	sprite.texture = load(ART_DIR + art + ".png")
	sprite.scale = Vector2.ONE * scale
	sprite.position = pos
	if overhead:
		sprite.offset = Vector2.ZERO
		sprite.z_index = 10
		_host.add_child(sprite)
	else:
		sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.4)
		_host.add_figure(sprite)
	return sprite


func _blocked() -> bool:
	return _busy or _host.scripted or _host.transitioning or _host.scene_dialogue.is_open or HudEvents.screen_open


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or _blocked() or not _active():
		return
	var nearby: Dictionary = _host.nearby
	var id := str(nearby.get("id", ""))
	# Handled here, so the same key press does not also reach the scene and click through the line just opened.
	if id == "garden_plot":
		get_viewport().set_input_as_handled()
		interact_plot()
	elif id.begins_with("garden_socket_"):
		get_viewport().set_input_as_handled()
		interact_socket(id.trim_prefix("garden_socket_"))


## Waters the plot with the starter kit. Writes the flag first, then shows the result.
func interact_plot() -> void:
	if _busy or not _plot_available() or _world().get("garden_plot_watered", false) == true:
		return
	_busy = true
	_still_dry = true
	_world()["garden_plot_watered"] = true
	SaveSystem.save_game()
	_sync()
	await _host.scene_dialogue.say("Oliver", [
		{"text": "Starter kit, one patch of bare soil. Here goes.", "emotion": "thinking"},
	])
	# The water is heard, the soil darkens, and then he looks at it.
	_pour.play()
	_still_dry = false
	_sync()
	_host.scripted = true
	await get_tree().create_timer(POUR_SECONDS).timeout
	_host.scripted = false
	await _host.scene_dialogue.say("Oliver", [
		{"text": "There. It already looks darker, and I think I see a little green coming through.", "emotion": "smile"},
		{"text": "And the day is gone again. That's enough for today. Time for bed.", "emotion": "neutral"},
	])
	MissionTracker.update()
	_busy = false


## Plants one socket's flower, if Oliver has the watering can and that flower.
func interact_socket(socket_id: String) -> void:
	var socket: Dictionary = _socket(socket_id)
	if _busy or socket.is_empty() or not _sockets_shown() or _done_sockets().has(socket_id):
		return
	_busy = true
	var world := _world()
	if world.get("garden_flowers_done", false) != true:
		await _host.scene_dialogue.say("Oliver", [{"text": "I should gather the wildflowers first. Amelia wants three kinds from the forest.", "emotion": "thinking"}])
		_busy = false
		return
	if int(SaveSystem.state.inventory.get("watering_can", 0)) <= 0:
		await _host.scene_dialogue.say("Oliver", [{"text": "I will need the old watering can for this. Henry said it is in the shed at the Community Garden.", "emotion": "thinking"}])
		_busy = false
		return
	if int(SaveSystem.state.inventory.get(socket.item, 0)) <= 0:
		await _host.scene_dialogue.say("Oliver", [{"text": "I do not have any %s with me for this spot." % socket.name, "emotion": "confused"}])
		_busy = false
		return
	# State first: the flower is used up and the socket is recorded before anything is said.
	SaveSystem.remove_item(socket.item, 1)
	var done: Array = _done_sockets().duplicate()
	done.append(socket_id)
	world["garden_sockets"] = done
	var finished: bool = done.size() >= SOCKETS.size() and world.get("garden_decorated", false) != true
	if finished:
		_reward_finale()
	else:
		SaveSystem.save_game()
	_sync()
	_step_off(_flower_nodes[socket_id])
	_pour.play()
	await _host.scene_dialogue.say("Amelia", _comment(socket_id))
	if finished:
		# The finale runs exactly once, so this curiosity is said once.
		await _host.scene_dialogue.say("Amelia", [
			{"text": "Odd. One of the new flowers is already in bloom, out of season. Funny little thing.", "emotion": "thinking"},
		])
		await _host.scene_dialogue.say("Amelia", [
			{"text": "Look at it, Oliver. Our front garden. It finally feels like ours.", "emotion": "happy"},
			{"text": "Thank you for doing this with me. I think we have found a bit of Evervale's kindness here.", "emotion": "smile"},
		])
		# The full-screen dialogue hides the HUD, so the notices wait until it has closed.
		HudEvents.notification_requested.emit("Amelia +15 affinity")
		# A new notice replaces the one showing, so the completion waits for the first to be read.
		_complete_after_notice()
		_busy = false
		return
	# The mission completes (and says so) only now. If the game is quit during the dialogue, the state is already saved
	# and the next scene entry's MissionTracker.update() completes it.
	MissionTracker.update()
	_busy = false


## How long the +15 notice is left alone before the mission completes (and shows its own notice).
var notice_gap := 2.6


## Completes the mission once the first finale notice has been on screen for notice_gap seconds. A timer node, so leaving the scene
## simply drops it (the next scene entry's MissionTracker.update() completes the mission from the saved state).
func _complete_after_notice() -> void:
	if notice_gap <= 0.0:
		MissionTracker.update()
		return
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = notice_gap
	add_child(timer)
	timer.timeout.connect(func():
		MissionTracker.update()
		timer.queue_free())
	timer.start()


## The finale's rewards, given once. The flag is written before anything is granted.
func _reward_finale() -> void:
	var world := _world()
	world["garden_decorated"] = true
	world["evt010_ready"] = true
	var discovered: Array = SaveSystem.state.discovered_locations
	if not discovered.has("greenhouse"):
		discovered.append("greenhouse")
	SaveSystem.add_affinity("amelia_bennett", 15)
	SaveSystem.save_game()


func _socket(socket_id: String) -> Dictionary:
	for socket in SOCKETS:
		if socket.id == socket_id:
			return socket
	return {}


func _comment(socket_id: String) -> Array:
	match socket_id:
		"1":
			return [{"text": "Bluebells. They remind me of the woods near my grandmother's house.", "emotion": "smile"}]
		"2":
			return [{"text": "Daisies always look cheerful, even in a bad light. Perfect.", "emotion": "happy"}]
	return [{"text": "Lavender. Smell that. Now the garden has a scent as well.", "emotion": "laughing"}]
