extends "res://scripts/coast_scene.gd"
## The Old Mill, seen from above, over the stepping stones from the Riverbank: the yard in front of the mill and its wheel. The door is shut.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/old_mill.png"
	COLLISION_DATA = "res://data/old_mill_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(130)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(95, 520)
	SPAWN_FROM_MAP = Vector2(95, 520)
	SPAWNS = {
		"from_riverbank": Vector2(95, 520),
	}
	GATE_RECT = Rect2(0, 0, 0, 0) # not on the town map: the way in is from the scene beside it
	EXITS = [
		{"rect": Rect2(-20, 420, 44, 100), "scene": "res://scenes/Riverbank.tscn", "spawn": "from_mill"},
	]
	TALL = [
		{"name": "Cart", "sort": 480.0, "outline": [
			Vector2(210, 378), Vector2(285, 358), Vector2(382, 400), Vector2(380, 440), Vector2(432, 484), Vector2(430, 494),
			Vector2(395, 518), Vector2(385, 514), Vector2(330, 480), Vector2(298, 478), Vector2(290, 500), Vector2(265, 514),
			Vector2(235, 506), Vector2(215, 470),
		]},
		{"name": "Bench", "sort": [Vector2(830, 690), Vector2(1034, 655)], "outline": [
			Vector2(868, 622), Vector2(1028, 585), Vector2(1034, 600), Vector2(1026, 690), Vector2(1012, 690), Vector2(1008, 668),
			Vector2(885, 695), Vector2(885, 728), Vector2(872, 728), Vector2(868, 700), Vector2(835, 708), Vector2(830, 690),
			Vector2(835, 650), Vector2(870, 645),
		]},
		{"name": "Lamp", "outline": [
			Vector2(1088, 434), Vector2(1120, 465), Vector2(1108, 515), Vector2(1100, 530), Vector2(1102, 640), Vector2(1112, 672),
			Vector2(1126, 684), Vector2(1122, 698), Vector2(1052, 698), Vector2(1050, 684), Vector2(1066, 672), Vector2(1076, 640),
			Vector2(1080, 530), Vector2(1068, 515), Vector2(1058, 465),
		]},
	]
	LOOKS = [
		{"id": "door", "pos": Vector2(874, 428), "lines": ["Locked. Somebody has oiled the hinges all the same."]},
		{"id": "millstone", "pos": Vector2(590, 445), "lines": ["Worn smooth down one side. That is a great deal of bread."]},
		{"id": "cart", "pos": Vector2(300, 535), "lines": ["One wheel is newer than the other. It must pull to the left."]},
		{"id": "wheel", "pos": Vector2(1150, 480), "lines": ["Still turning, with nothing to grind. It sounds quite happy about it."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "old_mill"
	SCENE_ID = "old_mill"
