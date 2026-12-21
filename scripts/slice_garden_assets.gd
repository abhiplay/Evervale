extends SceneTree
## Garden quest art slicer. Cuts, cleans and resizes the generated sheets in
## assets/generated/garden_quest_topdown/ into the files listed in docs/GARDEN_ART.md.
##
## Run: Godot --headless --path . -s res://scripts/slice_garden_assets.gd [-- GQ-05 GQ-06 ...]
## (no arguments = every sheet; arguments filter by sheet tag). The sources are only ever read.
## Contact sheets (each output on grey, white and dark) go to PREVIEW_DIR for visual checks.

const SRC := "res://assets/generated/garden_quest_topdown/"
const GARDEN := "res://assets/environments/garden/"
const PREVIEW_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/slice_preview/"

const DX: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
const DY: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]

var made: Array = []      # [tag, res_path, Image]
var filter: Array = []
var notes: Array = []


func _init() -> void:
	filter = Array(OS.get_cmdline_user_args())
	var t0 := Time.get_ticks_msec()
	_job("GQ-01", _gq01)
	_job("GQ-02", _gq02_03)
	_job("GQ-04", _gq04)
	_job("GQ-05", _gq05)
	_job("GQ-06", _gq06)
	_job("GQ-07", _gq07)
	_job("GQ-08", _gq08)
	_job("GQ-09", _gq09)
	_job("GQ-10", _gq10)
	_job("GQ-11", _gq11)
	_job("GQ-12", _gq12)
	_job("GQ-13", _gq13)
	_job("GQ-14", _gq14)
	_job("GQ-15", _gq15)
	_job("GQ-16", _gq16)
	_job("GQ-17", _gq17)
	_job("GQ-18", _gq18)
	_job("GQ-20", _gq20)
	_build_previews()
	for n in notes:
		print("NOTE: ", n)
	print("slice_garden_assets done in ", (Time.get_ticks_msec() - t0) / 1000.0, " s, outputs: ", made.size())
	quit()


func _job(tag: String, fn: Callable) -> void:
	if filter.is_empty() or filter.has(tag):
		var t := Time.get_ticks_msec()
		fn.call()
		print("[", tag, "] ", (Time.get_ticks_msec() - t) / 1000.0, " s")


# ---------------------------------------------------------------- jobs

func _gq01() -> void:
	var im := _load("GQ-01_community_garden_topdown.png")
	# Paint out the watering can lying near the left bed: clone grass/soil from below it,
	# through a soft elliptical mask. Everything else stays untouched.
	_clone_ellipse(im, Vector2(231, 560), Vector2(38, 31), 9.0, Vector2i(0, 42))
	im.convert(Image.FORMAT_RGB8)
	var path := GARDEN + "community_garden.webp"
	_ensure_dir(path)
	im.save_webp(ProjectSettings.globalize_path(path), true, 0.9)
	made.append(["GQ-01", path, im])


func _gq02_03() -> void:
	var specs := [["GQ-02_shed_closed_topdown.png", "shed_closed.png"], ["GQ-03_shed_open_topdown.png", "shed_open.png"]]
	# Common cut rectangle in source pixels: left roof edge .. rain-barrel pipe, roof top .. bottom of the open doors.
	var rect := Rect2i(212, 144, 893, 850)   # x 212..1105, y 144..994
	var roof_left := 216.0
	var roof_right := 1104.0
	var scale := 245.0 / (roof_right - roof_left)
	for sp in specs:
		var im := _load(sp[0])
		# The pipe of the rain barrel overlaps the right roof edge: clone plain frame wood over it.
		_clone_rect(im, Rect2i(1084, 256, 22, 50), Vector2i(0, 70))
		var reg := _padded_region(im, rect, 6)
		var cl := _clean(reg, {"thr": 153, "erode": 1, "inner": 1, "minfrac": 0.3})
		# crop back to the rectangle (undo the pad) so both sheds share the same canvas and anchor
		cl = cl.get_region(Rect2i(6, 6, rect.size.x, rect.size.y))
		var out := _resize_pm(cl, int(round(rect.size.x * scale)), int(round(rect.size.y * scale)))
		_save(GARDEN + sp[1], out, "GQ-02")
	notes.append("shed canvas: roof left/top at canvas (%.0f, %.0f), roof width 245, scale %.4f" % [(roof_left - rect.position.x) * scale, (150.0 - rect.position.y) * scale, scale])


func _gq04() -> void:
	var sh := _load("GQ-04_watering_can_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 200)
	var im := _extract(sh, boxes[boxes.size() - 1], {"thr": 153, "erode": 2, "inner": 2})
	_save("res://assets/items/garden_watering_can.png", _square(im, 128, 2), "GQ-04")


func _gq05() -> void:
	var sh := _load("GQ-05_wildflower_icons_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 200)
	var names := ["garden_bluebell", "garden_daisy", "garden_lavender"]
	for i in 3:
		var im := _extract(sh, boxes[i], {"thr": 170, "erode": 2, "inner": 2})
		_save("res://assets/items/%s.png" % names[i], _square(im, 128, 2), "GQ-05")


func _gq06() -> void:
	var sh := _load("GQ-06_wildflower_patches_states_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 200)
	var names := ["flower_patch_bluebell", "flower_patch_daisy", "flower_patch_lavender",
		"flower_patch_bluebell_picked", "flower_patch_daisy_picked", "flower_patch_lavender_picked"]
	for i in 6:
		var im := _extract(sh, boxes[i], {"thr": 180, "erode": 2, "inner": 2})
		_save(GARDEN + names[i] + ".png", _fit_width(im, 170, 2), "GQ-06")


func _gq07() -> void:
	var sh := _load("GQ-07_mud_footprints_and_patch_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 300)
	var im0 := _extract(sh, boxes[0], {"thr": 170, "erode": 2, "inner": 2})
	_save(GARDEN + "mud_footprints.png", _fit_width(im0, 240, 2), "GQ-07")
	var im1 := _extract(sh, boxes[1], {"thr": 170, "erode": 2, "inner": 2})
	_save(GARDEN + "mud_patch.png", _fit_width(im1, 330, 2), "GQ-07")


func _gq08() -> void:
	var sh := _load("GQ-08_fabric_paper_normal_highlight_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 300)
	var im := _extract(sh, boxes[0], {"thr": 170, "erode": 2, "inner": 2})
	_save(GARDEN + "fabric_paper.png", _fit_width(im, 130, 2), "GQ-08")


func _gq09() -> void:
	var sh := _load("GQ-09_carved_tree_normal_highlight_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 300)
	var im := _extract(sh, boxes[0], {"thr": 170, "erode": 2, "inner": 2})
	_save(GARDEN + "carved_tree.png", _fit_width(im, 220, 2), "GQ-09")


func _gq10() -> void:
	var sh := _load("GQ-10_mystery_symbol_treatments_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 300)
	var names := ["symbol_emblem", "symbol_bark", "symbol_paper"]
	for i in 3:
		var im := _extract(sh, boxes[i], {"thr": 170, "erode": 2, "inner": 2})
		_save("res://assets/ui/symbols/%s.png" % names[i], _square(im, 512, 4), "GQ-10")


func _gq11() -> void:
	var sh := _load("GQ-11_journal_clue_cards_sheet.png")
	var cols := [Rect2i(0, 0, 645, 814), Rect2i(645, 0, 645, 814), Rect2i(1290, 0, 643, 814)]
	var names := ["clue_footprints", "clue_fabric", "clue_tree"]
	for i in 3:
		var part := sh.get_region(cols[i])
		var im := _extract(part, _tight(part, 153), {"thr": 170, "erode": 3, "inner": 3, "minfrac": 0.5})
		_save("res://assets/items/%s.png" % names[i], _fit_width(im, 300, 2), "GQ-11")


func _gq12() -> void:
	var sh := _load("GQ-12_garden_plot_states_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 300)
	var names := ["plot_dry", "plot_watered", "plot_sprout"]
	for i in 3:
		var im := _extract(sh, boxes[i], {"thr": 170, "erode": 2, "inner": 2})
		_save(GARDEN + names[i] + ".png", _fit_width(im, 200, 2), "GQ-12")


func _gq13() -> void:
	var sh := _load("GQ-13_GQ-14_garden_upgrade_sprites_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 200)
	var names := ["planted_bluebell", "planted_daisy", "planted_lavender", "pots_pair", "planter_box", "flower_border_lights"]
	var widths := [110, 110, 110, 120, 110, 260]
	for i in 6:
		var p := {"thr": 215, "erode": 2, "inner": 2}
		if i == 2:
			p = {"thr": 200, "erode": 1, "inner": 2}
		var im := _extract(sh, boxes[i], p)
		_save(GARDEN + names[i] + ".png", _fit_width(im, widths[i], 2), "GQ-13")


func _gq14() -> void:
	var sh := _load("GQ-14_upgrade_extras_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 150), 250)
	var names := ["pot_pink", "pot_white", "house_sign", "string_lights"]
	var widths := [90, 90, 120, 150]
	for i in 4:
		var p := {"thr": 215, "erode": 2, "inner": 2}
		if i == 3:
			p = {"thr": 215, "erode": 0, "inner": 1, "minfrac": 0.02}
		var im := _extract(sh, boxes[i], p)
		_save(GARDEN + names[i] + ".png", _fit_width(im, widths[i], 2), "GQ-14")


func _gq15() -> void:
	var sh := _load("GQ-15_journal_ui_art_sheet.png")
	var parts := [
		["journal_panel", Rect2i(70, 6, 1400, 500), 700, 150],
		["journal_bar", Rect2i(76, 530, 800, 152), 400, 130],
		["journal_bar_hover", Rect2i(76, 688, 800, 152), 400, 130],
		["journal_bar_selected", Rect2i(76, 846, 800, 160), 400, 170],
		["journal_crest", Rect2i(1010, 650, 416, 126), 200, 150],
	]
	for pt in parts:
		var thr: int = pt[3]
		var im := _extract(sh, pt[1], {"thr": thr, "erode": 1, "inner": 1, "minfrac": 0.5})
		_save("res://assets/ui/hud/Panels/%s.png" % pt[0], _fit_width(im, pt[2], 1), "GQ-15")


func _gq16() -> void:
	var sh := _load("GQ-16_map_pin.png")
	var boxes := _find_boxes(sh, 153, 4, 5, 200)
	var im := _extract(sh, boxes[0], {"thr": 240, "erode": 1, "inner": 1, "minfrac": 0.5})
	var pin := _fit_height(im, 88, 0)
	# small soft green glow behind the pin
	var out := Image.create(pin.get_width() + 16, pin.get_height() + 16, false, Image.FORMAT_RGBA8)
	var glow := _glow(pin, 5, Color(0.25, 0.85, 0.35), 0.45)
	out.blend_rect(glow, Rect2i(Vector2i.ZERO, glow.get_size()), Vector2i.ZERO)
	out.blend_rect(pin, Rect2i(Vector2i.ZERO, pin.get_size()), Vector2i(8, 8))
	_save("res://assets/ui/hud/Icons/icon_map_pin.png", out, "GQ-16")


func _gq17() -> void:
	var sh := _load("GQ-17_coco_topdown_sprite_sheet_v2.png")
	var cw := 443
	var dirs := ["south", "east", "north", "west"]
	var frames: Array = []   # [dir, frame, Image(clean, trimmed), centroid in trimmed coordinates]
	for r in 2:
		for c in 4:
			var cell := Rect2i(c * cw, r * 443, cw, 443)
			var part := sh.get_region(cell)
			var box := _tight(part, 200)
			var im := _extract(part, box, {"thr": 200, "erode": 2, "inner": 2, "largest": true})
			frames.append([dirs[c], r, im, _centroid(im)])
	# one common scale, centred on the alpha centroid of every frame
	var ext := 1.0
	for f in frames:
		var im: Image = f[2]
		var cen: Vector2 = f[3]
		ext = maxf(ext, maxf(maxf(cen.x, im.get_width() - cen.x), maxf(cen.y, im.get_height() - cen.y)))
	var s := 61.0 / ext
	for f in frames:
		var im: Image = f[2]
		var cen: Vector2 = f[3]
		var sc := _resize_pm(im, maxi(1, int(round(im.get_width() * s))), maxi(1, int(round(im.get_height() * s))))
		var canvas := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		var pos := Vector2i(int(round(64.0 - cen.x * s)), int(round(64.0 - cen.y * s)))
		canvas.blend_rect(sc, Rect2i(Vector2i.ZERO, sc.get_size()), pos)
		_save("res://assets/characters/coco_walk/coco_walk_%s_%d.png" % [f[0], f[1]], canvas, "GQ-17")
	notes.append("coco: scale %.4f, canvas 128x128, alpha centroid at (64,64)" % s)


func _gq18() -> void:
	var sh := _load("GQ-18_sleep_morning_overlays_sheet.png")
	var names := ["overlay_night", "overlay_morning"]
	var inset := 14
	for i in 2:
		var white := Image.create(887, 887, false, Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		white.blend_rect(sh, Rect2i(i * 887, 0, 887, 887), Vector2i.ZERO)
		var im := white.get_region(Rect2i(inset, inset, 887 - 2 * inset, 887 - 2 * inset))
		im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		im.convert(Image.FORMAT_RGB8)
		var path := "res://assets/ui/%s.png" % names[i]
		_ensure_dir(path)
		im.save_png(ProjectSettings.globalize_path(path))
		made.append(["GQ-18", path, im])


func _gq20() -> void:
	var sh := _load("GQ-20_henry_portraits_sheet.png")
	var boxes := _sorted_reading(_find_boxes(sh, 153, 4, 5, 200), 300)
	var names := ["neutral", "smile", "thinking"]
	for i in 3:
		var im := _extract(sh, boxes[i], {"thr": 170, "erode": 2, "inner": 2})
		var s := minf(272.0 / im.get_width(), 290.0 / im.get_height())
		var sc := _resize_pm(im, int(round(im.get_width() * s)), int(round(im.get_height() * s)))
		var canvas := Image.create(272, 290, false, Image.FORMAT_RGBA8)
		canvas.blend_rect(sc, Rect2i(Vector2i.ZERO, sc.get_size()), Vector2i((272 - sc.get_width()) / 2, 290 - sc.get_height()))
		_save("res://assets/portraits/henry/%s.png" % names[i], canvas, "GQ-20")


# ---------------------------------------------------------------- io helpers

func _load(f: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path(SRC + f))
	im.convert(Image.FORMAT_RGBA8)
	return im


func _ensure_dir(res_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(res_path).get_base_dir())


func _save(res_path: String, im: Image, tag: String) -> void:
	_ensure_dir(res_path)
	im.save_png(ProjectSettings.globalize_path(res_path))
	made.append([tag, res_path, im])


# ---------------------------------------------------------------- geometry helpers

func _tight(im: Image, thr: int) -> Rect2i:
	var w := im.get_width()
	var h := im.get_height()
	var d := im.get_data()
	var x0 := w
	var y0 := h
	var x1 := -1
	var y1 := -1
	for y in h:
		var row := y * w
		for x in w:
			if d[(row + x) * 4 + 3] > thr:
				if x < x0: x0 = x
				if x > x1: x1 = x
				if y < y0: y0 = y
				if y > y1: y1 = y
	if x1 < 0:
		return Rect2i(0, 0, w, h)
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Connected regions of alpha > thr, merged when closer than gap_cells*F pixels. Tight pixel rects.
func _find_boxes(im: Image, thr: int, F: int, gap_cells: int, min_cells: int) -> Array:
	var w := im.get_width()
	var h := im.get_height()
	var d := im.get_data()
	var gw := (w + F - 1) / F
	var gh := (h + F - 1) / F
	var cells := PackedByteArray()
	cells.resize(gw * gh)
	for y in h:
		var row := y * w
		var cy := (y / F) * gw
		for x in range(0, w, 2):
			if d[(row + x) * 4 + 3] > thr:
				cells[cy + x / F] = 1
	# dilate (separable)
	var tmp := PackedByteArray()
	tmp.resize(gw * gh)
	for y in gh:
		for x in gw:
			if cells[y * gw + x] == 1:
				for dx in range(maxi(0, x - gap_cells), mini(gw, x + gap_cells + 1)):
					tmp[y * gw + dx] = 1
	var dil := PackedByteArray()
	dil.resize(gw * gh)
	for y in gh:
		for x in gw:
			if tmp[y * gw + x] == 1:
				for dy in range(maxi(0, y - gap_cells), mini(gh, y + gap_cells + 1)):
					dil[dy * gw + x] = 1
	var lab := PackedInt32Array()
	lab.resize(gw * gh)
	var stack := PackedInt32Array()
	stack.resize(gw * gh)
	var res: Array = []
	var cur := 0
	for s in gw * gh:
		if dil[s] == 1 and lab[s] == 0:
			cur += 1
			var sp := 1
			stack[0] = s
			lab[s] = cur
			var x0 := gw
			var y0 := gh
			var x1 := 0
			var y1 := 0
			var cnt := 0
			while sp > 0:
				sp -= 1
				var p := stack[sp]
				var px := p % gw
				var py := p / gw
				if cells[p] == 1:
					cnt += 1
					if px < x0: x0 = px
					if px > x1: x1 = px
					if py < y0: y0 = py
					if py > y1: y1 = py
				for k in 4:
					var qx := px + DX[k]
					var qy := py + DY[k]
					if qx < 0 or qy < 0 or qx >= gw or qy >= gh:
						continue
					var qi := qy * gw + qx
					if dil[qi] == 1 and lab[qi] == 0:
						lab[qi] = cur
						stack[sp] = qi
						sp += 1
			if cnt >= min_cells:
				var r := Rect2i(x0 * F, y0 * F, (x1 - x0 + 1) * F, (y1 - y0 + 1) * F)
				r = r.intersection(Rect2i(0, 0, w, h))
				var sub := im.get_region(r)
				var t := _tight(sub, thr)
				res.append(Rect2i(r.position + t.position, t.size))
	return res


func _sorted_reading(rects: Array, row_tol: int) -> Array:
	var r := rects.duplicate()
	r.sort_custom(func(a: Rect2i, b: Rect2i): return a.get_center().y < b.get_center().y)
	var rows: Array = []
	for rc in r:
		if rows.is_empty() or abs(rc.get_center().y - rows[rows.size() - 1][0].get_center().y) > row_tol:
			rows.append([rc])
		else:
			rows[rows.size() - 1].append(rc)
	var out: Array = []
	for row in rows:
		row.sort_custom(func(a: Rect2i, b: Rect2i): return a.get_center().x < b.get_center().x)
		out.append_array(row)
	return out


func _padded_region(sh: Image, rect: Rect2i, pad: int) -> Image:
	var out := Image.create(rect.size.x + pad * 2, rect.size.y + pad * 2, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	out.blit_rect(sh, rect, Vector2i(pad, pad))
	return out


func _centroid(im: Image) -> Vector2:
	var w := im.get_width()
	var h := im.get_height()
	var d := im.get_data()
	var sx := 0.0
	var sy := 0.0
	var sa := 0.0
	for y in h:
		for x in w:
			var a := float(d[(y * w + x) * 4 + 3])
			sx += a * x
			sy += a * y
			sa += a
	return Vector2(sx / sa, sy / sa)


func _clone_rect(im: Image, dst: Rect2i, offset: Vector2i) -> void:
	var tmp := im.get_region(Rect2i(dst.position + offset, dst.size))
	im.blit_rect(tmp, Rect2i(Vector2i.ZERO, dst.size), dst.position)


## Clone pixels from (pixel + offset) onto an ellipse, with a soft edge of `feather` pixels.
func _clone_ellipse(im: Image, c: Vector2, r: Vector2, feather: float, offset: Vector2i) -> void:
	var src: Image = im.duplicate()
	var x0 := int(c.x - r.x - feather) - 1
	var x1 := int(c.x + r.x + feather) + 1
	var y0 := int(c.y - r.y - feather) - 1
	var y1 := int(c.y + r.y + feather) + 1
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var nx := (x - c.x) / r.x
			var ny := (y - c.y) / r.y
			var dist := sqrt(nx * nx + ny * ny)            # 1.0 at ellipse edge
			var edge_px := (dist - 1.0) * minf(r.x, r.y)   # pixels beyond the edge
			var a := 1.0
			if edge_px > 0.0:
				a = 1.0 - clampf(edge_px / feather, 0.0, 1.0)
				a = a * a * (3.0 - 2.0 * a)
			if a <= 0.0:
				continue
			var o := src.get_pixel(x, y)
			var n := src.get_pixel(x + offset.x, y + offset.y)
			im.set_pixel(x, y, o.lerp(n, a))


# ---------------------------------------------------------------- cleaning

func _extract(sh: Image, rect: Rect2i, p: Dictionary) -> Image:
	var pad := 8
	var reg := _padded_region(sh, rect, pad)
	var cl := _clean(reg, p)
	var used := cl.get_used_rect()
	return cl.get_region(used)


func _erode(m: PackedByteArray, w: int, h: int, iters: int) -> PackedByteArray:
	var cur := m
	for it in iters:
		var o := PackedByteArray()
		o.resize(w * h)
		for y in range(1, h - 1):
			var row := y * w
			for x in range(1, w - 1):
				var i := row + x
				if cur[i] == 1 and cur[i - 1] == 1 and cur[i + 1] == 1 and cur[i - w] == 1 and cur[i + w] == 1:
					o[i] = 1
		cur = o
	return cur


func _keep_components(m: PackedByteArray, w: int, h: int, minfrac: float, largest_only: bool, minarea: int) -> PackedByteArray:
	var n := w * h
	var lab := PackedInt32Array()
	lab.resize(n)
	var areas := PackedInt32Array()
	areas.append(0)
	var stack := PackedInt32Array()
	stack.resize(n)
	var cur := 0
	for s in n:
		if m[s] == 1 and lab[s] == 0:
			cur += 1
			var sp := 1
			stack[0] = s
			lab[s] = cur
			var cnt := 0
			while sp > 0:
				sp -= 1
				var p := stack[sp]
				cnt += 1
				var px := p % w
				var py := p / w
				for k in 8:
					var qx := px + DX[k]
					var qy := py + DY[k]
					if qx < 0 or qy < 0 or qx >= w or qy >= h:
						continue
					var qi := qy * w + qx
					if m[qi] == 1 and lab[qi] == 0:
						lab[qi] = cur
						stack[sp] = qi
						sp += 1
			areas.append(cnt)
	var biggest := 0
	for a in areas:
		biggest = maxi(biggest, a)
	var keep := PackedByteArray()
	keep.resize(cur + 1)
	for i in range(1, cur + 1):
		if largest_only:
			keep[i] = 1 if areas[i] == biggest else 0
		else:
			keep[i] = 1 if (areas[i] >= minarea and float(areas[i]) >= minfrac * biggest) else 0
	var out := PackedByteArray()
	out.resize(n)
	for i in n:
		if lab[i] > 0 and keep[lab[i]] == 1:
			out[i] = 1
	return out


## Alpha threshold, speck removal, erosion, 1 px feather, and colour bleed from the solid interior.
func _clean(src: Image, p: Dictionary) -> Image:
	var thr: int = p.get("thr", 153)
	var er: int = p.get("erode", 1)
	var inner: int = p.get("inner", 1)
	var minfrac: float = p.get("minfrac", 0.02)
	var largest: bool = p.get("largest", false)
	var w := src.get_width()
	var h := src.get_height()
	var n := w * h
	var d := src.get_data()
	var m := PackedByteArray()
	m.resize(n)
	for i in n:
		if d[i * 4 + 3] > thr:
			m[i] = 1
	m = _keep_components(m, w, h, minfrac, largest, 12)
	var me := _erode(m, w, h, er)
	var core := _erode(me, w, h, inner)
	var rgb := PackedByteArray()
	rgb.resize(n * 3)
	var have := PackedByteArray()
	have.resize(n)
	var frontier := PackedInt32Array()
	for i in n:
		if core[i] == 1:
			rgb[i * 3] = d[i * 4]
			rgb[i * 3 + 1] = d[i * 4 + 1]
			rgb[i * 3 + 2] = d[i * 4 + 2]
			have[i] = 1
			frontier.append(i)
	for step in inner + 2:
		var nxt := PackedInt32Array()
		for pi in frontier:
			var px := pi % w
			var py := pi / w
			for k in 4:
				var qx := px + DX[k]
				var qy := py + DY[k]
				if qx < 0 or qy < 0 or qx >= w or qy >= h:
					continue
				var qi := qy * w + qx
				if have[qi] == 0:
					rgb[qi * 3] = rgb[pi * 3]
					rgb[qi * 3 + 1] = rgb[pi * 3 + 1]
					rgb[qi * 3 + 2] = rgb[pi * 3 + 2]
					have[qi] = 1
					nxt.append(qi)
		frontier = nxt
	var out := PackedByteArray()
	out.resize(n * 4)
	for y in range(1, h - 1):
		var row := y * w
		for x in range(1, w - 1):
			var i := row + x
			var s := me[i - w - 1] + me[i - w] + me[i - w + 1] + me[i - 1] + me[i] + me[i + 1] + me[i + w - 1] + me[i + w] + me[i + w + 1]
			if s == 0:
				continue
			out[i * 4 + 3] = (s * 255) / 9
			if have[i] == 1:
				out[i * 4] = rgb[i * 3]
				out[i * 4 + 1] = rgb[i * 3 + 1]
				out[i * 4 + 2] = rgb[i * 3 + 2]
			else:
				out[i * 4] = d[i * 4]
				out[i * 4 + 1] = d[i * 4 + 1]
				out[i * 4 + 2] = d[i * 4 + 2]
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out)


## Lanczos resize in premultiplied alpha (no dark or light fringes at the edges).
func _resize_pm(im: Image, nw: int, nh: int) -> Image:
	var w := im.get_width()
	var h := im.get_height()
	var d := im.get_data()
	for i in w * h:
		var a := d[i * 4 + 3]
		d[i * 4] = (d[i * 4] * a) / 255
		d[i * 4 + 1] = (d[i * 4 + 1] * a) / 255
		d[i * 4 + 2] = (d[i * 4 + 2] * a) / 255
	var t := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	t.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
	var o := t.get_data()
	for i in nw * nh:
		var a := o[i * 4 + 3]
		if a == 0:
			o[i * 4] = 0
			o[i * 4 + 1] = 0
			o[i * 4 + 2] = 0
		else:
			o[i * 4] = mini(255, (o[i * 4] * 255) / a)
			o[i * 4 + 1] = mini(255, (o[i * 4 + 1] * 255) / a)
			o[i * 4 + 2] = mini(255, (o[i * 4 + 2] * 255) / a)
	return Image.create_from_data(nw, nh, false, Image.FORMAT_RGBA8, o)


func _with_margin(im: Image, m: int) -> Image:
	if m <= 0:
		return im
	var o := Image.create(im.get_width() + m * 2, im.get_height() + m * 2, false, Image.FORMAT_RGBA8)
	o.fill(Color(0, 0, 0, 0))
	o.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(m, m))
	return o


func _fit_width(im: Image, wpx: int, margin: int) -> Image:
	var s := float(wpx) / im.get_width()
	return _with_margin(_resize_pm(im, wpx, maxi(1, int(round(im.get_height() * s)))), margin)


func _fit_height(im: Image, hpx: int, margin: int) -> Image:
	var s := float(hpx) / im.get_height()
	return _with_margin(_resize_pm(im, maxi(1, int(round(im.get_width() * s))), hpx), margin)


## Fit the longest side into (size - 2*margin) and centre on a size x size canvas.
func _square(im: Image, size: int, margin: int) -> Image:
	var avail := size - margin * 2
	var s := minf(float(avail) / im.get_width(), float(avail) / im.get_height())
	var sc := _resize_pm(im, maxi(1, int(round(im.get_width() * s))), maxi(1, int(round(im.get_height() * s))))
	var o := Image.create(size, size, false, Image.FORMAT_RGBA8)
	o.fill(Color(0, 0, 0, 0))
	o.blit_rect(sc, Rect2i(Vector2i.ZERO, sc.get_size()), Vector2i((size - sc.get_width()) / 2, (size - sc.get_height()) / 2))
	return o


func _glow(im: Image, radius: int, col: Color, strength: float) -> Image:
	var w := im.get_width() + 16
	var h := im.get_height() + 16
	var m := Image.create(w, h, false, Image.FORMAT_RGBA8)
	m.fill(Color(0, 0, 0, 0))
	m.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(8, 8))
	var d := m.get_data()
	var a := PackedFloat32Array()
	a.resize(w * h)
	for i in w * h:
		a[i] = d[i * 4 + 3] / 255.0
	for pass_i in 3:
		var b := PackedFloat32Array()
		b.resize(w * h)
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var i := y * w + x
				var s := 0.0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						s += a[i + dy * w + dx]
				b[i] = minf(1.0, s / 9.0 * 1.6)
		a = b
	var out := PackedByteArray()
	out.resize(w * h * 4)
	for i in w * h:
		out[i * 4] = int(col.r * 255)
		out[i * 4 + 1] = int(col.g * 255)
		out[i * 4 + 2] = int(col.b * 255)
		out[i * 4 + 3] = int(clampf(a[i] * strength, 0.0, 1.0) * 255)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out)


# ---------------------------------------------------------------- contact sheets

func _build_previews() -> void:
	DirAccess.make_dir_recursive_absolute(PREVIEW_DIR)
	var tags: Array = []
	for e in made:
		if not tags.has(e[0]):
			tags.append(e[0])
	var cell := 330
	var bgs := [Color(0.5, 0.5, 0.5), Color.WHITE, Color(0.07, 0.07, 0.1)]
	for tag in tags:
		var items: Array = []
		for e in made:
			if e[0] == tag:
				items.append(e)
		var per_row := 2
		var rows := (items.size() + per_row - 1) / per_row
		var tw := 3 * (cell + 4)
		var sheet := Image.create(per_row * (tw + 12), rows * (cell + 12), false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.3, 0.1, 0.3))
		for idx in items.size():
			var im: Image = items[idx][2].duplicate()
			im.convert(Image.FORMAT_RGBA8)
			var s := minf(4.0, minf(float(cell) / im.get_width(), float(cell) / im.get_height()))
			if s != 1.0:
				im = _resize_pm(im, maxi(1, int(im.get_width() * s)), maxi(1, int(im.get_height() * s)))
			var ox := (idx % per_row) * (tw + 12)
			var oy := (idx / per_row) * (cell + 12)
			for b in 3:
				var tile := Image.create(cell, cell, false, Image.FORMAT_RGBA8)
				tile.fill(bgs[b])
				tile.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((cell - im.get_width()) / 2, (cell - im.get_height()) / 2))
				sheet.blit_rect(tile, Rect2i(0, 0, cell, cell), Vector2i(ox + b * (cell + 4), oy))
		sheet.save_png(PREVIEW_DIR + "sheet_%s.png" % tag)
