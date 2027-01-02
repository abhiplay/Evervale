extends SceneTree
## Old Forest Road (W02): the old track to the Fallen Tree Crossing leaves at the bottom left, so that he comes in at the bottom when he
## has left that place at the top. The painting had it at the top left: its own track is laid along a new line, and bushes of the same
## painting close the old end.
## Godot --headless --path . -s res://tools/draw_w02_track.gd -- <the painting as it was (git show a8096e7:assets/...)> <output png>

const FROM := [Vector2(500, 400), Vector2(392, 330), Vector2(315, 265), Vector2(255, 200), Vector2(205, 125), Vector2(130, 60), Vector2(62, 5)]
const TO := [Vector2(570, 480), Vector2(480, 560), Vector2(410, 645), Vector2(350, 740), Vector2(312, 840), Vector2(296, 945)]
## Half the track with nothing of the old ground, and where its edge has faded away.
const FULL := 36.0
const GONE := 70.0
## A clump of bushes: [middle in the painting, its half size, where it goes, turned round].
const CLUMPS := [
	[Vector2(1470, 800), Vector2(95, 75), Vector2(25, 75), false],
	[Vector2(1540, 840), Vector2(95, 65), Vector2(70, 5), true],
	[Vector2(100, 560), Vector2(95, 75), Vector2(60, 30), false],
	[Vector2(1596, 560), Vector2(100, 75), Vector2(150, 50), true],
	[Vector2(110, 250), Vector2(95, 80), Vector2(95, 115), true],
	[Vector2(1566, 660), Vector2(90, 70), Vector2(205, 125), false],
	[Vector2(1400, 640), Vector2(75, 58), Vector2(160, 185), true],
	[Vector2(1330, 700), Vector2(85, 65), Vector2(25, 75), true],
	[Vector2(1620, 640), Vector2(75, 60), Vector2(95, 20), true],
]

var noise := FastNoiseLite.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var old := Image.load_from_file(args[0])
	old.convert(Image.FORMAT_RGBA8)
	var image: Image = old.duplicate()
	noise.seed = 11
	noise.frequency = 0.035
	var from := _curve(FROM)
	var to := _curve(TO)
	var stretch := from.get_baked_length() * 0.86 / to.get_baked_length() # short of the edge, where there is nothing left to copy
	for y in range(380, image.get_height()):
		for x in range(190, 680):
			var at := Vector2(x, y)
			var s := to.get_closest_offset(at)
			var near := to.sample_baked(s)
			var along := (to.sample_baked(s + 2.0) - to.sample_baked(s - 2.0)).normalized()
			var d := (at - near).dot(along.orthogonal())
			var far := at.distance_to(near)
			if far > GONE + 25.0:
				continue
			var s2 := s * stretch
			var p := from.sample_baked(s2)
			var along2 := (from.sample_baked(s2 + 2.0) - from.sample_baked(s2 - 2.0)).normalized()
			p += along2.orthogonal() * d
			if p.x < 0 or p.y < 0:
				p = p.abs()
			var c := old.get_pixelv(Vector2i(p))
			var a := smoothstep(GONE, FULL, far + noise.get_noise_2d(x, y) * 34.0) * smoothstep(0.0, 110.0, s)
			c.a = a
			image.set_pixel(x, y, image.get_pixel(x, y).blend(c))
	for clump in CLUMPS:
		_lay(image, old, clump)
	image.convert(Image.FORMAT_RGB8)
	image.save_png(args[1])
	quit()


func _curve(points: Array) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 2.0
	for i in points.size():
		var hand: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -hand, hand)
	return curve


## Cut along its leaves, with a soft shadow under it (as tools/draw_overgrowth.gd does).
func _lay(image: Image, painting: Image, clump: Array) -> void:
	var half: Vector2 = clump[1]
	for y in range(0, 330):
		for x in range(0, 380):
			var off: Vector2 = Vector2(x, y) - clump[2]
			var under := ((off - Vector2(-4, 14)) / (half * 1.05)).length()
			if under < 1.0:
				image.set_pixel(x, y, image.get_pixel(x, y).blend(Color(0.05, 0.06, 0.03, 0.5 * smoothstep(1.0, 0.55, under))))
	for y in range(0, 330):
		for x in range(0, 380):
			var off: Vector2 = Vector2(x, y) - clump[2]
			var d := (off / half).length()
			var from := Vector2i(clump[0] + Vector2(-off.x if clump[3] else off.x, off.y))
			if d > 1.25 or not Rect2i(Vector2i.ZERO, painting.get_size()).has_point(from):
				continue
			var c := painting.get_pixelv(from)
			var leaf := clampf((c.get_luminance() - 0.16) * 2.2, -0.35, 0.4)
			c.a = smoothstep(-0.03, 0.05, 0.86 - d + leaf * 0.55 + noise.get_noise_2d(from.x, from.y) * 0.3)
			if c.a > 0.0:
				image.set_pixel(x, y, image.get_pixel(x, y).blend(c))
