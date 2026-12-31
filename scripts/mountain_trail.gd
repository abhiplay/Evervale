extends "res://scripts/coast_scene.gd"
## The Mountain Trail, seen from above, through the trees from the Viewpoint: the waterfall and its pool, the stone steps, and the ledge with the bench.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/mountain_trail.png"
	COLLISION_DATA = "res://data/mountain_trail_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(130)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(640, 845)
	SPAWN_FROM_MAP = Vector2(640, 845)
	SPAWNS = {
		"from_viewpoint": Vector2(640, 845),
	}
	GATE_RECT = Rect2(0, 0, 0, 0) # not on the town map: the way in is from the scene beside it
	EXITS = [
		{"rect": Rect2(540, 880, 190, 40), "scene": "res://scenes/Viewpoint.tscn", "spawn": "from_trail"},
	]
	TALL = [
		{"name": "LanternPost", "sort": 630.0, "outline": [
			Vector2(482, 408), Vector2(496, 412), Vector2(550, 425), Vector2(552, 450), Vector2(562, 485), Vector2(540, 518),
			Vector2(518, 500), Vector2(525, 455), Vector2(497, 470), Vector2(500, 600), Vector2(525, 625), Vector2(525, 655),
			Vector2(480, 666), Vector2(430, 655), Vector2(428, 625), Vector2(466, 600), Vector2(470, 465), Vector2(456, 460),
			Vector2(470, 412),
		]},
		{"name": "Log", "sort": [Vector2(178, 598), Vector2(430, 500)], "outline": [
			Vector2(178, 590), Vector2(250, 550), Vector2(290, 500), Vector2(390, 478), Vector2(412, 492), Vector2(430, 515),
			Vector2(400, 570), Vector2(340, 608), Vector2(230, 622), Vector2(185, 622),
		]},
		{"name": "Rock", "sort": 620.0, "outline": [
			Vector2(875, 620), Vector2(915, 600), Vector2(945, 580), Vector2(1000, 578), Vector2(1050, 610), Vector2(1050, 640),
			Vector2(1000, 652), Vector2(915, 645), Vector2(880, 635),
		]},
		{"name": "Fence", "sort": [Vector2(1168, 466), Vector2(1240, 402), Vector2(1337, 330), Vector2(1430, 285), Vector2(1506, 225)], "outline": [
			Vector2(1168, 380), Vector2(1194, 380), Vector2(1225, 345), Vector2(1228, 316), Vector2(1250, 318), Vector2(1250, 335),
			Vector2(1325, 280), Vector2(1325, 250), Vector2(1348, 250), Vector2(1350, 275), Vector2(1420, 232), Vector2(1420, 204),
			Vector2(1440, 205), Vector2(1442, 222), Vector2(1490, 178), Vector2(1488, 142), Vector2(1506, 142), Vector2(1506, 225),
			Vector2(1492, 225), Vector2(1490, 205), Vector2(1440, 255), Vector2(1440, 285), Vector2(1420, 285), Vector2(1420, 260),
			Vector2(1348, 300), Vector2(1348, 330), Vector2(1326, 330), Vector2(1326, 305), Vector2(1248, 362), Vector2(1248, 402),
			Vector2(1228, 402), Vector2(1228, 375), Vector2(1194, 405), Vector2(1194, 466), Vector2(1170, 466),
		]},
	]
	LOOKS = [
		{"id": "waterfall", "pos": Vector2(430, 425), "lines": ["Cold enough to ache, and as clear as glass."]},
		{"id": "lantern", "pos": Vector2(540, 650), "lines": ["Somebody keeps this filled. It is a long way to carry oil."]},
		{"id": "bench", "pos": Vector2(1245, 192), "lines": ["The whole valley from here. Home is one of the small roofs."]},
		{"id": "cairn", "pos": Vector2(1392, 180), "lines": ["One stone from everyone who came up. I will add mine."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "mountain_trail"
	SCENE_ID = "mountain_trail"
