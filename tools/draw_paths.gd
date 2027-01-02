extends SceneTree
## Dirt paths to ways out that could not be seen: the lake's near shore to the Campground, the Viewpoint to the Mountain Trail, the College to the
## School Garden. Each is the ground of a path that is already painted, laid along a new line (as tools/draw_w02_track.gd does).
## Godot --headless --path . -s res://tools/draw_paths.gd -- <job> <the painting as it was> <the painting with the path> <output png>
## As it was: git show a8096e7:assets/environments/<lake_se, viewpoint or college>.png. The path comes from that lake_se.png, or from
## mountain_trail.png for the Viewpoint.

const LAKE_PATH := [Vector2(794, 562), Vector2(894, 518), Vector2(971, 462), Vector2(1005, 396), Vector2(1049, 329), Vector2(1116, 268), Vector2(1194, 218), Vector2(1294, 162)]
const TRAIL_PATH := [Vector2(642, 880), Vector2(707, 783), Vector2(734, 718), Vector2(696, 643), Vector2(642, 567), Vector2(675, 524), Vector2(745, 492)]
## from, to: the middle of the two paths. full, gone: half the path with nothing of the old ground, and where its edge has faded away.
## wide: how much wider the painted path is. fade: how far from its start it is laid fully. dark: [y, y, how dark], from the first to the second.
const JOBS := {
	"camp": {"from": LAKE_PATH, "to": [Vector2(1262, 458), Vector2(1330, 463), Vector2(1400, 492), Vector2(1470, 500), Vector2(1540, 484), Vector2(1612, 466)],
		"full": 15.0, "gone": 34.0, "wide": 1.0, "fade": 50.0, "tint": Color.WHITE},
	"garden": {"from": LAKE_PATH, "to": [Vector2(1402, 648), Vector2(1460, 648), Vector2(1510, 656), Vector2(1560, 658), Vector2(1612, 652)],
		"full": 15.0, "gone": 32.0, "wide": 1.0, "fade": 8.0, "tint": Color(1.02, 0.95, 0.85)},
	"trail": {"from": TRAIL_PATH, "to": [Vector2(589, 611), Vector2(604, 530), Vector2(596, 440), Vector2(574, 350), Vector2(576, 260), Vector2(592, 180), Vector2(592, 110), Vector2(584, 40)],
		"full": 15.0, "gone": 33.0, "wide": 1.5, "fade": 7.0, "tint": Color(0.76, 0.75, 0.68), "dark": [170.0, 50.0, 0.3]},
}

var noise := FastNoiseLite.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var job: Dictionary = JOBS[args[0]]
	var image := Image.load_from_file(args[1])
	image.convert(Image.FORMAT_RGBA8)
	var source := Image.load_from_file(args[2])
	source.convert(Image.FORMAT_RGBA8)
	noise.seed = 11
	noise.frequency = 0.06
	var from := _curve(job.from)
	var to := _curve(job.to)
	var stretch := minf(1.0, from.get_baked_length() / to.get_baked_length())
	var area := Rect2(job.to[0], Vector2.ZERO)
	for point in job.to:
		area = area.expand(point)
	area = area.grow(job.gone + 14.0).intersection(Rect2(Vector2.ZERO, image.get_size()))
	for y in range(int(area.position.y), int(area.end.y)):
		for x in range(int(area.position.x), int(area.end.x)):
			var at := Vector2(x, y)
			var s := to.get_closest_offset(at)
			var near := to.sample_baked(s)
			var far := at.distance_to(near)
			if far > job.gone + 14.0:
				continue
			var along := (to.sample_baked(s + 2.0) - to.sample_baked(s - 2.0)).normalized()
			var s2 := s * stretch
			var along2 := (from.sample_baked(s2 + 2.0) - from.sample_baked(s2 - 2.0)).normalized()
			var c := source.get_pixelv(Vector2i(from.sample_baked(s2) + along2.orthogonal() * (at - near).dot(along.orthogonal()) * job.wide).clamp(Vector2i.ZERO, source.get_size() - Vector2i.ONE))
			c *= job.tint
			if job.has("dark"):
				c = c.darkened(1.0 - lerpf(1.0, job.dark[2], smoothstep(job.dark[0], job.dark[1], float(y))))
			c.a = smoothstep(job.gone, job.full, far + noise.get_noise_2d(x, y) * 18.0) * smoothstep(0.0, job.fade, s)
			image.set_pixel(x, y, image.get_pixel(x, y).blend(c))
	image.convert(Image.FORMAT_RGB8)
	image.save_png(args[3])
	quit()


func _curve(points: Array) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 2.0
	for i in points.size():
		var hand: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -hand, hand)
	return curve
