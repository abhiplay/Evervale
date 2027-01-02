extends SceneTree
## The old saw of the fallen trunk (assets/items/clearing_tool.png), made of the painted billhook it replaces: its own handle and ferrule,
## and a straight toothed blade in its steel. And the leaves over the little door in the Mossy Clearing (trail/hollow_leaves.png), cut out of
## that painting's bushes.
## Godot --headless --path . -s res://tools/draw_saw.gd -- <the billhook picture (git show a8096e7:assets/items/clearing_tool.png)>

const SIZE := 384
const FERRULE := Vector2(240, 190) # in the billhook picture
const DOWN := Vector2(0.53, 0.848) # along its handle
const HANDLE := 0.72 # how large the handle is drawn
const LONG := 292.0


func _initialize() -> void:
	var old := Image.load_from_file(OS.get_cmdline_user_args()[0])
	old.convert(Image.FORMAT_RGBA8)
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var joint := Vector2(246, 250)
	var tip := Vector2(-0.74, -0.673).normalized()
	for y in SIZE:
		for x in SIZE:
			var sum := Color(0, 0, 0, 0)
			for s in 9:
				var at := Vector2(x + (s % 3) / 3.0, y + int(s / 3.0) / 3.0) - joint
				var c := _point(old, at.dot(tip), at.dot(tip.orthogonal()))
				sum += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a) / 9.0
			if sum.a > 0.003:
				image.set_pixel(x, y, Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a, sum.a))
	image.save_png(ProjectSettings.globalize_path("res://assets/items/clearing_tool.png"))
	# The same, small, as it lies in the leaves of the Western Trail.
	image.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	image.resize(104, 104, Image.INTERPOLATE_LANCZOS)
	image.save_png(ProjectSettings.globalize_path("res://assets/environments/woodland/trail/old_saw.png"))
	_leaves()
	quit()


## u: from the ferrule towards the blade's tip; v: across it.
func _point(old: Image, u: float, v: float) -> Color:
	if u < 16.0:
		var p := FERRULE - DOWN * u / HANDLE + DOWN.orthogonal() * -v / HANDLE
		if Rect2(0, 0, old.get_width() - 1, old.get_height() - 1).has_point(p):
			var c := old.get_pixelv(Vector2i(p))
			if c.a > 0.5:
				return c
	if u < -4.0 or u > LONG:
		return Color(0, 0, 0, 0)
	# The blade: a straight back, a toothed edge, narrower to the tip.
	var back := -26.0 + 5.0 * u / LONG
	var tooth := absf(fposmod(u, 15.0) / 15.0 - 0.35) / 0.65
	var edge := lerpf(46.0, 17.0, u / LONG) + (8.0 - tooth * 11.0 if u > 26.0 and u < LONG - 8.0 else 0.0)
	var near := minf(minf(v - back, edge - v), LONG - u)
	if near < 0.0:
		return Color(0, 0, 0, 0)
	if near < 3.2:
		return Color(0.16, 0.12, 0.1)
	var steel := old.get_pixel(92 + int(pingpong(u * 0.55, 80.0)), 46 + int(pingpong(v + 40.0, 34.0)))
	var light := 1.28 if v < back + 9.0 else (1.2 if v > edge - 11.0 else 0.98)
	return Color(steel.r * light, steel.g * light, steel.b * light, 1.0).clamp()


func _leaves() -> void:
	var painting := Image.load_from_file(ProjectSettings.globalize_path("res://assets/environments/woodland/W05-mossy-clearing.png"))
	painting.convert(Image.FORMAT_RGBA8)
	var image := Image.create_empty(190, 150, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.05
	for clump in [[Vector2(1600, 690), Vector2(56, 44), Vector2(62, 62), false], [Vector2(1500, 745), Vector2(56, 44), Vector2(128, 66), true], [Vector2(1590, 850), Vector2(64, 40), Vector2(95, 102), false]]:
		for y in image.get_height():
			for x in image.get_width():
				var off: Vector2 = Vector2(x, y) - clump[2]
				var d: float = (off / clump[1]).length()
				if d > 1.25:
					continue
				var c := painting.get_pixelv(Vector2i(clump[0] + Vector2(-off.x if clump[3] else off.x, off.y)))
				var leaf := clampf((c.get_luminance() - 0.16) * 2.2, -0.35, 0.4)
				c.a = smoothstep(-0.03, 0.05, 0.86 - d + leaf * 0.55 + noise.get_noise_2d(x, y) * 0.3)
				if c.a > 0.0:
					image.set_pixel(x, y, image.get_pixel(x, y).blend(c))
	image.save_png(ProjectSettings.globalize_path("res://assets/environments/woodland/trail/hollow_leaves.png"))
