extends "res://scripts/coast_scene.gd"
## The Campground, seen from above, between the bushes from the lake's near shore: two tents round a fire.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/campground.png"
	COLLISION_DATA = "res://data/campground_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(130)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(80, 465)
	SPAWN_FROM_MAP = Vector2(80, 465)
	SPAWNS = {
		"from_lake": Vector2(80, 465),
	}
	GATE_RECT = Rect2(0, 0, 0, 0) # not on the town map: the way in is from the scene beside it
	EXITS = [
		{"rect": Rect2(-20, 395, 44, 130), "scene": "res://scenes/LakeSE.tscn", "spawn": "from_camp"},
	]
	TALL = [
		{"name": "Table", "sort": [Vector2(1174, 452), Vector2(1466, 425)], "outline": [
			Vector2(1205, 402), Vector2(1350, 345), Vector2(1430, 378), Vector2(1425, 400), Vector2(1415, 415), Vector2(1466, 425),
			Vector2(1465, 440), Vector2(1455, 445), Vector2(1458, 478), Vector2(1440, 478), Vector2(1435, 455), Vector2(1345, 495),
			Vector2(1350, 522), Vector2(1318, 525), Vector2(1315, 490), Vector2(1300, 485), Vector2(1302, 512), Vector2(1285, 512),
			Vector2(1265, 470), Vector2(1238, 488), Vector2(1222, 488), Vector2(1235, 440), Vector2(1220, 445), Vector2(1215, 474),
			Vector2(1190, 474), Vector2(1185, 445), Vector2(1174, 435), Vector2(1205, 420),
		]},
		{"name": "LogNear", "sort": 540.0, "outline": [
			Vector2(750, 514), Vector2(912, 512), Vector2(914, 556), Vector2(890, 562), Vector2(880, 556), Vector2(778, 558),
			Vector2(768, 562), Vector2(752, 556),
		]},
		{"name": "LogLeft", "sort": [Vector2(642, 432), Vector2(776, 374)], "outline": [
			Vector2(642, 408), Vector2(752, 351), Vector2(776, 362), Vector2(774, 388), Vector2(762, 398), Vector2(690, 434),
			Vector2(668, 446), Vector2(645, 436),
		]},
		{"name": "LogRight", "sort": [Vector2(878, 372), Vector2(1008, 428)], "outline": [
			Vector2(880, 352), Vector2(904, 350), Vector2(1006, 408), Vector2(1006, 434), Vector2(985, 448), Vector2(955, 446),
			Vector2(940, 430), Vector2(878, 388),
		]},
		{"name": "Canoe", "sort": [Vector2(165, 690), Vector2(512, 772)], "outline": [
			Vector2(165, 660), Vector2(205, 600), Vector2(270, 596), Vector2(400, 640), Vector2(480, 690), Vector2(510, 750),
			Vector2(508, 778), Vector2(495, 775), Vector2(440, 745), Vector2(440, 792), Vector2(425, 792), Vector2(410, 750),
			Vector2(395, 790), Vector2(378, 785), Vector2(392, 725), Vector2(262, 690), Vector2(272, 740), Vector2(255, 740),
			Vector2(240, 700), Vector2(225, 730), Vector2(210, 728), Vector2(228, 680), Vector2(165, 678),
		]},
	]
	LOOKS = [
		{"id": "tent", "pos": Vector2(500, 368), "lines": ["A proper bed and a rug. That is not camping, that is moving house."]},
		{"id": "fire", "pos": Vector2(828, 590), "lines": ["Lit, banked, and nobody about. They cannot have gone far."]},
		{"id": "canoe", "pos": Vector2(330, 580), "lines": ["Upside down to keep the rain out. The paint has met a few rocks."]},
		{"id": "table", "pos": Vector2(1190, 520), "lines": ["Crumbs, a jam lid, and a very pleased beetle."]},
		{"id": "axe", "pos": Vector2(1270, 680), "lines": ["I will leave that exactly where it is."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "campground"
	SCENE_ID = "campground"
