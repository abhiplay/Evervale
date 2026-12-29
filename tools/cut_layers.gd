extends SceneTree
## Cuts the things of data/scene_layers.json out of the scene pictures, so that scripts/scene_layers.gd can draw them over Oliver.
## godot --headless --path . -s res://tools/reach_map.gd -- <folder> <scenes>      (first: the plain pictures and the walkable ground)
## godot --headless --path . -s res://tools/cut_layers.gd -- <folder> [<scene> ..]
## Then import the new pictures (godot --headless --path . --import).

const SceneLayers = preload("res://scripts/scene_layers.gd")
const OUT := "res://assets/environments/layers/"
## Colours are counted in boxes of brightness, red against green, and green against blue.
const BINS := Vector3i(14, 12, 10)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scene_layers.json"))
	for scene in data:
		if scene == "_note" or (a.size() > 1 and not a.slice(1).has(scene)):
			continue
		var picture := Image.load_from_file("%s/%s_raw.png" % [a[0], scene])
		var ground := Image.load_from_file("%s/%s_mask.png" % [a[0], scene])
		picture.convert(Image.FORMAT_RGBA8)
		DirAccess.make_dir_recursive_absolute(OUT + scene)
		var outlines: Array[PackedVector2Array] = []
		for layer in data[scene].layers:
			outlines.append(SceneLayers.points(layer.outline))
		for i in outlines.size():
			var layer: Dictionary = data[scene].layers[i]
			var cut := _cut(picture, ground, outlines, i, layer.get("leaves", false), layer.get("bars", false))
			cut.save_png(OUT + "%s/%s.png" % [scene, layer.name])
		print(scene, " ", outlines.size())
	quit()


func _cut(picture: Image, ground: Image, outlines: Array[PackedVector2Array], index: int, leaves: bool, bars: bool) -> Image:
	var outline := outlines[index]
	var r := SceneLayers.cut_box(outline)
	var size := r.size
	var all := Rect2i(Vector2i.ZERO, picture.get_size())
	# How much of each pixel lies inside the outline.
	var cover := PackedFloat32Array()
	cover.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var n := 0
			for d in [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
				if Geometry2D.is_point_in_polygon(Vector2(r.position + Vector2i(x, y)) + d, outline):
					n += 1
			cover[y * size.x + x] = n / 4.0
	if leaves:
		_take_out_ground(picture, ground, outlines, r, cover)
	if bars:
		_keep_dark(picture, r, cover)
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var at := r.position + Vector2i(x, y)
			if all.has_point(at):
				var c := picture.get_pixelv(at)
				c.a = cover[y * size.x + x]
				out.set_pixel(x, y, c)
	return out


## Bars and slats: what is darker than the picture just round it is kept, and what shows between them is let go.
func _keep_dark(picture: Image, r: Rect2i, cover: PackedFloat32Array) -> void:
	var w := r.size.x
	var h := r.size.y
	var light := PackedFloat32Array()
	light.resize(w * h)
	for y in h:
		for x in w:
			light[y * w + x] = picture.get_pixelv((r.position + Vector2i(x, y)).clamp(Vector2i.ZERO, picture.get_size() - Vector2i.ONE)).get_luminance()
	var round_it := _blur(_blur(light, w, h, 5), w, h, 5)
	for i in w * h:
		cover[i] *= clampf((round_it[i] * 0.98 - light[i]) / maxf(round_it[i] * 0.14, 0.01), 0.0, 1.0)
	var solid := PackedByteArray()
	solid.resize(w * h)
	for i in w * h:
		solid[i] = 1 if cover[i] > 0.0 else 0
	_drop_small(solid, w, h, 1, 45, 0)
	for i in w * h:
		cover[i] *= solid[i]


func _bin(c: Color) -> int:
	var l := (c.r + c.g + c.b) / 3.0
	var s := maxf(l, 0.04)
	var x := clampi(int(sqrt(l) * BINS.x), 0, BINS.x - 1)
	var y := clampi(int(((c.r - c.g) / s * 0.8 + 0.5) * BINS.y), 0, BINS.y - 1)
	var z := clampi(int(((c.g - c.b) / s * 0.5 + 0.35) * BINS.z), 0, BINS.z - 1)
	return (x * BINS.y + y) * BINS.z + z


## Pixels whose colours are those of the walkable ground nearby, rather than those of the thing, are let go; then only pieces of
## some size are kept, and small gaps are closed.
func _take_out_ground(picture: Image, ground: Image, outlines: Array[PackedVector2Array], r: Rect2i, cover: PackedFloat32Array) -> void:
	var w := r.size.x
	var h := r.size.y
	var around := r.grow(110).intersection(Rect2i(Vector2i.ZERO, picture.get_size()))
	var near := picture.get_region(around)
	# A touch of blur, so that a leaf's bright edge and dark gap are read together.
	near.resize(maxi(around.size.x / 2, 1), maxi(around.size.y / 2, 1), Image.INTERPOLATE_BILINEAR)
	near.resize(around.size.x, around.size.y, Image.INTERPOLATE_BILINEAR)
	var count := BINS.x * BINS.y * BINS.z
	var bare := PackedFloat32Array()
	var thing := PackedFloat32Array()
	bare.resize(count)
	thing.resize(count)
	var close: Array[PackedVector2Array] = []
	for other in outlines:
		if SceneLayers.cut_box(other).intersects(around):
			close.append(other)
	var bares := 0.0
	var things := 0.0
	for y in range(0, around.size.y):
		for x in range(y % 2, around.size.x, 2):
			var at := around.position + Vector2i(x, y)
			var local := at - r.position
			if local.x >= 0 and local.y >= 0 and local.x < w and local.y < h and cover[local.y * w + local.x] > 0.5:
				thing[_bin(near.get_pixel(x, y))] += 1.0
				things += 1.0
			elif ground.get_pixelv(at).r > 0.5:
				var free := true
				for other in close:
					if Geometry2D.is_point_in_polygon(Vector2(at), other):
						free = false
						break
				if free:
					bare[_bin(near.get_pixel(x, y))] += 1.0
					bares += 1.0
	if bares < 200.0:
		return
	var keep := PackedFloat32Array()
	keep.resize(w * h)
	for y in h:
		for x in w:
			var at := r.position + Vector2i(x, y) - around.position
			if at.x < 0 or at.y < 0 or at.x >= around.size.x or at.y >= around.size.y:
				continue
			var b := _bin(near.get_pixelv(at))
			var p := (thing[b] + 0.5) / things
			var q := (bare[b] + 0.5) / bares
			keep[y * w + x] = p / (p + q)
	keep = _blur(_blur(keep, w, h, 2), w, h, 2)
	var solid := PackedByteArray()
	solid.resize(w * h)
	for i in w * h:
		solid[i] = 1 if keep[i] > 0.5 and cover[i] > 0.0 else 0
	_drop_small(solid, w, h, 1, 90, 0)
	_drop_small(solid, w, h, 0, 140, 1)
	var soft := PackedFloat32Array()
	soft.resize(w * h)
	for i in w * h:
		soft[i] = solid[i]
	soft = _blur(soft, w, h, 1)
	for i in w * h:
		cover[i] = minf(cover[i], clampf((soft[i] - 0.25) * 2.0, 0.0, 1.0))


func _blur(values: PackedFloat32Array, w: int, h: int, reach: int) -> PackedFloat32Array:
	for across in [true, false]:
		var out := values.duplicate()
		for y in h:
			for x in w:
				var sum := 0.0
				var n := 0
				for d in range(-reach, reach + 1):
					var i := x + d if across else x
					var j := y if across else y + d
					if i >= 0 and j >= 0 and i < w and j < h:
						sum += values[j * w + i]
						n += 1
				out[y * w + x] = sum / n
		values = out
	return values


## Joined pieces of `value` smaller than `least` pixels become `other`.
func _drop_small(cells: PackedByteArray, w: int, h: int, value: int, least: int, other: int) -> void:
	var seen := PackedByteArray()
	seen.resize(w * h)
	for start in w * h:
		if seen[start] or cells[start] != value:
			continue
		var piece := PackedInt32Array([start])
		seen[start] = 1
		var next := 0
		while next < piece.size():
			var i := piece[next]
			next += 1
			var x := i % w
			for j in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w, i + w]:
				if j >= 0 and j < w * h and not seen[j] and cells[j] == value:
					seen[j] = 1
					piece.append(j)
		if piece.size() < least:
			for i in piece:
				cells[i] = other
