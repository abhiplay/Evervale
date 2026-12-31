extends Node2D
## Samuel's cow and hens on the Farm. The cow stands by the trough at a heap of hay: she chews, swings her tail, eats, and looks at Oliver
## when he comes near; nobody walks through her. The hens wander about the yard, peck, and run from his feet; they block nothing.
## Only to look at: nothing here is saved. No class_name: add it with add_to(scene), after the scene has its player.

const ART := "res://assets/characters/farm/"
## Where the cow's feet are, and the ground she stands on with her hay.
const COW := Vector2(722, 646)
const COW_SOLID := Rect2(664, 624, 188, 30)
## How tall she stands in the strip and in the scene, and the ground line of the strip.
const COW_TALL := Vector2(272, 112)
const COW_GROUND := 288.0
## A heap cut out of the hay on the cart, in picture pixels, and where its foot lies.
const HAY := [Vector2(907, 402), Vector2(914, 391), Vector2(926, 384), Vector2(940, 376), Vector2(958, 373), Vector2(976, 376), Vector2(990, 384), Vector2(992, 390), Vector2(975, 398), Vector2(956, 406), Vector2(938, 412), Vector2(920, 410)]
const HAY_FROM := Vector2(950, 412)
const HAY_AT := Vector2(812, 655)
## What she does, as [picture, seconds].
const STAND := [[0, 1.6]]
const CHEW := [[1, 0.34], [0, 0.34], [1, 0.34], [0, 0.34], [1, 0.34], [0, 0.34], [1, 0.34], [0, 0.6]]
const TAIL := [[2, 0.14], [3, 0.2], [2, 0.12], [0, 0.14], [2, 0.14], [3, 0.2], [2, 0.14], [0, 0.8]]
const EAT := [[6, 0.35], [7, 3.2], [6, 0.3], [7, 2.6], [6, 0.4], [0, 0.5]]
const LOOK := [[4, 2.6]]
const CALL := [[4, 0.4], [5, 0.9], [4, 1.6]]
## How near Oliver comes before she looks at him.
const NOTICE := 150.0

## The hens: [strip, where she wanders].
const HENS := [["hen_white", Rect2(462, 585, 120, 100)], ["hen_brown", Rect2(470, 600, 130, 88)], ["hen_black", Rect2(456, 520, 110, 90)],
	["hen_brown", Rect2(1010, 640, 95, 50)], ["hen_white", Rect2(765, 400, 60, 90)], ["hen_white", Rect2(1040, 440, 80, 50)]]
const HEN_TALL := Vector2(220, 39)
const STROLL := 26.0
const RUN := 125.0
const SCARE := 52.0

var scene
var cow: Sprite2D
var hens: Array[Dictionary] = []
var _doing: Array = STAND
var _step := 0
var _left := 1.0
var _greeted := false
var _rng := RandomNumberGenerator.new()


static func add_to(host: Node2D) -> Node2D:
	var node: Node2D = load("res://scripts/farm_animals.gd").new()
	node.name = "FarmAnimals"
	node.scene = host
	host.add_child(node)
	return node


func _ready() -> void:
	_rng.randomize()
	_add_cow()
	for entry in HENS:
		_add_hen(entry[0], entry[1])


func _process(delta: float) -> void:
	_tend_cow(delta)
	for hen in hens:
		_tend_hen(hen, delta)


# --- The cow ---

func _add_cow() -> void:
	cow = _animal("cow", 8, COW_TALL, COW_GROUND, Vector2(66, 12))
	cow.name = "Cow"
	cow.position = COW
	scene.add_figure(cow)
	var hay := Polygon2D.new()
	hay.name = "CowHay"
	hay.texture = load(scene.PICTURE_PATH)
	hay.uv = PackedVector2Array(HAY)
	hay.polygon = Transform2D(0.0, -HAY_FROM) * PackedVector2Array(HAY)
	hay.position = HAY_AT
	scene.add_figure(hay)
	var body := StaticBody2D.new()
	body.name = "CowBody"
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = COW_SOLID.size
	shape.position = COW_SOLID.get_center()
	body.add_child(shape)
	scene.add_child(body)
	if scene.click_walker != null:
		scene.click_walker.invalidate()


func _tend_cow(delta: float) -> void:
	var near: bool = COW.distance_to(scene.player.position) < NOTICE
	if near and not _greeted:
		_do(CALL if _rng.randf() < 0.4 else LOOK)
	_greeted = near
	_left -= delta
	if _left > 0.0:
		return
	_step += 1
	if _step < _doing.size():
		_show()
	else:
		_do([STAND, CHEW, CHEW, TAIL, EAT, EAT][_rng.randi_range(0, 5)])


func _do(what: Array) -> void:
	_doing = what
	_step = 0
	_show()


func _show() -> void:
	cow.frame = _doing[_step][0]
	_left = _doing[_step][1] * _rng.randf_range(0.9, 1.15)


# --- The hens ---

func _add_hen(strip: String, ground: Rect2) -> void:
	var texture: Texture2D = load(ART + strip + ".png")
	var sprite := _animal(strip, 6, HEN_TALL, texture.get_height() - 3.0, Vector2(13, 4))
	sprite.name = "Hen%d" % (hens.size() + 1)
	var hen := {"sprite": sprite, "ground": ground, "goal": Vector2.INF, "running": false, "wait": _rng.randf_range(0.2, 2.0), "clock": 0.0}
	sprite.position = ground.get_center()
	for i in 12:
		var spot := _spot_in(ground)
		if scene.click_walker.fits(spot):
			sprite.position = spot
			break
	sprite.flip_h = _rng.randf() < 0.5
	scene.add_figure(sprite)
	hens.append(hen)


func _tend_hen(hen: Dictionary, delta: float) -> void:
	var sprite: Sprite2D = hen.sprite
	var feet: Vector2 = _nearest_feet(sprite.position)
	if not hen.running and feet.distance_to(sprite.position) < SCARE:
		_run_from(hen, feet)
	if hen.goal != Vector2.INF:
		hen.clock += delta
		var pace: float = RUN if hen.running else STROLL
		sprite.position = sprite.position.move_toward(hen.goal, pace * delta)
		sprite.frame = [1, 2, 3, 2][int(hen.clock * (13.0 if hen.running else 5.5)) % 4]
		if sprite.position == hen.goal:
			hen.goal = Vector2.INF
			hen.running = false
			sprite.frame = 0
			hen.wait = _rng.randf_range(0.3, 1.4)
		return
	hen.wait -= delta
	if hen.wait > 0.0:
		return
	# Down, two or three pecks, up again; now and then a few steps.
	if sprite.frame == 5:
		sprite.frame = 4
		hen.wait = 0.14
	elif sprite.frame == 4 and _rng.randf() < 0.65:
		sprite.frame = 5
		hen.wait = _rng.randf_range(0.16, 0.4)
	elif sprite.frame == 0 and _rng.randf() < 0.55:
		sprite.frame = 4
		hen.wait = 0.16
	elif sprite.frame == 0:
		_go(hen, _spot_in(hen.ground), false)
		hen.wait = 0.5
	else:
		sprite.frame = 0
		hen.wait = _rng.randf_range(0.5, 2.2)


## Off to the side that is away from the feet, or, where something is in the way, as near to that as there is room.
func _run_from(hen: Dictionary, feet: Vector2) -> void:
	var at: Vector2 = hen.sprite.position
	var away := feet.direction_to(at) if feet != at else Vector2.RIGHT
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		if _go(hen, at + away.rotated(turn) * _rng.randf_range(80.0, 110.0), true):
			return


## Sends her to a spot when the way there is free. She must not end up in the vegetables or on the path into the farm.
func _go(hen: Dictionary, goal: Vector2, running: bool) -> bool:
	var at: Vector2 = hen.sprite.position
	if goal.y > 696.0 or goal.x < 440.0:
		return false
	for i in range(1, 7):
		if not scene.click_walker.fits(at.lerp(goal, i / 6.0)):
			return false
	hen.goal = goal
	hen.running = running
	if absf(goal.x - at.x) > 2.0:
		hen.sprite.flip_h = goal.x < at.x
	return true


func _spot_in(ground: Rect2) -> Vector2:
	return ground.position + Vector2(_rng.randf(), _rng.randf()) * ground.size


func _nearest_feet(from: Vector2) -> Vector2:
	var out: Vector2 = scene.player.position
	for who in ["Amelia", "Charlie"]:
		var other := scene._depth_root.find_child(who, false, false) as Node2D
		if other != null and other.visible and from.distance_to(other.position) < from.distance_to(out):
			out = other.position
	return out


# --- Both ---

## A strip drawn with its ground line at the position, on a soft shadow.
func _animal(strip: String, pictures: int, tall: Vector2, ground: float, shade: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + strip + ".png")
	sprite.hframes = pictures
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.scale = Vector2.ONE * tall.y / tall.x
	sprite.offset = Vector2(0, sprite.texture.get_height() / 2.0 - ground)
	for size in [1.0, 0.72]:
		var shadow := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 28:
			points.append(Vector2.RIGHT.rotated(TAU * i / 28.0) * shade * size / sprite.scale)
		shadow.polygon = points
		shadow.position = Vector2(4, -3) / sprite.scale
		shadow.color = Color(0.16, 0.08, 0.02, 0.2)
		shadow.show_behind_parent = true
		sprite.add_child(shadow)
	return sprite
