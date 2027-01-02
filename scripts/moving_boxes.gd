extends Node
## Moving in: four boxes and two suitcases stand in the front courtyard, and Oliver pushes them to the front door (data/moving_boxes.json; no
## class_name, load it by path). They are there only once Amelia has asked for them (flag moving_asked, HomePets): before that the courtyard is empty.
## When all are in (flag boxes_moved) the "Our New Home" talk waits inside, and with it the furnished house.
##
## With the mouse: press on a thing, hold, and point where it should go. Oliver walks round behind it and pushes it there, first one way, then
## the other. A click without moving the mouse gives it one push away from him. Where there is no room for him behind it he takes the other
## side and pulls, so a thing in a corner comes out again. With the keys he pushes what he walks against.
## A thing that can no longer be got to the door goes back to where it started, with the sound of a mistake (_send_back).

const DATA := "res://data/moving_boxes.json"
const ART := "res://assets/items/moving/%s.png"
const ASKED := "moving_asked"
const DONE := "boxes_moved"
const IN := "boxes_in"
## Pushing is slower than walking, and one click moves a thing this far (picture pixels).
const SPEED := 118.0
const ONE_PUSH := 58.0
## Nearer than this to where it should be counts as there, along one way.
const NEAR := 5.0
## A press that moves the mouse less than this (screen pixels) is a click.
const CLICK := 10.0
## Nothing is pushed out of the courtyard.
const GROUNDS := Rect2(84, 160, 1462, 620)
const SCUFF := 0.4
## Pointing anywhere here means the front door.
const AT_DOOR := Rect2(672, 235, 152, 200)
## Looking for a way round: how fine, and what a turn costs, in picture pixels.
const TURN_STEP := 12.0
const TURN_COST := 70.0
## How often he looks again at where the mouse points while he pushes, in seconds.
const LOOK := 0.12

## Getting nowhere for this long, he looks whether the thing is stuck; after STUCK_ANYWAY it counts as stuck even if there is
## some way round that he does not see (with the mouse only when it points at free ground or at the door).
const STUCK_AFTER := 1.0
const STUCK_ANYWAY := 2.5
## How fine the search for a way to the door is, in picture pixels.
const SEARCH_STEP := 14.0
const STUCK_NOTICE := "Stuck! It's back where it started."

enum Doing { NOTHING, WALKING, PUSHING }

## What stands in the courtyard: each its data, with "node" (StaticBody2D, the middle of its base line) and "shape".
var things: Array = []
## The thing he is at, and what he does with it.
var held: Dictionary = {}
var doing := Doing.NOTHING
var pulling := false
var _host: Node2D
var _data: Dictionary
var _way := Vector2.ZERO
var _stand := Vector2.ZERO
var _leg_end := Vector2.ZERO
var _look := 0.0
var _led_to := Vector2.INF
var _grip := Vector2.ZERO
var _pressed_at := Vector2.ZERO
var _pressed := false
## Where a single click's push ends, or INF while the mouse leads.
var _goal := Vector2.INF
## Ways that were shut, with where the thing stood then.
var _shut := {}
var _moved := Rect2()
var _rest := 0
var _scuff := 0.0
## How long he has been getting nowhere, and the thing that was let go and is still to be looked at.
var _blocked := 0.0
var _left: Dictionary = {}
var _hover := {}
var _mat: Node2D
var _time := 0.0
## For the tests: where the mouse points, in the picture. INF is the real mouse.
var pointer := Vector2.INF


func _init(host: Node2D = null) -> void:
	_host = host
	name = "MovingBoxes"
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))


static func _world() -> Dictionary:
	return SaveSystem.state.world_state


## Whether the things are not in yet. A save from before this mission, with the house already furnished, has them in.
static func are_outside() -> bool:
	return _world().get(DONE, false) != true and _world().get("our_new_home_done", false) != true \
			and not SaveSystem.state.cutscenes_viewed.has("CS-003") and not SaveSystem.state.completed_missions.has("M01")


## Whether they stand in the courtyard and he is to bring them in now.
static func is_on() -> bool:
	return are_outside() and _world().get(ASKED, false) == true


func _ready() -> void:
	if not is_on():
		return
	for item in _data.items:
		if not _world().get(IN, []).has(item.id):
			_put(item)
	_mat = Node2D.new()
	_mat.name = "DoorMat"
	_mat.z_index = -1
	_mat.draw.connect(_draw_mat)
	_host.add_child(_mat)


func _put(item: Dictionary) -> void:
	var thing: Dictionary = item.duplicate()
	var body := StaticBody2D.new()
	body.name = "Moving_" + item.id
	body.add_to_group("figures") # a walk mask put on the scene leaves it alone
	var shape := RectangleShape2D.new()
	shape.size = Vector2(item.wide, item.deep)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, -item.deep / 2.0)
	body.add_child(collision)
	var shadow := Sprite2D.new()
	shadow.texture = _host._shadow_texture()
	shadow.scale = Vector2(item.wide * 1.35, item.deep * 1.5) / 128.0
	shadow.position = Vector2(0, -item.deep * 0.3)
	shadow.modulate = Color(0, 0, 0, 0.55)
	body.add_child(shadow)
	var picture := Sprite2D.new()
	picture.texture = load(ART % item.picture)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.scale = Vector2.ONE * float(_data.scale)
	picture.centered = false
	picture.offset = Vector2(-picture.texture.get_width() / 2.0, -picture.texture.get_height() + 10)
	body.add_child(picture)
	body.position = Vector2(item.pos[0], item.pos[1])
	thing.node = body
	thing.shape = shape
	thing.sprite = picture
	things.append(thing)
	_host.add_figure(body)


# ---------------------------------------------------------------- the mouse

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or not _may_push():
		return
	var thing := _thing_at(_pointer())
	if thing.is_empty():
		_let_go()
		return
	_take(thing, event.position)
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or not _pressed:
		return
	_pressed = false
	if held.is_empty():
		return
	if event.position.distance_to(_pressed_at) < CLICK:
		var away: Vector2 = _middle(held) - _feet_middle(_host.player.position)
		_goal = held.node.position + _main_way(away) * ONE_PUSH
		_way = Vector2.ZERO
	else:
		_let_go()


func _take(thing: Dictionary, at: Vector2) -> void:
	_let_go()
	held = thing
	_pressed = true
	_pressed_at = at
	_grip = _pointer() - thing.node.position
	_goal = Vector2.INF
	_shut.clear()
	_blocked = 0.0
	_left = {}


func _let_go() -> void:
	_left = held
	_blocked = 0.0
	if doing == Doing.PUSHING:
		_host.scripted = false
		_host.sprite.speed_scale = HudEvents.walk_multiplier()
		_host.sprite.update_movement(Vector2.ZERO)
	elif doing == Doing.WALKING:
		_host.click_walker.cancel()
	doing = Doing.NOTHING
	held = {}
	_way = Vector2.ZERO


func _pointer() -> Vector2:
	return pointer if pointer != Vector2.INF else _host.get_global_mouse_position()


func _may_push() -> bool:
	return not things.is_empty() and is_on() and not _host.transitioning and not _host.scene_dialogue.is_open and not HudEvents.screen_open \
			and (not _host.scripted or doing == Doing.PUSHING)


## The thing under a point: the nearest one in front when two overlap.
func _thing_at(point: Vector2) -> Dictionary:
	var best := {}
	for thing in things:
		var size: Vector2 = thing.sprite.texture.get_size() * float(_data.scale)
		var at: Vector2 = thing.node.position
		if Rect2(at.x - size.x / 2.0, at.y - size.y, size.x, size.y + 4.0).grow(3.0).has_point(point) and (best.is_empty() or at.y > best.node.position.y):
			best = thing
	return best


# ---------------------------------------------------------------- pushing

func _physics_process(delta: float) -> void:
	_rest = maxi(_rest - 1, 0)
	_show_hover()
	if not _may_push():
		if not held.is_empty():
			_pressed = false
			_let_go()
		return
	if held.is_empty():
		if not _left.is_empty() and _rest == 0:
			if things.has(_left) and not _has_way_to_door(_left, true):
				_send_back(_left)
			_left = {}
		_push_with_keys(delta)
		return
	if Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
		_pressed = false
		_let_go()
		return
	# Held still and not moved yet: this may become a click.
	if _goal == Vector2.INF and _way == Vector2.ZERO and _want().length() < CLICK:
		return
	match doing:
		Doing.NOTHING:
			_set_out()
			if doing == Doing.NOTHING and _rest == 0 and not held.is_empty():
				_get_nowhere(delta)
		Doing.WALKING:
			_walk_there()
		Doing.PUSHING:
			_push(delta)


## The mouse leads the held thing and it does not move.
func _get_nowhere(delta: float) -> void:
	var want := _want()
	if absf(want.x) <= NEAR and absf(want.y) <= NEAR:
		_blocked = 0.0
		return
	if _is_stuck(held, true, delta) and (_blocked < STUCK_ANYWAY or AT_DOOR.has_point(_pointer()) or _thing_fits(held, want)):
		_send_back(held)


## Counts the time he gets nowhere.
func _is_stuck(thing: Dictionary, may_pull: bool, delta: float) -> bool:
	var before := _blocked
	_blocked += delta
	return _blocked >= STUCK_ANYWAY or before < STUCK_AFTER and _blocked >= STUCK_AFTER and not _has_way_to_door(thing, may_pull)


## Where the held thing should go: where the mouse leads it. Pointing at the door means the middle of the steps.
func _target() -> Vector2:
	if _goal != Vector2.INF:
		return _goal
	var at := _pointer()
	if AT_DOOR.has_point(at):
		return Vector2(_data.door[0] + _data.door[2] / 2.0, _data.door[1] + _data.door[3] - 30.0)
	return at - _grip


func _want() -> Vector2:
	return _target() - held.node.position


static func _main_way(v: Vector2) -> Vector2:
	return Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y))


## Picks the way to push next and sends him to the side it takes.
func _set_out() -> void:
	if _rest > 0:
		return # the thing has just moved: the solids are up to date in a moment
	_refresh_ground()
	for i in 4:
		var leg := _next_leg()
		if leg == Vector2.ZERO:
			break
		var way := _main_way(leg)
		for pull in [false, true]:
			if _go_to_side(way, pull):
				_leg_end = held.node.position + leg
				return
		_shut[way] = held.node.position
	_way = Vector2.ZERO
	if _goal != Vector2.INF:
		_let_go()


## The first straight stretch of the shortest way to the target in up to three, round whatever is in between. When there is no such way,
## straight towards it as far as it goes. ZERO when it is there, or cannot get nearer.
func _next_leg() -> Vector2:
	var a: Vector2 = held.node.position
	var want := _want()
	if absf(want.x) <= NEAR and absf(want.y) <= NEAR:
		return Vector2.ZERO
	var b := a + want
	var best := Vector2.ZERO
	var best_long := INF
	if _thing_fits(held, want):
		for across in [true, false]: # the middle stretch is up or down, or to the side
			var turns: Array = [a.x, b.x] if across else [a.y, b.y]
			var low := GROUNDS.position.x if across else GROUNDS.position.y
			var high := GROUNDS.end.x if across else GROUNDS.end.y
			for i in int((high - low) / TURN_STEP):
				turns.append(low + i * TURN_STEP)
			for turn in turns:
				var p := Vector2(turn, a.y) if across else Vector2(a.x, turn)
				var q := Vector2(turn, b.y) if across else Vector2(b.x, turn)
				var long := a.distance_to(p) + p.distance_to(q) + q.distance_to(b)
				var legs := [p - a, q - p, b - q].filter(func(leg): return leg.length() > 0.5)
				long += legs.size() * TURN_COST
				if long >= best_long or legs.is_empty() or _is_shut(_main_way(legs[0])):
					continue
				if _way != Vector2.ZERO and _main_way(legs[0]) != _way:
					long += TURN_COST # he is already standing for this one
					if long >= best_long:
						continue
				if _clear(a, p) and _clear(p, q) and _clear(q, b):
					best_long = long
					best = legs[0]
	if best != Vector2.ZERO:
		return best
	var ways: Array[Vector2] = [Vector2(want.x, 0), Vector2(0, want.y)]
	if absf(want.y) > absf(want.x):
		ways.reverse()
	for leg in ways:
		if leg.length() > NEAR and not _is_shut(_main_way(leg)) and _thing_fits(held, _main_way(leg) * 2.0):
			return leg
	return Vector2.ZERO


func _is_shut(way: Vector2) -> bool:
	return _shut.get(way, Vector2.INF).distance_to(held.node.position) < 1.0


## Whether the held thing can slide straight from one place to another.
func _clear(from: Vector2, to: Vector2) -> bool:
	if from == to:
		return true
	var ground := _ground(held)
	ground.position += from - held.node.position
	var other := ground
	other.position += to - from
	return _rect_is_free(ground.merge(other))


func _go_to_side(way: Vector2, pull: bool) -> bool:
	var spot := _side(held, way if pull else -way)
	var walker: ClickWalker = _host.click_walker
	if not walker.fits(spot):
		return false
	var there: bool = _host.player.position.distance_to(spot) <= walker.arrive
	if not there and not walker.go_to(spot):
		return false
	walker.visible = false
	_way = way
	_led_to = _target()
	_stand = spot
	pulling = pull
	doing = Doing.WALKING
	return true


func _walk_there() -> void:
	if _target().distance_to(_led_to) > 12.0: # the mouse has changed its mind
		_led_to = _target()
		_host.click_walker.cancel()
		doing = Doing.NOTHING
		return
	if _host.click_walker.is_walking():
		return
	if _host.player.position.distance_to(_stand) > 12.0:
		_shut[_way] = held.node.position
		doing = Doing.NOTHING
		return
	_host.player.position = _stand
	_host.scripted = true
	doing = Doing.PUSHING
	_scuff = 0.0
	_look = LOOK


func _push(delta: float) -> void:
	_look -= delta
	if _look <= 0.0 and _target().distance_to(_led_to) > 2.0:
		_look = LOOK
		_led_to = _target()
		_shut.clear()
		var leg := _next_leg()
		if leg == Vector2.ZERO or _main_way(leg) != _way:
			_stop_pushing()
			return
		_leg_end = held.node.position + leg
	var left: float = (_leg_end - held.node.position).dot(_way)
	var step := minf(SPEED * HudEvents.walk_multiplier() * delta, left)
	if left <= 0.5 or not _thing_fits(held, _way * step) or not _he_fits(_way * step):
		if left > 0.5:
			_shut[_way] = held.node.position
		_stop_pushing()
		return
	_move(held, _way * step)
	_host.player.position += _way * step
	_host.sprite.speed_scale = 0.75 * HudEvents.walk_multiplier()
	_host.sprite.update_movement(-_way if pulling else _way)
	_sound(delta)
	_look_at_door(held)


## Whether the thing can still be got to the door: pushed and, with the mouse, pulled, a step at a time, with room for him at the side he takes.
func _has_way_to_door(thing: Dictionary, may_pull: bool) -> bool:
	_refresh_ground()
	var start: Vector2 = thing.node.position
	var door := Rect2(_data.door[0], _data.door[1], _data.door[2], _data.door[3])
	var ground := _ground(thing)
	var half: Vector2 = ground.size / 2.0 + _feet_half() + Vector2.ONE * 1.5
	var open: Array[Vector2i] = [Vector2i.ZERO]
	var seen := {Vector2i.ZERO: true}
	while not open.is_empty():
		# The nearest to the door first: with the way free, that is soon there.
		var best := 0
		for i in open.size():
			if (start + open[i] * SEARCH_STEP).distance_squared_to(door.get_center()) < (start + open[best] * SEARCH_STEP).distance_squared_to(door.get_center()):
				best = i
		var cell := open[best]
		open.remove_at(best)
		var by := cell * SEARCH_STEP
		if door.has_point(start + by):
			return true
		for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if seen.has(cell + way):
				continue
			var step := Vector2(way) * SEARCH_STEP
			var here := ground
			here.position += by
			var there := here
			there.position += step
			if not _rect_is_free(here.merge(there), thing):
				continue
			var can := false
			for pull in [false, true] if may_pull else [false]:
				var at: Vector2 = here.get_center() + Vector2(way) * (1.0 if pull else -1.0) * half
				if not _feet_fit(at, thing) or not _feet_fit(at + step, thing):
					continue
				# The first step is the one he has to walk to from where he is now.
				if cell == Vector2i.ZERO and not _can_reach(at - _feet().position):
					continue
				can = true
				break
			if can:
				seen[cell + way] = true
				open.append(cell + way)
	return false


func _feet_fit(at: Vector2, thing: Dictionary) -> bool:
	return _is_free(_feet().shape, Transform2D(_feet().rotation, at), thing)


func _can_reach(spot: Vector2) -> bool:
	var from: Vector2 = _host.player.position
	return from.distance_to(spot) < 16.0 or not _host.click_walker.route(from, [spot] as Array[Vector2]).is_empty()


## Back to where it stood at first, or as near to that as there is room.
func _send_back(thing: Dictionary) -> void:
	_pressed = false
	_let_go()
	_left = {}
	_host.click_walker.cancel()
	var home := Vector2(thing.pos[0], thing.pos[1])
	_move(thing, _free_place(thing, home) - thing.node.position)
	_rest = 3
	_refresh_later()
	HudEvents.menu_sound.emit("wrong")
	HudEvents.notification_requested.emit(STUCK_NOTICE)
	thing.node.modulate.a = 0.0
	thing.node.create_tween().tween_property(thing.node, "modulate:a", 1.0, 0.5)


func _free_place(thing: Dictionary, home: Vector2) -> Vector2:
	var him := Rect2(_feet_middle(_host.player.position) - _feet_half(), _feet_half() * 2.0).grow(3.0)
	for reach in range(0, 400, 10):
		for i in 1 if reach == 0 else 16:
			var at := home + Vector2.from_angle(TAU * i / 16.0) * reach
			var ground := Rect2(at.x - thing.wide / 2.0, at.y - thing.deep, thing.wide, thing.deep)
			if _rect_is_free(ground, thing) and not ground.intersects(him):
				return at
	return home


func _stop_pushing() -> void:
	_host.scripted = false
	_host.sprite.update_movement(Vector2.ZERO)
	doing = Doing.NOTHING
	_rest = 3


## With the keys: what he walks straight against moves with him.
func _push_with_keys(delta: float) -> void:
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if keys == Vector2.ZERO:
		_blocked = 0.0
		return
	var way := _main_way(keys)
	if absf(keys.x * way.y + keys.y * way.x) > 0.5:
		return
	var feet := Rect2(_feet_middle(_host.player.position) - _feet_half(), _feet_half() * 2.0)
	for thing in things:
		var ground := _ground(thing)
		var gap: Vector2 = (ground.get_center() - feet.get_center()).abs() - ground.size / 2.0 - feet.size / 2.0
		var ahead: bool = (ground.get_center() - feet.get_center()).dot(way) > 0.0
		var along := gap.x if way.x != 0.0 else gap.y
		var across := gap.y if way.x != 0.0 else gap.x
		if ahead and along < 3.0 and along > -4.0 and across < -3.0:
			var step := SPEED * HudEvents.walk_multiplier() * delta
			if _thing_fits(thing, way * step):
				_move(thing, way * step)
				_refresh_later()
				_sound(delta)
				_blocked = 0.0
				_look_at_door(thing)
				return
			# He shoves and it does not give: with the keys he cannot pull it out.
			if _is_stuck(thing, false, delta):
				_send_back(thing)
			return


func _move(thing: Dictionary, by: Vector2) -> void:
	_moved = _ground(thing) if not _moved.has_area() else _moved.merge(_ground(thing))
	thing.node.position += by
	_moved = _moved.merge(_ground(thing))


# ---------------------------------------------------------------- room

func _ground(thing: Dictionary) -> Rect2:
	var at: Vector2 = thing.node.position
	return Rect2(at.x - thing.wide / 2.0, at.y - thing.deep, thing.wide, thing.deep)


func _middle(thing: Dictionary) -> Vector2:
	return _ground(thing).get_center()


func _feet() -> CollisionShape2D:
	return _host.click_walker._feet()


func _feet_half() -> Vector2:
	var capsule: CapsuleShape2D = _feet().shape
	return Vector2(capsule.height / 2.0, capsule.radius) # it lies on its side


func _feet_middle(at: Vector2) -> Vector2:
	return at + _feet().position


## Where he stands at a side of a thing, his feet just clear of it.
func _side(thing: Dictionary, side: Vector2) -> Vector2:
	var reach: Vector2 = _ground(thing).size / 2.0 + _feet_half() + Vector2.ONE * 1.5
	return _middle(thing) + side * reach - _feet().position


func _thing_fits(thing: Dictionary, by: Vector2) -> bool:
	var ground := _ground(thing)
	ground.position += by
	return _rect_is_free(ground, thing)


func _rect_is_free(ground: Rect2, thing: Dictionary = held) -> bool:
	if not GROUNDS.encloses(ground):
		return false
	var shape := RectangleShape2D.new()
	shape.size = ground.size - Vector2.ONE
	return _is_free(shape, Transform2D(0.0, ground.get_center()), thing)


func _he_fits(by: Vector2) -> bool:
	return _is_free(_feet().shape, Transform2D(_feet().rotation, _feet_middle(_host.player.position + by)), held)


func _is_free(shape: Shape2D, place: Transform2D, thing: Dictionary) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = place
	query.exclude = [_host.player.get_rid(), thing.node.get_rid()]
	return _host.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## The way-finding grid follows the things as they move.
func _refresh_ground() -> void:
	if _moved.has_area():
		_host.click_walker.refresh(_moved)
		_moved = Rect2()


func _refresh_later() -> void:
	if _rest == 0:
		get_tree().create_timer(0.25).timeout.connect(_refresh_ground)
	_rest = 15


# ---------------------------------------------------------------- the door

func _look_at_door(thing: Dictionary) -> void:
	var door: Array = _data.door
	if Rect2(door[0], door[1], door[2], door[3]).has_point(thing.node.position):
		_bring_in(thing)


func _bring_in(thing: Dictionary) -> void:
	_pressed = false
	_let_go()
	_left = {}
	things.erase(thing)
	var world := _world()
	if not world.has(IN):
		world[IN] = []
	world[IN].append(thing.id)
	var last := things.is_empty()
	if last:
		world[DONE] = true
	_moved = _ground(thing) if not _moved.has_area() else _moved.merge(_ground(thing))
	thing.node.get_child(0).set_deferred("disabled", true)
	SaveSystem.save_game()
	MissionTracker.update()
	SceneSounds.play("box_down", 0.9)
	_refresh_later()
	var tween: Tween = thing.node.create_tween()
	tween.tween_property(thing.node, "position", Vector2(_data.carried_to[0], _data.carried_to[1]), 0.45)
	tween.parallel().tween_property(thing.node, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
	tween.tween_callback(thing.node.queue_free)
	if last:
		_host.scripted = true
		await get_tree().create_timer(0.6).timeout
		_host.scripted = false
		if _mat != null:
			_mat.queue_free()
			_mat = null
		_host.scene_dialogue.say(PlayerCharacter.NAME, _data.done_lines)


func _sound(delta: float) -> void:
	_scuff -= delta * HudEvents.walk_multiplier()
	if _scuff <= 0.0:
		_scuff = SCUFF
		SceneSounds.play("box_push", 0.7)


# ---------------------------------------------------------------- what is seen

func _process(delta: float) -> void:
	if _mat != null:
		_time += delta
		_mat.visible = is_on()
		if _mat.visible:
			_mat.queue_redraw()


## The thing under the mouse, or in his hands, is a little brighter, and the mouse turns into a hand.
func _show_hover() -> void:
	var now: Dictionary = held
	if now.is_empty() and _may_push():
		now = _thing_at(_pointer())
	if is_same(now, _hover) or now.is_empty() and _hover.is_empty():
		return
	if not _hover.is_empty() and is_instance_valid(_hover.node):
		_hover.sprite.modulate = Color.WHITE
	_hover = now
	if not now.is_empty():
		now.sprite.modulate = Color(1.16, 1.14, 1.06)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW if now.is_empty() else Input.CURSOR_POINTING_HAND)


func _exit_tree() -> void:
	if not _hover.is_empty():
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## A soft gold glow on the steps, where the things go.
func _draw_mat() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 2.6)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.85, 0.45, 0.14 + 0.1 * pulse)
	box.border_color = Color(1.0, 0.88, 0.55, 0.55 + 0.35 * pulse)
	box.set_border_width_all(3)
	box.set_corner_radius_all(10)
	_mat.draw_style_box(box, Rect2(700, 352, 96, 82))
