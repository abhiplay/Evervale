class_name NpcWander
extends RefCounted
## Walks a townsperson about a small area around where they stand, pausing between walks. Each step is checked against the
## room's solids, the room's picture edge, the shop doors and the way out (an NPC never stands on a trigger), the feet of
## the other people (a small gap is kept) and Amelia. The path to a new target is checked too, so an NPC never walks through
## a wall or a piece of furniture. The townsperson's solid feet (ScenePeople) move with them.
##
## While a dialogue is open everyone stands still; a person Amelia comes within talking range of stops and turns to face her,
## and goes on with their walk (or their pause) when she leaves or the dialogue closes.
##
## Tuning (data/people.json, per person): "wander" is the radius in pixels around where they start (0 or absent: stands
## still); optional "pause": [min, max] seconds standing between walks (default 2 to 6); optional "speed": pixels per second
## (default 55). The pace does not depend on the player's walking-pace setting: it is a fixed walking speed.

const SPEED := 55.0
const PAUSE_MIN := 2.0
const PAUSE_MAX := 6.0
const TARGET_TRIES := 16
## How far apart the checks along a path are, in picture pixels.
const PATH_STEP := 6.0
## A walk that has gone on this long is abandoned, so nobody is stuck walking forever.
const WALK_LIMIT := 12.0
## The gap kept between the feet of two people, and between a person and a shop door or the way out, in pixels.
const FEET_GAP := 6.0
const TRIGGER_MARGIN := 24.0
## When a person's start is not clear (art or solids moved), they are put on the nearest clear spot within this distance.
const SNAP_RANGE := 120.0
## Points on a townsperson's body, from the feet up, relative to the feet. All must be clear of solids, so the figure is
## not drawn over a bench or a counter (the room's picture is drawn behind her, not sorted with her). The head is left out:
## a figure may stand under a wall's lower edge.
const BODY_OFFSETS := [Vector2(0, 0), Vector2(-12, 0), Vector2(12, 0), Vector2(0, -28), Vector2(0, -56)]

## When 0 or more, every person's random walk is seeded from this and their id, so a test replays the same walks. In the game
## it is -1 and every visit is different (the seed comes from the clock).
static var test_seed := -1

## The townsperson's solid feet, moved with them. Set by ScenePeople.
var feet: StaticBody2D
var _sprite: NpcSprite
var _host: Node2D
var _home := Vector2.ZERO
var _radius := 0.0
var _speed := SPEED
var _pause_min := PAUSE_MIN
var _pause_max := PAUSE_MAX
var _rng := RandomNumberGenerator.new()
var _target := Vector2.ZERO
var _walking := false
var _held := false
var _settled := false
var _pause := 0.0
var _walk_time := 0.0


func _init(sprite: NpcSprite, host: Node2D, radius: float, seed_value: int, pause_range := Vector2(PAUSE_MIN, PAUSE_MAX), speed := SPEED) -> void:
	_sprite = sprite
	_host = host
	_home = sprite.position
	_radius = radius
	_speed = speed
	_pause_min = pause_range.x
	_pause_max = maxf(pause_range.x, pause_range.y)
	if test_seed >= 0:
		_rng.seed = seed_value + test_seed
	else:
		_rng.randomize()
	_pause = _rng.randf_range(_pause_min, _pause_max)


## Puts a start that is not clear (a solid on the body, or a trigger) on the nearest clear spot. Called once the room is built.
func settle() -> void:
	if _free(_sprite.position):
		return
	var best := Vector2.INF
	var best_distance := SNAP_RANGE + 1.0
	for ring in range(4, int(SNAP_RANGE), 4):
		for i in 24:
			var candidate := _sprite.position + Vector2.RIGHT.rotated(TAU * i / 24.0) * ring
			if ring < best_distance and _free(candidate):
				best = candidate
				best_distance = ring
		if best != Vector2.INF:
			break
	if best == Vector2.INF:
		push_warning("NpcWander: no clear spot near %s" % _sprite.position)
		return
	_sprite.position = best
	_home = best
	if feet != null:
		feet.position = best


func step(delta: float) -> void:
	if not _settled:
		_settled = true
		settle()
	if _must_hold():
		_hold()
		return
	if _held:
		_held = false
		if not _walking:
			_sprite.stand()
	if not _walking:
		_pause -= delta
		if _pause <= 0.0:
			_begin_walk()
		return
	_walk_time += delta
	var to_target := _target - _sprite.position
	var distance := to_target.length()
	var move := _speed * delta
	if distance <= move:
		_sprite.position = _target
		if feet != null:
			feet.position = _target
		_stop()
		return
	var direction := to_target / distance
	var next := _sprite.position + direction * move
	if _walk_time > WALK_LIMIT or not _free(next) or _meets_player(next):
		_stop()
		return
	_sprite.position = next
	if feet != null:
		feet.position = next
	_sprite.walk(direction)


## Whether this person stands still now: any dialogue is open, or Amelia is within talking range of them.
func _must_hold() -> bool:
	var dialogue = _host.get("scene_dialogue")
	if dialogue != null and dialogue.is_open:
		return true
	return _player_near()


func _player_near() -> bool:
	var player = _host.get("player")
	if player == null:
		return false
	var reach = _host.get("INTERACT_RADIUS")
	return player.position.distance_to(_sprite.position) < (float(reach) if reach != null else 64.0)


## Stands still, turned to Amelia when she is near (otherwise as they were), without using up their pause or their walk.
func _hold() -> void:
	var player = _host.get("player")
	if player != null and _player_near():
		_sprite.face(player.position - _sprite.position)
	elif not _held:
		_sprite.stand()
	_held = true


func _begin_walk() -> void:
	for i in TARGET_TRIES:
		var angle := _rng.randf() * TAU
		var distance := _rng.randf_range(_radius * 0.4, _radius)
		var candidate := _home + Vector2.RIGHT.rotated(angle) * distance
		if _path_free(_sprite.position, candidate):
			_target = candidate
			_walking = true
			_walk_time = 0.0
			return
	_pause = _rng.randf_range(_pause_min, _pause_max)


func _stop() -> void:
	_walking = false
	_pause = _rng.randf_range(_pause_min, _pause_max)
	_sprite.stand()


func _path_free(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / PATH_STEP))
	for i in range(1, steps + 1):
		if not _free(from.lerp(to, float(i) / steps)):
			return false
	return true


## Whether feet at point would touch Amelia's (with a small gap), so a townsperson stops rather than walk into her.
func _meets_player(point: Vector2) -> bool:
	var player = _host.get("player")
	if feet == null or player == null:
		return false
	var mine := SceneWalkers.feet_rect_at(feet, point).grow(2.0)
	return mine.intersects(SceneWalkers.feet_rect(player))


## A place for the feet is free when the whole body is clear (see BODY_OFFSETS), no shop door or exit is under it, and no
## other person's feet are within FEET_GAP of it. A person already that close to another may still move away.
func _free(point: Vector2) -> bool:
	if not body_is_clear(_host, point) or on_trigger(_host, point):
		return false
	if feet == null:
		return true
	var mine := SceneWalkers.feet_rect_at(feet, point).grow(FEET_GAP)
	var now := SceneWalkers.feet_rect(feet).grow(FEET_GAP)
	for other in _host.get_tree().get_nodes_in_group("figures"):
		if other == feet or other.get_parent() != feet.get_parent():
			continue
		var theirs := SceneWalkers.feet_rect(other)
		if mine.intersects(theirs) and not now.intersects(theirs):
			return false
	return true


## Whether point is on (or close to) a shop door or the way out of the room: places that would take Amelia away.
static func on_trigger(host: Node2D, point: Vector2) -> bool:
	var exits = host.get("EXITS")
	for exit in (exits if exits is Array else []):
		if exit is Dictionary and exit.has("rect") and exit.rect.grow(TRIGGER_MARGIN).has_point(point):
			return true
	var gate = host.get("GATE_RECT")
	return gate != null and gate.grow(TRIGGER_MARGIN).has_point(point)


## Whether a townsperson with her feet at point fits there: on the room's picture and with no solid on any part of her body.
static func body_is_clear(host: Node2D, point: Vector2) -> bool:
	var size: Vector2 = host.IMAGE_SIZE
	if point.x < 0.0 or point.y < 0.0 or point.x > size.x or point.y > size.y:
		return false
	var space = host.get_world_2d().direct_space_state
	for offset in BODY_OFFSETS:
		var query := PhysicsPointQueryParameters2D.new()
		query.position = point + offset
		query.collide_with_bodies = true
		query.collide_with_areas = false
		# Only the room's solids count: not Amelia, nor anyone's solid feet (the group "figures").
		query.exclude = _figure_rids(host)
		if not space.intersect_point(query).is_empty():
			return false
	return true


static func _figure_rids(host: Node2D) -> Array[RID]:
	var rids: Array[RID] = []
	for figure in host.get_tree().get_nodes_in_group("figures"):
		if figure is CollisionObject2D:
			rids.append(figure.get_rid())
	if host.player:
		rids.append(host.player.get_rid())
	return rids
