extends SceneTree
## The Community Garden's shed as it is seen from the front, closed and open, from the two paintings of it, and the ground that
## hides the flat shed, the barrel and the pots painted in the backdrop: leaves, mud and grass of the same painting.
## Godot --headless --path . -s res://tools/draw_shed.gd

const DRAFTS := "res://assets/generated/garden_quest/"
const GARDEN := "res://assets/environments/garden/"
## The shed's pictures are kept at twice the size they are shown at.
const KEPT := 0.5
const AREA := Rect2i(1010, 0, 480, 370)
## [middle in the painting, half its size, where it goes, turned round, soft edges instead of leaves]
const CLUMPS := [
	[Vector2(1000, 395), Vector2(95, 60), Vector2(1140, 285), false, true],
	[Vector2(1120, 480), Vector2(95, 50), Vector2(1260, 275), false, true],
	[Vector2(620, 400), Vector2(60, 50), Vector2(1400, 280), false, true],
	[Vector2(600, 480), Vector2(60, 40), Vector2(1370, 318), false, true],
	[Vector2(640, 540), Vector2(60, 60), Vector2(1400, 210), true, true],
	[Vector2(1000, 60), Vector2(85, 62), Vector2(1120, 95), false, false],
	[Vector2(1160, 690), Vector2(90, 62), Vector2(1215, 95), true, false],
	[Vector2(1600, 440), Vector2(85, 65), Vector2(1320, 90), false, false],
	[Vector2(1000, 90), Vector2(70, 50), Vector2(1125, 165), true, false],
	[Vector2(1620, 290), Vector2(70, 55), Vector2(1385, 130), true, false],
	[Vector2(960, 150), Vector2(50, 34), Vector2(1118, 220), false, false],
]


func _initialize() -> void:
	for state in ["closed", "open"]:
		var image := Image.load_from_file(ProjectSettings.globalize_path(DRAFTS + "shed_%s_draft.png" % state))
		image.convert(Image.FORMAT_RGBA8)
		image.fix_alpha_edges()
		image.resize(int(image.get_width() * KEPT), int(image.get_height() * KEPT), Image.INTERPOLATE_LANCZOS)
		image.save_png(ProjectSettings.globalize_path(GARDEN + "shed_front_%s.png" % state))
	var painting := Image.load_from_file(ProjectSettings.globalize_path(GARDEN + "community_garden.webp"))
	painting.convert(Image.FORMAT_RGBA8)
	var ground := Image.create_empty(AREA.size.x, AREA.size.y, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.045
	for clump in CLUMPS:
		var half: Vector2 = clump[1]
		for y in AREA.size.y:
			for x in AREA.size.x:
				var off := Vector2(AREA.position + Vector2i(x, y)) - Vector2(clump[2])
				var d := (off / half).length()
				if d > 1.25:
					continue
				var from := Vector2i(clump[0] + Vector2(-off.x if clump[3] else off.x, off.y))
				if not Rect2i(Vector2i.ZERO, painting.get_size()).has_point(from):
					continue
				var c := painting.get_pixelv(from)
				var rough := noise.get_noise_2d(from.x, from.y) * 0.3
				if clump[4]:
					c.a = smoothstep(1.1, 0.8, d + rough)
				else:
					c.a = smoothstep(-0.03, 0.05, 0.86 - d + clampf((c.get_luminance() - 0.16) * 2.2, -0.35, 0.4) * 0.55 + rough)
				if c.a > 0.0:
					ground.set_pixel(x, y, ground.get_pixel(x, y).blend(c))
	ground.save_png(ProjectSettings.globalize_path(GARDEN + "shed_ground.png"))
	quit()
