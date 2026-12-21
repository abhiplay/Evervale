class_name FitCamera
extends Camera2D
## A still camera that shows a whole picture: it sits at the picture's centre and zooms so the picture fits the
## screen, with plain bars on the sides that are left over. The character walks about inside it.

var picture_size: Vector2


func _init(size: Vector2) -> void:
	picture_size = size
	position = size / 2.0


func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	fit()


func fit() -> void:
	var screen := get_viewport_rect().size
	var scale := minf(screen.x / picture_size.x, screen.y / picture_size.y)
	zoom = Vector2(scale, scale)
