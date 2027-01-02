extends SceneTree
## Makes the overgrowth that closes a woodland path, out of the bushes of the same painting, so it has the scene's own light and
## brushwork. Each clump is cut along its leaves (bright leaves stand out past the edge, the dark gaps between them fall away).
## Godot --headless --path . -s res://tools/draw_overgrowth.gd [-- <other output folder>]

const SCENES := "res://assets/environments/woodland/"
const OUT := "res://assets/environments/woodland/blockers/"
## "area": the part of the painting the picture covers. A clump: [middle in the painting, its half size, where it goes, turned round].
const PICTURES := {
	"w02_overgrowth": {"from": "W02-old-forest-road.png", "area": Rect2i(1440, 170, 232, 300), "clumps": [
		[Vector2(1596, 560), Vector2(95, 75), Vector2(1610, 262), false],
		[Vector2(1400, 640), Vector2(85, 70), Vector2(1545, 292), false],
		[Vector2(1566, 660), Vector2(95, 75), Vector2(1625, 335), true],
		[Vector2(1470, 850), Vector2(85, 65), Vector2(1548, 362), false],
		[Vector2(1590, 820), Vector2(90, 65), Vector2(1630, 400), true]]},
	"w05_overgrowth": {"from": "W05-mossy-clearing.png", "area": Rect2i(1440, 240, 232, 300), "clumps": [
		[Vector2(1600, 690), Vector2(95, 75), Vector2(1615, 335), false],
		[Vector2(90, 480), Vector2(85, 70), Vector2(1548, 372), false],
		[Vector2(1500, 745), Vector2(90, 70), Vector2(1628, 408), true],
		[Vector2(95, 565), Vector2(85, 65), Vector2(1550, 440), true],
		[Vector2(1590, 850), Vector2(95, 65), Vector2(1630, 470), false]]},
	"w06_overgrowth": {"from": "W06-hale-cabin.png", "area": Rect2i(1330, 0, 280, 204), "clumps": [
		[Vector2(945, 75), Vector2(90, 65), Vector2(1510, 40), false],
		[Vector2(1560, 440), Vector2(85, 70), Vector2(1430, 82), false],
		[Vector2(1050, 90), Vector2(85, 65), Vector2(1515, 105), true],
		[Vector2(860, 880), Vector2(85, 50), Vector2(1430, 140), true],
		[Vector2(1590, 560), Vector2(80, 60), Vector2(1500, 150), false]]},
	"w20_overgrowth": {"from": "W20-ancient-garden.png", "area": Rect2i(760, 770, 240, 171), "clumps": [
		[Vector2(1100, 870), Vector2(75, 55), Vector2(850, 840), false],
		[Vector2(570, 860), Vector2(75, 55), Vector2(920, 846), false],
		[Vector2(1540, 830), Vector2(85, 55), Vector2(880, 885), true]]},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else ProjectSettings.globalize_path(OUT)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.045
	for id in PICTURES:
		var def: Dictionary = PICTURES[id]
		var painting := Image.load_from_file(ProjectSettings.globalize_path(SCENES + def.from))
		painting.convert(Image.FORMAT_RGBA8)
		var area: Rect2i = def.area
		var image := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
		for clump in def.clumps:
			_shade(image, clump, area)
			_lay(image, painting, clump, area, noise)
		image.save_png(out.path_join(id + ".png"))
		print(id, " ", image.get_size())
	quit()


## The soft shadow a clump throws on what lies under it.
func _shade(image: Image, clump: Array, area: Rect2i) -> void:
	var half: Vector2 = clump[1] * 1.05
	var middle: Vector2 = clump[2] + Vector2(-4, 14) - Vector2(area.position)
	for y in image.get_height():
		for x in image.get_width():
			var d := ((Vector2(x, y) - middle) / half).length()
			if d < 1.0:
				var old := image.get_pixel(x, y)
				image.set_pixel(x, y, old.blend(Color(0.05, 0.06, 0.03, 0.55 * smoothstep(1.0, 0.55, d))))


func _lay(image: Image, painting: Image, clump: Array, area: Rect2i, noise: FastNoiseLite) -> void:
	var half: Vector2 = clump[1]
	var middle: Vector2 = clump[2] - Vector2(area.position)
	for y in image.get_height():
		for x in image.get_width():
			var off := Vector2(x, y) - middle
			var d := (off / half).length()
			if d > 1.25:
				continue
			var from := Vector2i(clump[0] + Vector2(-off.x if clump[3] else off.x, off.y))
			if not Rect2i(Vector2i.ZERO, painting.get_size()).has_point(from):
				continue
			var c := painting.get_pixelv(from)
			var leaf := clampf((c.get_luminance() - 0.16) * 2.2, -0.35, 0.4)
			var edge := 0.86 - d + leaf * 0.55 + noise.get_noise_2d(from.x, from.y) * 0.3
			c.a = smoothstep(-0.03, 0.05, edge)
			if c.a > 0.0:
				image.set_pixel(x, y, image.get_pixel(x, y).blend(c))
