extends Sprite2D
## The tall dark figure of the woods (no class_name; load it by path). It is seen a little better each time, always where the hooded woman is or
## has been: among the trees after she runs from the shed (shed_stranger.gd), behind her in the glass of the cabin window
## (hale_cabin_interior.gd, drawn there), on the far bank after Silas has gone (silas.gd), by the stream on the root path (ambient_events.gd),
## before the arch of the old garden (finale.gd) and behind her in the ending (ending_sequence.gd).
##
## It is never named, explained, fought or touched, and it has no collision. Its feet are at its position. self_modulate is how dark it is,
## modulate.a how much of it is there.

const STANDING := "res://assets/characters/forest_spirit/standing.png"
const REACHING := "res://assets/characters/forest_spirit/reaching.png"
## The close-up, for the one talk it has a face in and for the cabin window.
const CLOSE_UP := "res://assets/portraits/forest_spirit/neutral.png"
const SOUND := "res://assets/audio/spirit.wav"
## Next to Oliver's height.
const TALL := 1.8
## How much of its height is roots lying on the ground, below its position.
const ROOTS := 0.03
## Far off between the trees it is hardly more than a shape; near by it can be seen.
const FAR_OFF := Color(0.3, 0.29, 0.4)
const NEAR := Color(0.55, 0.5, 0.56)
## Where its eyes are in each picture, from the middle of it: they can be seen when nothing else of its face can.
const EYES := {STANDING: [Vector2(-8, -260), Vector2(7, -260)], REACHING: [Vector2(16, -238), Vector2(31, -241)]}
const EYE := Color(0.9, 0.93, 1.0)

var _host
var _eye: Node2D
var _time := 0.0
## Smaller when it stands further off.
var _size := 1.0
var _eyes: Node2D
var _pose := STANDING


func _init(host = null, at := Vector2.ZERO, pose := STANDING, shade := FAR_OFF, how_big := 1.0) -> void:
	_host = host
	_size = how_big
	_eyes = Node2D.new()
	_eyes.draw.connect(func() -> void:
		for eye: Vector2 in EYES[_pose]:
			_eyes.draw_circle(eye + offset, 9.0, Color(EYE, 0.25))
			_eyes.draw_circle(eye + offset, 4.5, EYE))
	add_child(_eyes)
	name = "ForestSpirit"
	position = at
	self_modulate = shade
	modulate.a = 0.0
	take_pose(pose)


func take_pose(pose: String) -> void:
	texture = load(pose)
	offset = Vector2(0, texture.get_height() * (ROOTS - 0.5))
	_pose = pose
	_eyes.queue_redraw()
	if _host != null:
		scale = Vector2.ONE * _host.PLAYER_SCALE * PlayerCharacter.HEIGHT * TALL * _size / texture.get_height()


## It sways a little, like a tree.
func _process(delta: float) -> void:
	_time += delta
	skew = 0.014 * sin(_time * 0.9)


func come(seconds := 0.7) -> void:
	var breath := AudioStreamPlayer.new()
	breath.stream = load(SOUND)
	breath.bus = &"Sound"
	_host.add_child(breath)
	breath.finished.connect(breath.queue_free)
	breath.play()
	await create_tween().tween_property(self, "modulate:a", 1.0, seconds).finished


func go(seconds := 1.2) -> void:
	await create_tween().tween_property(self, "modulate:a", 0.0, seconds).finished


## The view leaves Oliver and goes to it. The scene is scripted already; the talk's full screen steps aside (as in ending_sequence.gd).
func look(seconds := 1.0) -> void:
	_host.transitioning = true
	while _host.scene_dialogue.stage.visible:
		await get_tree().process_frame
	_eye = Node2D.new()
	_eye.position = _host.player.position
	_host.add_child(_eye)
	_host.camera.follow = _eye
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(_eye, "position", position, seconds).finished


func look_away(seconds := 0.8) -> void:
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(_eye, "position", _host.player.position, seconds).finished
	_host.camera.follow = _host.player
	_eye.queue_free()
	_host.transitioning = false
