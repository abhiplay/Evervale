extends Node2D
## The birds: swallows that cross the town map in small flocks, gulls that circle its coast, and the gulls of the Beach and Viewpoint scenes, where some
## stand about on the ground until Oliver or Charlie comes near and then fly up, to land again when it is quiet. Only to look at: nothing here
## can be clicked, blocks the way or is saved.
## No class_name: add it with add_to(scene, place), after the scene has its player.

const ART := "res://assets/characters/birds/"
const FRAMES := 4
## One wing beat, as frames of the strip.
const BEAT := [0, 1, 2, 3, 2, 1]
const BEAT_FPS := 13.0
## Flying birds are drawn over the trees and roofs of a scene (6) and Oliver on the map (5), under the map's fog and names.
const SKY_Z := 6
## How near (in picture pixels) Oliver or Charlie may come to a gull on the ground, and how far they must be before it lands again.
const SCARE := 120.0
const CALM := 230.0

## Where each place has its birds, in picture pixels. "circle": [centre, half width and height of the round, seconds for a round (negative: the other way
## about)]. "ground": where gulls stand, and which way they face (a third word: up on something, not on the ground). "flocks": swallows cross the picture now and then.
const PLACES := {
	"map": {"gull": "gull_fly_map", "size": Vector2(1670, 941), "flocks": true, "shadow": Vector2(9, 20), "circle": [
		[Vector2(1300, 215), Vector2(105, 48), 17.0], [Vector2(1330, 235), Vector2(150, 70), -24.0], [Vector2(1400, 190), Vector2(80, 60), 14.0],
		[Vector2(1400, 75), Vector2(95, 45), -15.0], [Vector2(1450, 95), Vector2(120, 62), 21.0],
	], "ground": []},
	"beach": {"gull": "gull_fly", "size": Vector2(1600, 900), "flocks": false, "shadow": Vector2(34, 82), "circle": [
		[Vector2(1190, 250), Vector2(300, 150), 19.0], [Vector2(1080, 380), Vector2(420, 210), -26.0], [Vector2(1300, 480), Vector2(200, 130), 15.0],
		[Vector2(720, 470), Vector2(430, 260), -30.0],
	], "ground": [[Vector2(1080, 420), 1], [Vector2(1118, 462), -1], [Vector2(720, 700), 1], [Vector2(890, 180), -1, "on the boat"]]},
	"viewpoint": {"gull": "gull_fly", "size": Vector2(1600, 900), "flocks": false, "shadow": Vector2(40, 96), "circle": [
		[Vector2(1330, 330), Vector2(210, 220), 18.0], [Vector2(1200, 420), Vector2(360, 260), -27.0], [Vector2(1390, 600), Vector2(150, 170), 14.0],
		[Vector2(560, 470), Vector2(400, 230), 31.0],
	], "ground": [[Vector2(905, 690), 1], [Vector2(700, 760), -1], [Vector2(740, 250), 1]]},
}

var scene
var place: Dictionary
## The birds: {kind: "circle", "ground" or "flock", sprite, shadow, at, clock...}.
var birds: Array[Dictionary] = []
var _to_flock := 2.5
var _rng := RandomNumberGenerator.new()


static func add_to(host: Node2D, id: String) -> Node2D:
	if not PLACES.has(id):
		return null
	var node: Node2D = load("res://scripts/birds.gd").new()
	node.name = "Birds"
	node.scene = host
	node.place = PLACES[id]
	host.add_child(node)
	return node


func _ready() -> void:
	z_index = SKY_Z
	_rng.randomize()
	for round_trip in place.circle:
		var bird := _flier("circle", place.gull)
		bird.merge({"round": round_trip, "turn": _rng.randf() * TAU})
		birds.append(bird)
	for spot in place.ground:
		_stand(spot)
	_process(0.0)


func _flier(kind: String, art: String) -> Dictionary:
	var shadow := _sprite(art)
	shadow.modulate = Color(0.02, 0.04, 0.08, 0.2)
	add_child(shadow)
	var sprite := _sprite(art)
	add_child(sprite)
	return {"kind": kind, "sprite": sprite, "shadow": shadow, "at": Vector2.INF, "clock": _rng.randf() * 4.0, "beats": 3, "glide": _rng.randf_range(1.0, 3.0)}


func _sprite(art: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + art + ".png")
	sprite.hframes = FRAMES
	return sprite


## A gull on the ground, sorted with the people of the scene by its feet.
func _stand(spot: Array) -> void:
	var sprite := _sprite("gull_ground")
	sprite.name = "Gull"
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0 + 1.0)
	sprite.flip_h = spot[1] < 0
	sprite.position = spot[0]
	scene._depth_root.add_child(sprite)
	birds.append({"kind": "ground", "sprite": sprite, "home": spot[0], "state": "down", "wait": _rng.randf_range(1.0, 4.0), "flier": {}, "at": spot[0]})


func _process(delta: float) -> void:
	for bird in birds:
		match bird.kind:
			"circle":
				_circle(bird, delta)
			"ground":
				_ground(bird, delta)
			"flock":
				_cross(bird, delta)
	for bird in birds.filter(func(b): return b.get("gone", false)):
		bird.sprite.queue_free()
		bird.shadow.queue_free()
		birds.erase(bird)
	if place.flocks:
		_to_flock -= delta
		if _to_flock <= 0.0:
			_to_flock = _rng.randf_range(9.0, 17.0)
			_send_flock()


## Round and round, drifting a little so that no two rounds are the same.
func _circle(bird: Dictionary, delta: float) -> void:
	var trip: Array = bird.round
	bird.turn += delta * TAU / float(trip[2])
	var t: float = bird.turn
	var wide: float = 1.0 + 0.16 * sin(t * 0.37)
	var at: Vector2 = trip[0] + Vector2(cos(t) * trip[1].x * wide, sin(t) * trip[1].y * wide) + Vector2(sin(t * 0.23), cos(t * 0.31)) * trip[1].y * 0.3
	_fly_to(bird, at, delta)


## Puts a flying bird at a point, turned the way it goes, its shadow on the ground below, and beats its wings: a few beats, then a glide.
func _fly_to(bird: Dictionary, at: Vector2, delta: float, restless: bool = false) -> void:
	if bird.at != Vector2.INF and at.distance_to(bird.at) > 0.01:
		bird.sprite.rotation = lerp_angle(bird.sprite.rotation, (at - bird.at).angle() + PI / 2.0, 1.0 if bird.get("fresh", true) else minf(1.0, delta * 8.0))
		bird.fresh = false
	bird.at = at
	bird.clock += delta
	var frame := 0
	var beating: float = bird.beats * BEAT.size() / BEAT_FPS
	if restless or bird.clock < beating:
		frame = BEAT[int(bird.clock * BEAT_FPS) % BEAT.size()]
	elif bird.clock > beating + bird.glide:
		bird.clock = 0.0
		bird.beats = _rng.randi_range(2, 5)
		bird.glide = _rng.randf_range(1.2, 3.5)
	var lift: float = bird.get("lift", 1.0)
	bird.sprite.frame = frame
	bird.sprite.position = at
	bird.shadow.frame = frame
	bird.shadow.position = at + place.shadow * lift
	bird.shadow.rotation = bird.sprite.rotation


## --- swallows ---

## Three to six swallows, side by side and a little apart, over the whole map from one side to the other on a gentle bend.
func _send_flock() -> void:
	var size: Vector2 = place.size
	var from := Vector2(-60.0, _rng.randf_range(80.0, size.y - 120.0))
	var to := Vector2(size.x + 60.0, _rng.randf_range(80.0, size.y - 120.0))
	if _rng.randf() < 0.5:
		var other := from
		from = to
		to = other
	var bend := (from + to) / 2.0 + Vector2(0, _rng.randf_range(-260.0, 260.0))
	var seconds := _rng.randf_range(11.0, 15.0)
	for i in _rng.randi_range(3, 6):
		var bird := _flier("flock", "swallow_fly_map")
		var apart := Vector2(-(i + 1) / 2 * 44.0 + _rng.randf_range(-8, 8), (1 if i % 2 == 0 else -1) * (i + 1) / 2 * 36.0 + _rng.randf_range(-7, 7))
		bird.merge({"way": [from, bend, to], "apart": apart, "along": 0.0, "seconds": seconds})
		birds.append(bird)


func _cross(bird: Dictionary, delta: float) -> void:
	bird.along += delta / float(bird.seconds)
	var k: float = bird.along
	var way: Array = bird.way
	var at: Vector2 = way[0].lerp(way[1], k).lerp(way[1].lerp(way[2], k), k)
	var heading: Vector2 = way[0].lerp(way[1], k).direction_to(way[1].lerp(way[2], k))
	_fly_to(bird, at + bird.apart.rotated(heading.angle()) + Vector2(0, sin(k * 40.0 + bird.apart.y) * 4.0), delta, sin(k * 25.0 + bird.apart.x) > -0.3)
	if k >= 1.05:
		bird.gone = true


## --- gulls on the ground ---

func _ground(bird: Dictionary, delta: float) -> void:
	match bird.state:
		"down":
			bird.wait -= delta
			if bird.wait <= 0.0:
				_fidget(bird)
			if _nearest_walker(bird.home) < SCARE:
				_take_off(bird)
		"away":
			_circle(bird.flier, delta)
			bird.flier.lift = minf(1.0, bird.flier.lift + delta)
			bird.wait -= delta
			if bird.wait <= 0.0 and _nearest_walker(bird.home) > CALM:
				bird.state = "landing"
				bird.from = bird.flier.at
				bird.along = 0.0
		"up", "landing":
			var landing: bool = bird.state == "landing"
			bird.along = minf(1.0, bird.along + delta / (2.6 if landing else 1.8))
			var k := smoothstep(0.0, 1.0, bird.along)
			bird.flier.lift = 1.0 - k if landing else k
			_fly_to(bird.flier, bird.from.lerp(bird.home if landing else bird.to, k), delta, true)
			if landing and _nearest_walker(bird.home) < SCARE:
				_go_up(bird, bird.flier.at)
			elif bird.along >= 1.0:
				if landing:
					_settle(bird)
				else:
					bird.state = "away"


## Looks round, pecks, preens or takes a step, each for a little while.
func _fidget(bird: Dictionary) -> void:
	var next: int = [0, 0, 1, 2, 2, 3][_rng.randi_range(0, 5)]
	bird.sprite.frame = next
	bird.wait = _rng.randf_range(0.5, 0.9) if next >= 2 else _rng.randf_range(1.4, 4.0)
	if next == 0 and _rng.randf() < 0.25:
		bird.sprite.flip_h = not bird.sprite.flip_h


func _take_off(bird: Dictionary) -> void:
	bird.sprite.visible = false
	bird.flier = _flier("ground", place.gull)
	_go_up(bird, bird.home)


## Up from a point, to join one of the rounds.
func _go_up(bird: Dictionary, from: Vector2) -> void:
	var trip: Array = place.circle[_rng.randi_range(0, place.circle.size() - 1)]
	bird.flier.round = trip
	bird.flier.turn = _rng.randf() * TAU
	var there := {"round": trip, "turn": bird.flier.turn}
	bird.from = from
	bird.to = trip[0] + Vector2(cos(there.turn) * trip[1].x * (1.0 + 0.16 * sin(there.turn * 0.37)), sin(there.turn) * trip[1].y * (1.0 + 0.16 * sin(there.turn * 0.37))) \
		+ Vector2(sin(there.turn * 0.23), cos(there.turn * 0.31)) * trip[1].y * 0.3
	bird.along = 0.0
	bird.state = "up"
	bird.wait = _rng.randf_range(9.0, 16.0)


func _settle(bird: Dictionary) -> void:
	bird.flier.sprite.queue_free()
	bird.flier.shadow.queue_free()
	bird.flier = {}
	bird.state = "down"
	bird.sprite.visible = true
	bird.sprite.frame = 0
	bird.wait = _rng.randf_range(1.5, 3.0)


## How far the nearer of Oliver and Charlie is.
func _nearest_walker(from: Vector2) -> float:
	var nearest: float = from.distance_to(scene.player.position)
	var dog := scene._depth_root.get_node_or_null("Charlie") as Node2D
	return nearest if dog == null else minf(nearest, from.distance_to(dog.position))
