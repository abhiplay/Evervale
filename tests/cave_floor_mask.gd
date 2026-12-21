extends RefCounted
## Floor / non-floor classification of assets/environments/cave_interior.webp, used by tests/cave_interior_art_test.gd.
##
## Method (documented so the test and the audit agree):
##  1. Colour: a pixel is dirt when its hue is 12..45 degrees, saturation >= 0.34 and value >= 0.22 (the warm brown of the
##     path, lit or in shade). Grey rock, dark rock, stalactite curtains, moss, water, crystals, the black void and the
##     blue/purple glow all fail this.
##  2. A 9x9 majority filter removes single pebbles/cracks inside the dirt and specks of dirt-coloured rock.
##  3. Hand-set polygons (tests/fixtures/cave_rock_exceptions.json, picture pixels) force pixels to ROCK where the colour test is
##     fooled: torch-lit rock walls in the torch nooks are warm brown too, as is the wood of the crates and the mine cart.
##     Polygons under "floor" force pixels to DIRT (none needed so far).
## The mask is 1 for dirt/floor and 0 for everything else.

const IMAGE := "res://assets/environments/cave_interior.webp"
const EXCEPTIONS := "res://tests/fixtures/cave_rock_exceptions.json"


static func build() -> Dictionary:
	var img := Image.load_from_file(ProjectSettings.globalize_path(IMAGE))
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var raw := PackedByteArray()
	raw.resize(w * h)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var hh := c.h * 360.0
			raw[y * w + x] = 1 if (hh >= 12.0 and hh <= 45.0 and c.s >= 0.34 and c.v >= 0.22) else 0
	var sat := PackedInt32Array()
	sat.resize((w + 1) * (h + 1))
	for y in h:
		var run := 0
		for x in w:
			run += raw[y * w + x]
			sat[(y + 1) * (w + 1) + x + 1] = sat[y * (w + 1) + x + 1] + run
	var mask := PackedByteArray()
	mask.resize(w * h)
	var r := 4
	for y in h:
		for x in w:
			var x0 := maxi(0, x - r)
			var x1 := mini(w, x + r + 1)
			var y0 := maxi(0, y - r)
			var y1 := mini(h, y + r + 1)
			var n := sat[y1 * (w + 1) + x1] - sat[y0 * (w + 1) + x1] - sat[y1 * (w + 1) + x0] + sat[y0 * (w + 1) + x0]
			mask[y * w + x] = 1 if n * 2 > (x1 - x0) * (y1 - y0) else 0
	if FileAccess.file_exists(EXCEPTIONS):
		var ex = JSON.parse_string(FileAccess.get_file_as_string(EXCEPTIONS))
		for key in ["rock", "floor"]:
			for entry in ex.get(key, []):
				var poly := PackedVector2Array()
				for p in entry.polygon:
					poly.append(Vector2(p[0], p[1]))
				var bb := Rect2(poly[0], Vector2.ZERO)
				for p in poly:
					bb = bb.expand(p)
				for y in range(maxi(0, int(bb.position.y)), mini(h, int(bb.end.y) + 1)):
					for x in range(maxi(0, int(bb.position.x)), mini(w, int(bb.end.x) + 1)):
						if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
							mask[y * w + x] = 1 if key == "floor" else 0
	return {"mask": mask, "w": w, "h": h, "image": img}
