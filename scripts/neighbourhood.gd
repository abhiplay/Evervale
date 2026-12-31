extends "res://scripts/coast_scene.gd"
## The Residential Neighbourhood, seen from above, entered from the town map's cottages: a lane runs up to a round paved place with a pump,
## between four cottages. At the lower right lies a garden that nobody has kept for years. Eleanor Finch lives behind the green letterbox.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/neighbourhood.png"
	COLLISION_DATA = "res://data/neighbourhood_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(130)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(810, 850)
	SPAWN_FROM_MAP = Vector2(810, 850)
	SPAWNS = {
		"from_map": Vector2(810, 850),
	}
	GATE_RECT = Rect2(680, 884, 260, 40)
	TALL = [
		{"name": "GateNorthWest", "outline": [
			Vector2(500, 278), Vector2(516, 272), Vector2(540, 262), Vector2(550, 260), Vector2(552, 325), Vector2(518, 340),
			Vector2(500, 340),
		]},
		{"name": "LetterboxRed", "outline": [
			Vector2(594, 195), Vector2(615, 180), Vector2(640, 188), Vector2(640, 215), Vector2(622, 222), Vector2(620, 290),
			Vector2(606, 290), Vector2(606, 222), Vector2(594, 215),
		]},
		{"name": "GateNorthEastA", "outline": [
			Vector2(1009, 222), Vector2(1024, 219), Vector2(1025, 250), Vector2(1035, 235), Vector2(1067, 250), Vector2(1067, 306),
			Vector2(1035, 295), Vector2(1024, 285), Vector2(1009, 282),
		]},
		{"name": "GateNorthEastB", "outline": [
			Vector2(1104, 272), Vector2(1130, 285), Vector2(1132, 273), Vector2(1147, 273), Vector2(1147, 290), Vector2(1210, 290),
			Vector2(1210, 326), Vector2(1147, 326), Vector2(1147, 338), Vector2(1132, 337), Vector2(1104, 330),
		]},
		{"name": "GateWest", "outline": [
			Vector2(155, 582), Vector2(165, 590), Vector2(268, 596), Vector2(268, 575), Vector2(285, 572), Vector2(335, 567),
			Vector2(338, 632), Vector2(285, 642), Vector2(155, 638),
		]},
		{"name": "LetterboxGreen", "outline": [
			Vector2(396, 470), Vector2(420, 455), Vector2(450, 460), Vector2(450, 500), Vector2(425, 508), Vector2(425, 593),
			Vector2(411, 593), Vector2(411, 500), Vector2(397, 497),
		]},
		{"name": "LetterboxYellow", "outline": [
			Vector2(1170, 465), Vector2(1190, 452), Vector2(1223, 458), Vector2(1222, 495), Vector2(1209, 502), Vector2(1209, 593),
			Vector2(1196, 593), Vector2(1196, 502), Vector2(1171, 495),
		]},
		{"name": "GateEast", "outline": [
			Vector2(1271, 565), Vector2(1310, 580), Vector2(1312, 570), Vector2(1328, 570), Vector2(1330, 590), Vector2(1485, 580),
			Vector2(1485, 620), Vector2(1330, 625), Vector2(1328, 634), Vector2(1312, 634), Vector2(1271, 620),
		]},
		{"name": "Lamp", "outline": [
			Vector2(700, 226), Vector2(726, 258), Vector2(719, 295), Vector2(712, 308), Vector2(711, 380), Vector2(718, 410),
			Vector2(721, 440), Vector2(679, 440), Vector2(682, 410), Vector2(689, 380), Vector2(688, 308), Vector2(681, 295),
			Vector2(674, 258),
		]},
		{"name": "Pump", "outline": [
			Vector2(835, 292), Vector2(850, 298), Vector2(862, 310), Vector2(873, 345), Vector2(882, 350), Vector2(878, 356),
			Vector2(866, 350), Vector2(848, 312), Vector2(848, 350), Vector2(857, 385), Vector2(857, 392), Vector2(826, 395),
			Vector2(790, 395), Vector2(789, 355), Vector2(808, 350), Vector2(812, 345), Vector2(808, 330), Vector2(822, 322),
			Vector2(824, 305),
		]},
		{"name": "Bench", "sort": 279.0, "outline": [
			Vector2(822, 207), Vector2(926, 228), Vector2(925, 262), Vector2(922, 292), Vector2(905, 306), Vector2(895, 306),
			Vector2(893, 292), Vector2(812, 272), Vector2(806, 286), Vector2(799, 284), Vector2(800, 250), Vector2(806, 235),
			Vector2(815, 228),
		]},
		{"name": "WashingLine", "outline": [
			Vector2(195, 628), Vector2(205, 630), Vector2(208, 645), Vector2(225, 650), Vector2(272, 660), Vector2(330, 660),
			Vector2(386, 647), Vector2(402, 640), Vector2(402, 622), Vector2(418, 622), Vector2(418, 756), Vector2(404, 756),
			Vector2(404, 650), Vector2(389, 652), Vector2(390, 697), Vector2(345, 705), Vector2(328, 702), Vector2(328, 727),
			Vector2(288, 725), Vector2(285, 668), Vector2(275, 668), Vector2(275, 736), Vector2(222, 728), Vector2(222, 658),
			Vector2(208, 652), Vector2(207, 742), Vector2(193, 738),
		]},
		{"name": "Wheelbarrow", "outline": [
			Vector2(447, 718), Vector2(500, 690), Vector2(530, 695), Vector2(555, 680), Vector2(590, 693), Vector2(590, 702),
			Vector2(562, 715), Vector2(560, 740), Vector2(597, 740), Vector2(592, 780), Vector2(565, 780), Vector2(545, 770),
			Vector2(530, 755), Vector2(510, 780), Vector2(500, 787), Vector2(490, 760), Vector2(455, 775), Vector2(450, 770),
			Vector2(465, 748),
		]},
		{"name": "OldFenceNorth", "sort": [Vector2(955, 690), Vector2(978, 660), Vector2(1156, 660)], "outline": [
			Vector2(955, 628), Vector2(965, 612), Vector2(980, 610), Vector2(1015, 592), Vector2(1027, 592), Vector2(1030, 605),
			Vector2(1140, 605), Vector2(1143, 596), Vector2(1152, 596), Vector2(1156, 612), Vector2(1154, 652), Vector2(1140, 655),
			Vector2(1030, 642), Vector2(1020, 655), Vector2(975, 660), Vector2(955, 690),
		]},
		{"name": "Birdbath", "outline": [
			Vector2(1315, 650), Vector2(1330, 640), Vector2(1370, 640), Vector2(1385, 652), Vector2(1382, 668), Vector2(1360, 678),
			Vector2(1358, 700), Vector2(1368, 712), Vector2(1365, 720), Vector2(1330, 718), Vector2(1335, 700), Vector2(1340, 680),
			Vector2(1318, 668),
		]},
		{"name": "WateringCan", "outline": [
			Vector2(1392, 718), Vector2(1400, 716), Vector2(1420, 735), Vector2(1425, 720), Vector2(1435, 702), Vector2(1455, 705),
			Vector2(1465, 718), Vector2(1480, 722), Vector2(1478, 740), Vector2(1465, 750), Vector2(1462, 765), Vector2(1422, 762),
			Vector2(1418, 752),
		]},
	]
	LOOKS = [
		{"id": "pump", "pos": Vector2(820, 448), "lines": ["It still runs. So cold it makes my teeth ache."]},
		{"id": "red_letterbox", "pos": Vector2(640, 318), "lines": ["Letters up to the lid. Somebody has been away a long while."]},
		{"id": "old_garden", "pos": Vector2(1215, 668), "lines": ["Nobody has weeded here for years. The beds are still perfectly square."]},
		{"id": "watering_can", "pos": Vector2(1440, 785), "lines": ["More rust than can. It would still hold a pint."]},
		{"id": "washing", "pos": Vector2(305, 765), "lines": ["Dry since this morning, I would say. It smells of lavender."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "residential"
	SCENE_ID = "neighbourhood"
