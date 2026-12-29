extends "res://scripts/coast_scene.gd"
## North-west block of the lake: the old oak and the water lilies (see lake.gd).


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/lake_nw.png"
	COLLISION_DATA = "res://data/lake_nw_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(100)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(1525, 136)
	SPAWN_FROM_MAP = Vector2(1525, 136)
	SPAWNS = {
		"from_ne": Vector2(1525, 136),
		"from_sw": Vector2(172, 835),
	}
	GATE_RECT = Rect2(0, 0, 0, 0) # no way to the map from here
	EXITS = [
		{"rect": Rect2(1576, 60, 44, 170), "scene": "res://scenes/Lake.tscn", "spawn": "from_nw"},
		{"rect": Rect2(60, 876, 200, 44), "scene": "res://scenes/LakeSW.tscn", "spawn": "from_nw"},
	]
	TALL = [
		{"name": "Oak", "outline": [
			Vector2(215, 97), Vector2(340, 100), Vector2(400, 140), Vector2(470, 180), Vector2(500, 205), Vector2(498, 250),
			Vector2(528, 320), Vector2(500, 370), Vector2(470, 395), Vector2(420, 395), Vector2(385, 375), Vector2(330, 420),
			Vector2(335, 460), Vector2(360, 485), Vector2(330, 520), Vector2(290, 505), Vector2(250, 505), Vector2(200, 515),
			Vector2(165, 475), Vector2(230, 440), Vector2(245, 400), Vector2(200, 380), Vector2(165, 418), Vector2(95, 400),
			Vector2(90, 350), Vector2(45, 330), Vector2(40, 290), Vector2(70, 240), Vector2(100, 180), Vector2(150, 130),
		]},
	]
	HAS_DOOR = false
	MAP_PLACE = "lake"
	SCENE_ID = "lake_nw"
