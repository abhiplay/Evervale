extends "res://scripts/coast_scene.gd"
## The Riverbank, seen from above, entered from the town map's Riverbank place: the path comes in at the left, over the stone bridge, and
## runs along the grassy bank to the willow and the boat landing. The river goes on to the sea at the lower right.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/riverbank.png"
	COLLISION_DATA = "res://data/riverbank_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(130)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(58, 276)
	SPAWN_FROM_MAP = Vector2(58, 276)
	SPAWNS = {
		"from_map": Vector2(58, 276),
		"from_mill": Vector2(1412, 358),
	}
	EXITS = [
		{"rect": Rect2(1472, 285, 50, 70), "scene": "res://scenes/OldMill.tscn", "spawn": "from_riverbank"}, # the last stepping stone
	]
	GATE_RECT = Rect2(-20, 225, 44, 85)
	TALL = [
		{"name": "BridgeWall", "outline": [
			Vector2(75, 258), Vector2(104, 255), Vector2(150, 229), Vector2(200, 211), Vector2(255, 205), Vector2(300, 207),
			Vector2(350, 217), Vector2(411, 240), Vector2(441, 240), Vector2(441, 289), Vector2(380, 280), Vector2(320, 262),
			Vector2(260, 245), Vector2(200, 262), Vector2(150, 285), Vector2(106, 305), Vector2(76, 308),
		]},
		{"name": "Bench", "sort": 318.0, "outline": [
			Vector2(774, 268), Vector2(920, 240), Vector2(928, 248), Vector2(945, 272), Vector2(948, 300), Vector2(944, 325),
			Vector2(930, 322), Vector2(808, 340), Vector2(803, 354), Vector2(792, 352), Vector2(778, 332),
		]},
		{"name": "Lamp", "outline": [
			Vector2(1053, 298), Vector2(1078, 326), Vector2(1069, 368), Vector2(1058, 378), Vector2(1060, 430), Vector2(1071, 470),
			Vector2(1066, 483), Vector2(1035, 483), Vector2(1031, 470), Vector2(1040, 430), Vector2(1044, 378), Vector2(1035, 368),
			Vector2(1029, 326),
		]},
		{"name": "Log", "sort": [Vector2(1403, 428), Vector2(1460, 428), Vector2(1520, 443), Vector2(1568, 470)], "outline": [
			Vector2(1403, 418), Vector2(1430, 401), Vector2(1500, 422), Vector2(1532, 418), Vector2(1535, 430), Vector2(1568, 442),
			Vector2(1568, 470), Vector2(1550, 483), Vector2(1522, 475), Vector2(1526, 497), Vector2(1510, 494), Vector2(1495, 468),
			Vector2(1408, 442),
		]},
		{"name": "PostBackLeft", "outline": [Vector2(1042, 500), Vector2(1050, 497), Vector2(1057, 501), Vector2(1057, 532), Vector2(1042, 536)]},
		{"name": "PostFrontLeft", "outline": [Vector2(996, 535), Vector2(1005, 531), Vector2(1015, 535), Vector2(1016, 578), Vector2(996, 580)]},
		{"name": "PostFrontRight", "outline": [Vector2(1101, 565), Vector2(1111, 561), Vector2(1122, 565), Vector2(1123, 604), Vector2(1101, 606)]},
		{"name": "PostRight", "outline": [Vector2(1142, 540), Vector2(1150, 535), Vector2(1158, 540), Vector2(1157, 580), Vector2(1142, 582)]},
		{"name": "PostBackRight", "outline": [Vector2(1183, 500), Vector2(1192, 496), Vector2(1201, 500), Vector2(1200, 545), Vector2(1184, 545)]},
	]
	LOOKS = [
		{"id": "bench", "pos": Vector2(870, 362), "lines": ["A bench with a view of nothing in a hurry. I like it already."]},
		{"id": "willow", "pos": Vector2(1175, 402), "lines": ["Somebody carved two letters here. The bark has grown over all but the edges."]},
		{"id": "boat", "pos": Vector2(1100, 575), "lines": ["Dry inside, and the knot is fresh. Somebody still takes her out."]},
		{"id": "log", "pos": Vector2(1470, 512), "lines": ["Empty right through. Charlie would never come out again."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "riverbank"
	SCENE_ID = "riverbank"
