class_name FitCamera
extends Camera2D
## Shows a whole picture: the camera sits at its centre and zooms so the picture fits the screen, with plain bars on the sides that
## are left over. With `closer` above 1 it shows the picture that many times larger and follows `follow`, never looking past the
## picture's edges. The scenes use that to draw people at one size on screen however small they are in the painting.

var picture_size: Vector2
var closer := 1.0
## Who is kept in view, and the point of theirs that is (from their position).
var follow: Node2D
var follow_offset := Vector2.ZERO


func _init(size: Vector2, how_close := 1.0, who: Node2D = null, their_middle := Vector2.ZERO) -> void:
	picture_size = size
	closer = how_close
	follow = who
	follow_offset = their_middle
	position = size / 2.0


func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	# After the figures have moved, so the view never trails a frame behind.
	process_priority = 100
	process_physics_priority = 100
	fit()


func fit() -> void:
	var scale := fit_scale(picture_size, get_viewport_rect().size) * closer
	zoom = Vector2(scale, scale)
	_look()


## How much a picture is scaled to fit a screen.
static func fit_scale(size: Vector2, screen: Vector2) -> float:
	return minf(screen.x / size.x, screen.y / size.y)


func _process(_delta: float) -> void:
	_look()


func _physics_process(_delta: float) -> void:
	_look()


func _look() -> void:
	if closer <= 1.0 or not is_instance_valid(follow):
		position = picture_size / 2.0
		return
	var half := get_viewport_rect().size / zoom / 2.0
	var at := follow.position + follow_offset
	for axis in 2:
		# A side of the picture shorter than the screen stays centred.
		at[axis] = picture_size[axis] / 2.0 if half[axis] * 2.0 >= picture_size[axis] else clampf(at[axis], half[axis], picture_size[axis] - half[axis])
	position = at
