extends SceneTree
## Authoring tool for the modular cave (not a test). From assets/environments/cave/modular/ and data/cave_interior_layout.json it makes:
##   assets/environments/cave/modular/floor_dirt_seamless.png   the dirt, cross-faded so it tiles
##   assets/environments/cave_interior_modular.png              the flat layers baked: void, dirt, decals, rim ring, light, vignette
##   data/cave_modular_collision.json                           solid rectangles derived from the layout (floor, water, blocked areas)
## Run: Godot --headless --path . -s res://tests/bake_cave_modular.gd -- dirt | bake [grid]
## "grid" also writes <scratch>/grid.png (floor mask tinted, 100 px grid) for authoring.

const MOD := "res://assets/environments/cave/modular/"
const LAYOUT := "res://data/cave_interior_layout.json"
const OUT_PICTURE := "res://assets/environments/cave_interior_modular.png"
const OUT_COLLISION := "res://data/cave_modular_collision.json"
const CELL := 4

var W := 1670
var H := 941


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("dirt"):
		make_dirt()
	if args.has("bake"):
		bake(args.has("grid"), args[args.find("grid") + 1] if args.has("grid") and args.size() > args.find("grid") + 1 else "")
	quit(0)


func load_mod(name: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(MOD + name))
	img.convert(Image.FORMAT_RGBA8)
	return img


## Cross-fades the last `overlap` pixels onto the first, on both axes, so the result wraps without a seam.
static func seamless(src: Image, overlap: int) -> Image:
	var n := src.get_width()
	var m := n - overlap
	var tmp := Image.create(m, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in m:
			var c := src.get_pixel(x, y)
			if x < overlap:
				c = src.get_pixel(x + m, y).lerp(c, float(x) / overlap)
			tmp.set_pixel(x, y, c)
	var out := Image.create(m, m, false, Image.FORMAT_RGBA8)
	for y in m:
		for x in m:
			var c := tmp.get_pixel(x, y)
			if y < overlap:
				c = tmp.get_pixel(x, y + m).lerp(c, float(y) / overlap)
			out.set_pixel(x, y, c)
	return out


func make_dirt() -> void:
	var src := load_mod("floor_dirt_tile_1254.png")
	var out := seamless(src, 96)
	out.save_png(ProjectSettings.globalize_path(MOD + "floor_dirt_seamless.png"))
	print("dirt seamless ", out.get_size())


# ------------------------------------------------------------------ helpers on byte masks (one byte per pixel)

func box_dilate(mask: PackedByteArray, w: int, h: int, r: int) -> PackedByteArray:
	if r <= 0:
		return mask
	var tmp := PackedByteArray()
	tmp.resize(w * h)
	for y in h:
		var run := 0
		# horizontal max over [x-r, x+r] using a count of set pixels in the window
		for x in range(-r, w + r):
			var add := x + r
			if add < w and add >= 0 and mask[y * w + add] != 0:
				run += 1
			var drop := x - r - 1
			if drop >= 0 and drop < w and mask[y * w + drop] != 0:
				run -= 1
			if x >= 0 and x < w and run > 0:
				tmp[y * w + x] = 1
	var out := PackedByteArray()
	out.resize(w * h)
	for x in w:
		var run := 0
		for y in range(-r, h + r):
			var add := y + r
			if add < h and add >= 0 and tmp[add * w + x] != 0:
				run += 1
			var drop := y - r - 1
			if drop >= 0 and drop < h and tmp[drop * w + x] != 0:
				run -= 1
			if y >= 0 and y < h and run > 0:
				out[y * w + x] = 1
	return out


func invert_mask(mask: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(mask.size())
	for i in mask.size():
		out[i] = 0 if mask[i] != 0 else 1
	return out


func fill_rect(mask: PackedByteArray, r: Array, value: int) -> void:
	for y in range(maxi(0, int(r[1])), mini(H, int(r[1] + r[3]))):
		for x in range(maxi(0, int(r[0])), mini(W, int(r[0] + r[2]))):
			mask[y * W + x] = value


func fill_polygon(mask: PackedByteArray, poly: Array, value: int) -> void:
	var pts := PackedVector2Array()
	var box := Rect2(Vector2(poly[0][0], poly[0][1]), Vector2.ZERO)
	for p in poly:
		pts.append(Vector2(p[0], p[1]))
		box = box.expand(Vector2(p[0], p[1]))
	for y in range(maxi(0, int(box.position.y)), mini(H, int(box.end.y) + 1)):
		for x in range(maxi(0, int(box.position.x)), mini(W, int(box.end.x) + 1)):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), pts):
				mask[y * W + x] = value


func flood(blocked: PackedByteArray, seeds: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(W * H)
	var stack := PackedInt32Array()
	for s in seeds:
		var i := int(s[1]) * W + int(s[0])
		if blocked[i] == 0 and out[i] == 0:
			out[i] = 1
			stack.append(i)
	while stack.size() > 0:
		var i: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		var x := i % W
		var y := i / W
		if x > 0 and out[i - 1] == 0 and blocked[i - 1] == 0:
			out[i - 1] = 1
			stack.append(i - 1)
		if x < W - 1 and out[i + 1] == 0 and blocked[i + 1] == 0:
			out[i + 1] = 1
			stack.append(i + 1)
		if y > 0 and out[i - W] == 0 and blocked[i - W] == 0:
			out[i - W] = 1
			stack.append(i - W)
		if y < H - 1 and out[i + W] == 0 and blocked[i + W] == 0:
			out[i + W] = 1
			stack.append(i + W)
	return out


func scaled(img: Image, s: float) -> Image:
	var c: Image = img.duplicate()
	c.resize(maxi(1, roundi(img.get_width() * s)), maxi(1, roundi(img.get_height() * s)), Image.INTERPOLATE_LANCZOS)
	return c


## Multiplies RGB by `mul` (alpha kept).
func grade(img: Image, mul: Array, sat: float = 1.0) -> void:
	var d := img.get_data()
	var mr: float = mul[0]
	var mg: float = mul[1]
	var mb: float = mul[2]
	for i in range(0, d.size(), 4):
		var lum := d[i] * 0.3 + d[i + 1] * 0.59 + d[i + 2] * 0.11
		d[i] = int(minf(255.0, lerpf(lum, d[i], sat) * mr))
		d[i + 1] = int(minf(255.0, lerpf(lum, d[i + 1], sat) * mg))
		d[i + 2] = int(minf(255.0, lerpf(lum, d[i + 2], sat) * mb))
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)


func bake(want_grid: bool, grid_path: String) -> void:
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	W = int(L.image_size[0])
	H = int(L.image_size[1])
	var canvas := Image.create(W, H, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(L.void_color))

	# --- the rim ring, scaled, placed on a canvas-sized layer
	var rp: Dictionary = L.ring
	var ring_s := scaled(load_mod(rp.image), float(rp.scale))
	var ring_layer := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var rpos := Vector2i(int(rp.pos[0]), int(rp.pos[1]))
	ring_layer.blit_rect(ring_s, Rect2i(Vector2i.ZERO, ring_s.get_size()), rpos)

	# --- the floor: the ring's hole, found by flooding from the seeds before any cut is made
	var solid := PackedByteArray()
	solid.resize(W * H)
	var rd := ring_layer.get_data()
	for i in W * H:
		if rd[i * 4 + 3] > 40:
			solid[i] = 1
	solid = box_dilate(solid, W, H, int(rp.seal))
	var floor_m := flood(solid, rp.seeds)
	var floor_px := 0
	for i in W * H:
		floor_px += floor_m[i]
	print("floor pixels inside the ring: ", floor_px)
	for r in L.get("floor_extra", []):
		fill_rect(floor_m, r, 1)
	for poly in L.get("floor_extra_polys", []):
		fill_polygon(floor_m, poly, 1)

	# --- cuts: boulders erased from the ring so a passage opens
	for r in rp.get("cuts", []):
		for y in range(maxi(0, int(r[1])), mini(H, int(r[1] + r[3]))):
			for x in range(maxi(0, int(r[0])), mini(W, int(r[0] + r[2]))):
				ring_layer.set_pixel(x, y, Color(0, 0, 0, 0))

	# --- dirt where the floor is, run out under the ring by `dilate`
	var dirt_cfg: Dictionary = L.dirt
	var dirt_tile := scaled(load_mod(dirt_cfg.image), float(dirt_cfg.scale))
	var dirt := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var off := Vector2i(int(dirt_cfg.get("offset", [0, 0])[0]), int(dirt_cfg.get("offset", [0, 0])[1]))
	var tw := dirt_tile.get_width()
	var th := dirt_tile.get_height()
	for ty in range(-th + off.y % th, H, th):
		for tx in range(-tw + off.x % tw, W, tw):
			dirt.blit_rect(dirt_tile, Rect2i(0, 0, tw, th), Vector2i(tx, ty))
	grade(dirt, dirt_cfg.mul, float(dirt_cfg.get("sat", 1.0)))
	var dirt_region := box_dilate(floor_m, W, H, int(dirt_cfg.dilate))
	var dd := dirt.get_data()
	for i in W * H:
		if dirt_region[i] == 0:
			dd[i * 4 + 3] = 0
	# a passage that runs out into the dark: the dirt thins out at its sides and fades to nothing along it
	for f in L.get("fades", []):
		var r: Array = f.rect
		var feather: float = f.get("feather", 14.0)
		var start: float = f.start
		for y in range(maxi(0, int(r[1])), mini(H, int(r[1] + r[3]))):
			for x in range(maxi(0, int(r[0])), mini(W, int(r[0] + r[2]))):
				var side := clampf(minf(x - r[0], r[0] + r[2] - x) / feather, 0.0, 1.0)
				var along := 1.0 - clampf((y - start) / (r[1] + r[3] - start), 0.0, 1.0)
				var i := (y * W + x) * 4 + 3
				dd[i] = int(dd[i] * smoothstep(0.0, 1.0, side) * smoothstep(0.0, 1.0, along))
	dirt.set_data(W, H, false, Image.FORMAT_RGBA8, dd)
	canvas.blend_rect(dirt, Rect2i(0, 0, W, H), Vector2i.ZERO)

	# --- flat decals (rails, the pond, the waterfall, grass patches): baked so the water shader can sample them
	draw_decals(canvas, L.get("decals", []))

	# --- the rim ring on top of the floor and decals
	grade(ring_layer, rp.mul, float(rp.get("sat", 1.0)))
	canvas.blend_rect(ring_layer, Rect2i(0, 0, W, H), Vector2i.ZERO)
	# decals that stand in front of the rim (the waterfall pours down the wall face)
	draw_decals(canvas, L.get("front_decals", []))

	# --- warm light pools from the lanterns and torches, then the vignette
	var data := canvas.get_data()
	for light in L.get("lights", []):
		var lx: float = light.pos[0]
		var ly: float = light.pos[1]
		var rad: float = light.radius
		var sq: float = light.get("squash", 0.7)
		var col: Array = light.color
		var k: float = light.strength
		for y in range(maxi(0, int(ly - rad * sq)), mini(H, int(ly + rad * sq) + 1)):
			for x in range(maxi(0, int(lx - rad)), mini(W, int(lx + rad) + 1)):
				var dx := (x - lx) / rad
				var dy := (y - ly) / (rad * sq)
				var q := dx * dx + dy * dy
				if q >= 1.0:
					continue
				var a := (1.0 - q) * (1.0 - q) * k
				var i := (y * W + x) * 4
				data[i] = int(minf(255.0, data[i] + col[0] * a))
				data[i + 1] = int(minf(255.0, data[i + 1] + col[1] * a))
				data[i + 2] = int(minf(255.0, data[i + 2] + col[2] * a))
	var vig: float = L.get("vignette", 0.0)
	if vig > 0.0:
		for y in H:
			for x in W:
				var nx := (x - W / 2.0) / (W / 2.0)
				var ny := (y - H / 2.0) / (H / 2.0)
				var f := 1.0 - vig * clampf((maxf(absf(nx), absf(ny)) - 0.55) / 0.45, 0.0, 1.0) * (0.6 + 0.4 * (nx * nx + ny * ny) / 2.0)
				var i := (y * W + x) * 4
				data[i] = int(data[i] * f)
				data[i + 1] = int(data[i + 1] * f)
				data[i + 2] = int(data[i + 2] * f)
	canvas.set_data(W, H, false, Image.FORMAT_RGBA8, data)
	canvas.convert(Image.FORMAT_RGB8)
	canvas.save_png(ProjectSettings.globalize_path(OUT_PICTURE))
	print("picture ", canvas.get_size())

	# --- collision: cells that are not entirely floor become solid; water, blocked areas and the margin are cut out too
	var walk := floor_m.duplicate()
	for r in L.get("blocked", []):
		fill_rect(walk, r, 0)
	for e in L.get("blocked_ellipses", []):
		fill_ellipse(walk, e, 0)
	for poly in L.get("blocked_polys", []):
		fill_polygon(walk, poly, 0)
	var margin := int(L.get("wall_margin", 3))
	var shrunk := invert_mask(box_dilate(invert_mask(walk), W, H, margin))
	for r in L.get("open", []):
		fill_rect(shrunk, r, 1)
	var cols := ceili(float(W) / CELL)
	var rows := ceili(float(H) / CELL)
	var solid_cell := PackedByteArray()
	solid_cell.resize(cols * rows)
	for cy in rows:
		for cx in cols:
			var free := true
			for sy in [0, CELL - 1]:
				for sx in [0, CELL - 1]:
					var x := mini(W - 1, cx * CELL + sx)
					var y := mini(H - 1, cy * CELL + sy)
					if shrunk[y * W + x] == 0:
						free = false
			solid_cell[cy * cols + cx] = 0 if free else 1
	var rects: Array = []
	var used := PackedByteArray()
	used.resize(cols * rows)
	for cy in rows:
		var cx := 0
		while cx < cols:
			if solid_cell[cy * cols + cx] == 0 or used[cy * cols + cx] != 0:
				cx += 1
				continue
			var x2 := cx
			while x2 + 1 < cols and solid_cell[cy * cols + x2 + 1] != 0 and used[cy * cols + x2 + 1] == 0:
				x2 += 1
			var y2 := cy
			var grow := true
			while grow and y2 + 1 < rows:
				for x in range(cx, x2 + 1):
					if solid_cell[(y2 + 1) * cols + x] == 0 or used[(y2 + 1) * cols + x] != 0:
						grow = false
						break
				if grow:
					y2 += 1
			for y in range(cy, y2 + 1):
				for x in range(cx, x2 + 1):
					used[y * cols + x] = 1
			rects.append({"rect": [cx * CELL, cy * CELL, (x2 - cx + 1) * CELL, (y2 - cy + 1) * CELL]})
			cx = x2 + 1
	var file := FileAccess.open(ProjectSettings.globalize_path(OUT_COLLISION), FileAccess.WRITE)
	file.store_string(JSON.stringify({"_note": "Solid areas of assets/environments/cave_interior_modular.png in picture pixels, derived from data/cave_interior_layout.json by tests/bake_cave_modular.gd (the rim ring's floor, water, blocked areas, 3 px wall margin).", "solids": rects}, "\t"))
	file.close()
	print("collision rects ", rects.size())

	if want_grid:
		var g: Image = canvas.duplicate()
		g.convert(Image.FORMAT_RGBA8)
		for y in H:
			for x in W:
				if shrunk[y * W + x] != 0:
					var c := g.get_pixel(x, y)
					g.set_pixel(x, y, c.lerp(Color(0.2, 1.0, 0.3), 0.28))
		for x in range(0, W, 100):
			for y in H:
				g.set_pixel(x, y, Color(1, 1, 0) if x % 500 == 0 else Color(1, 1, 1, 1).darkened(0.3))
		for y in range(0, H, 100):
			for x in W:
				g.set_pixel(x, y, Color(1, 1, 0) if y % 500 == 0 else Color(1, 1, 1, 1).darkened(0.3))
		g.save_png(grid_path)


func fill_ellipse(mask: PackedByteArray, e: Array, value: int) -> void:
	for y in range(maxi(0, int(e[1] - e[3])), mini(H, int(e[1] + e[3]) + 1)):
		for x in range(maxi(0, int(e[0] - e[2])), mini(W, int(e[0] + e[2]) + 1)):
			var dx: float = (x - e[0]) / e[2]
			var dy: float = (y - e[1]) / e[3]
			if dx * dx + dy * dy <= 1.0:
				mask[y * W + x] = value


func draw_decals(canvas: Image, list: Array) -> void:
	for d in list:
		var img := scaled(load_mod(d.image), float(d.scale))
		if d.has("mul"):
			grade(img, d.mul, float(d.get("sat", 1.0)))
		var foot: Array = d.get("foot", [0.5, 1.0])
		var at := Vector2i(roundi(d.pos[0] - img.get_width() * foot[0]), roundi(d.pos[1] - img.get_height() * foot[1]))
		canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)
