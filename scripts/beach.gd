extends "res://scripts/coast_scene.gd"
## The beach, seen from above, entered from the town map's Beach place. The paved path at the bottom goes back to the map; the
## sandy track at the right runs on to the lighthouse cove.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/beach.png"
	COLLISION_DATA = "res://data/beach_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(100)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(521, 850)
	SPAWN_FROM_MAP = Vector2(521, 850)
	SPAWNS = {
		"from_map": Vector2(521, 850),
		"from_lighthouse": Vector2(1525, 787),
	}
	GATE_RECT = Rect2(455, 880, 135, 40)
	EXITS = [
		{"rect": Rect2(1576, 735, 44, 105), "scene": "res://scenes/LighthouseFront.tscn", "spawn": "from_beach"},
	]
	TALL = [
		{"name": "Pavilion", "outline": [
			Vector2(360, 210), Vector2(552, 210), Vector2(552, 290), Vector2(556, 375), Vector2(543, 380), Vector2(543, 445),
			Vector2(370, 445), Vector2(370, 380), Vector2(348, 378), Vector2(356, 290),
		]},
	]
	HAS_DOOR = false
	MAP_PLACE = "beach"
	SCENE_ID = "beach"
