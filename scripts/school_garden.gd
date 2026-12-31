extends "res://scripts/coast_scene.gd"
## The School Garden, seen from above, over the lawn from the college courtyard: four beds round a lily pond, and the greenhouse. Both ways out go back to the college.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/school_garden.png"
	COLLISION_DATA = "res://data/school_garden_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(130)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(165, 520)
	SPAWN_FROM_MAP = Vector2(165, 520)
	SPAWNS = {
		"from_college": Vector2(165, 520),
	}
	GATE_RECT = Rect2(0, 0, 0, 0) # not on the town map: the way in is from the scene beside it
	EXITS = [
		{"rect": Rect2(-20, 470, 44, 100), "scene": "res://scenes/College.tscn", "spawn": "from_garden"},
		{"rect": Rect2(720, 880, 160, 40), "scene": "res://scenes/College.tscn", "spawn": "from_garden"},
	]
	TALL = [
		{"name": "Lamp", "outline": [
			Vector2(242, 268), Vector2(268, 300), Vector2(260, 340), Vector2(248, 350), Vector2(250, 430), Vector2(262, 465),
			Vector2(270, 484), Vector2(218, 486), Vector2(224, 465), Vector2(234, 430), Vector2(237, 350), Vector2(225, 340),
			Vector2(216, 300),
		]},
		{"name": "Bench", "sort": [Vector2(150, 665), Vector2(300, 612)], "outline": [
			Vector2(150, 605), Vector2(240, 552), Vector2(262, 565), Vector2(262, 588), Vector2(290, 585), Vector2(300, 605),
			Vector2(298, 650), Vector2(288, 650), Vector2(205, 675), Vector2(204, 698), Vector2(192, 698), Vector2(186, 668),
			Vector2(162, 660),
		]},
		{"name": "GateNear", "sort": 560.0, "outline": [
			Vector2(50, 465), Vector2(100, 465), Vector2(102, 500), Vector2(108, 520), Vector2(104, 560), Vector2(95, 640),
			Vector2(0, 640), Vector2(0, 590), Vector2(30, 550), Vector2(45, 500),
		]},
	]
	LOOKS = [
		{"id": "greenhouse", "pos": Vector2(800, 350), "lines": ["Warm glass, and that smell of tomatoes with no tomatoes in sight."]},
		{"id": "pond", "pos": Vector2(800, 604), "lines": ["A frog, or a very convincing leaf."]},
		{"id": "cabbages", "pos": Vector2(480, 486), "lines": ["Every row has a name on a stick. This one is Gerald."]},
		{"id": "hive", "pos": Vector2(1345, 585), "lines": ["I will say good evening from here, thank you."]},
		{"id": "pears", "pos": Vector2(1220, 315), "lines": ["Trained flat against the wall like a drawing of a tree."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "school_garden"
	SCENE_ID = "school_garden"
