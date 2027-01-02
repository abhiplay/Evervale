extends "res://scripts/coast_scene.gd"
## The Viewpoint, seen from above, entered from the town map's Viewpoint place: a clifftop lookout between the forest and the
## sea. The paved path at the left goes back to the map.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/viewpoint.png"
	COLLISION_DATA = "res://data/viewpoint_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(110)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(80, 675)
	SPAWN_FROM_MAP = Vector2(80, 675)
	SPAWNS = {
		"from_map": Vector2(80, 675),
		"from_trail": Vector2(590, 215),
	}
	EXITS = [
		{"rect": Rect2(545, 100, 90, 50), "scene": "res://scenes/MountainTrail.tscn", "spawn": "from_viewpoint"}, # up the dirt path, between the trees
	]
	GATE_RECT = Rect2(-20, 600, 44, 140)
	TALL = [
		{"name": "Mast", "sort": 345.0, "outline": [
			Vector2(445, 112), Vector2(463, 112), Vector2(468, 155), Vector2(522, 148), Vector2(526, 162), Vector2(528, 200),
			Vector2(512, 215), Vector2(498, 200), Vector2(470, 190), Vector2(475, 270), Vector2(480, 300), Vector2(530, 300),
			Vector2(542, 350), Vector2(502, 382), Vector2(475, 370), Vector2(450, 360), Vector2(424, 335), Vector2(425, 305),
			Vector2(448, 295), Vector2(448, 200), Vector2(425, 215), Vector2(425, 250), Vector2(410, 257), Vector2(396, 240),
			Vector2(391, 205), Vector2(440, 180),
		]},
		{"name": "Lamp", "outline": [
			Vector2(690, 397), Vector2(712, 420), Vector2(706, 458), Vector2(698, 500), Vector2(706, 548), Vector2(673, 548),
			Vector2(684, 500), Vector2(676, 458), Vector2(668, 420),
		]},
		{"name": "Bench", "sort": [Vector2(764, 302), Vector2(840, 281), Vector2(928, 264)], "outline": [
			Vector2(764, 243), Vector2(900, 207), Vector2(910, 210), Vector2(925, 290), Vector2(915, 297), Vector2(790, 332),
			Vector2(780, 330), Vector2(766, 300),
		]},
		{"name": "Telescope", "outline": [
			Vector2(1017, 342), Vector2(1122, 291), Vector2(1132, 305), Vector2(1080, 335), Vector2(1080, 375), Vector2(1090, 410),
			Vector2(1060, 427), Vector2(1030, 412), Vector2(1045, 370), Vector2(1050, 350), Vector2(1022, 358),
		]},
		{"name": "Wall", "outline": [
			Vector2(957, 573), Vector2(1060, 520), Vector2(1110, 450), Vector2(1142, 440), Vector2(1142, 500), Vector2(1100, 570),
			Vector2(1030, 605), Vector2(965, 628),
		]},
	]
	HAS_DOOR = false
	MAP_PLACE = "viewpoint"
	SCENE_ID = "viewpoint"
