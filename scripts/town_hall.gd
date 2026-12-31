extends "res://scripts/coast_scene.gd"
## The Town Hall, seen from above, along the pavement from the Town Square: the paved court with its fountain. Both ways out go back to the square, and the big door is shut.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/town_hall.png"
	COLLISION_DATA = "res://data/town_hall_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(130)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(80, 505)
	SPAWN_FROM_MAP = Vector2(80, 505)
	SPAWNS = {
		"from_town": Vector2(80, 505),
	}
	GATE_RECT = Rect2(0, 0, 0, 0) # not on the town map: the way in is from the scene beside it
	EXITS = [
		{"rect": Rect2(-20, 435, 44, 140), "scene": "res://scenes/TownSquare.tscn", "spawn": "from_town_hall"},
		{"rect": Rect2(660, 880, 220, 40), "scene": "res://scenes/TownSquare.tscn", "spawn": "from_town_hall"},
	]
	TALL = [
		{"name": "LampLeft", "outline": [
			Vector2(249, 344), Vector2(274, 375), Vector2(266, 408), Vector2(256, 418), Vector2(258, 480), Vector2(268, 515),
			Vector2(274, 535), Vector2(226, 538), Vector2(230, 515), Vector2(240, 480), Vector2(243, 418), Vector2(232, 408),
			Vector2(225, 375),
		]},
		{"name": "LampRight", "outline": [
			Vector2(1278, 346), Vector2(1303, 374), Vector2(1295, 410), Vector2(1285, 420), Vector2(1286, 485), Vector2(1296, 515),
			Vector2(1302, 538), Vector2(1254, 540), Vector2(1260, 515), Vector2(1270, 485), Vector2(1271, 420), Vector2(1262, 410),
			Vector2(1254, 374),
		]},
		{"name": "Fountain", "sort": 470.0, "outline": [
			Vector2(472, 374), Vector2(486, 395), Vector2(488, 412), Vector2(525, 425), Vector2(520, 445), Vector2(500, 458),
			Vector2(440, 458), Vector2(425, 445), Vector2(424, 425), Vector2(455, 412), Vector2(456, 392),
		]},
		{"name": "Noticeboard", "sort": [Vector2(1044, 456), Vector2(1186, 480)], "outline": [
			Vector2(1112, 338), Vector2(1182, 365), Vector2(1184, 480), Vector2(1186, 494), Vector2(1160, 494), Vector2(1160, 480),
			Vector2(1068, 455), Vector2(1066, 472), Vector2(1044, 470), Vector2(1046, 345), Vector2(1058, 340), Vector2(1068, 352),
		]},
		{"name": "BenchLeft", "sort": 680.0, "outline": [
			Vector2(340, 632), Vector2(472, 624), Vector2(478, 655), Vector2(492, 662), Vector2(496, 705), Vector2(484, 708),
			Vector2(478, 688), Vector2(370, 692), Vector2(372, 716), Vector2(362, 720), Vector2(346, 700), Vector2(350, 672),
		]},
		{"name": "BenchRight", "sort": 680.0, "outline": [
			Vector2(1078, 612), Vector2(1214, 628), Vector2(1210, 690), Vector2(1190, 718), Vector2(1180, 716), Vector2(1180, 690),
			Vector2(1072, 682), Vector2(1062, 700), Vector2(1050, 698), Vector2(1052, 665), Vector2(1074, 648),
		]},
		{"name": "PillarLeft", "outline": [
			Vector2(640, 757), Vector2(664, 753), Vector2(688, 765), Vector2(686, 862), Vector2(642, 862),
		]},
		{"name": "PillarRight", "outline": [
			Vector2(855, 768), Vector2(878, 753), Vector2(902, 765), Vector2(900, 862), Vector2(858, 862),
		]},
	]
	LOOKS = [
		{"id": "door", "pos": Vector2(800, 376), "lines": ["Closed until Monday. The step is worn where people wait."]},
		{"id": "noticeboard", "pos": Vector2(1112, 515), "lines": ["Lost: one ladder. Found: one ladder. Two different hands. Nobody has put them together."]},
		{"id": "fountain", "pos": Vector2(474, 650), "lines": ["Pennies on the bottom, mostly the small ones."]},
		{"id": "roses", "pos": Vector2(1330, 560), "lines": ["Clipped to the inch. Somebody comes here with a ruler."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "town_hall"
	SCENE_ID = "town_hall"
