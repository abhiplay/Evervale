extends "res://scripts/coast_scene.gd"
## The Evervale Emporium, the general store on the right of the Town Square. The door at the front goes back out to the square.
## George Miller stands behind his counter (data/people.json); he is spoken to across it.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/emporium_interior.png"
	COLLISION_DATA = "res://data/emporium_collision.json"
	IMAGE_SIZE = Vector2(1671, 941)
	PLAYER_SCALE = PlayerCharacter.WHOLE_PICTURE # as in the other shops
	INTERACT_RADIUS = 100.0 # the counter is between Oliver and George
	SPAWN_DEFAULT = Vector2(835, 740)
	SPAWNS = {
		"from_town": Vector2(835, 740),
	}
	GATE_RECT = Rect2(0, 0, 0, 0)
	EXITS = [
		{"rect": Rect2(735, 800, 200, 80), "scene": "res://scenes/TownSquare.tscn", "spawn": "from_emporium"},
	]
	TALL = [
		{"name": "Counter", "sort": 305.0, "outline": [
			Vector2(1123, 269), Vector2(1180, 268), Vector2(1181, 246), Vector2(1196, 226), Vector2(1222, 225), Vector2(1232, 238),
			Vector2(1243, 250), Vector2(1240, 269), Vector2(1330, 269), Vector2(1334, 228), Vector2(1348, 228), Vector2(1350, 269),
			Vector2(1396, 269), Vector2(1397, 250), Vector2(1409, 238), Vector2(1423, 238), Vector2(1434, 252), Vector2(1434, 269),
			Vector2(1450, 269), Vector2(1450, 312), Vector2(1446, 372), Vector2(1126, 372), Vector2(1125, 312),
		]},
		{"name": "VegetableStand", "sort": 578.0, "outline": [
			Vector2(272, 452), Vector2(410, 409), Vector2(420, 406), Vector2(430, 415), Vector2(451, 477), Vector2(474, 550),
			Vector2(496, 611), Vector2(497, 635), Vector2(358, 685), Vector2(348, 678), Vector2(286, 616), Vector2(273, 610),
		]},
		{"name": "HoneyTable", "sort": 531.0, "outline": [
			Vector2(735, 453), Vector2(755, 452), Vector2(785, 425), Vector2(805, 420), Vector2(820, 388), Vector2(850, 388),
			Vector2(858, 418), Vector2(886, 421), Vector2(890, 451), Vector2(936, 453), Vector2(936, 543), Vector2(931, 546),
			Vector2(929, 595), Vector2(918, 595), Vector2(914, 565), Vector2(757, 565), Vector2(753, 595), Vector2(742, 595),
			Vector2(740, 546), Vector2(735, 543),
		]},
		{"name": "BarrelsAndSacks", "sort": 540.0, "outline": [
			Vector2(1231, 611), Vector2(1243, 540), Vector2(1262, 526), Vector2(1287, 522), Vector2(1286, 490), Vector2(1296, 440),
			Vector2(1312, 430), Vector2(1332, 427), Vector2(1354, 430), Vector2(1370, 441), Vector2(1377, 480), Vector2(1400, 480),
			Vector2(1425, 488), Vector2(1432, 502), Vector2(1437, 540), Vector2(1434, 580), Vector2(1424, 611), Vector2(1410, 617),
			Vector2(1392, 617), Vector2(1397, 657), Vector2(1360, 662), Vector2(1316, 660), Vector2(1312, 645), Vector2(1273, 639),
			Vector2(1276, 618),
		]},
	]
	LOOKS = [
		{"id": "stove", "pos": Vector2(300, 365), "lines": ["Everyone in town has sat in that chair at least once. You can tell by the shine on it."]},
		{"id": "jars", "pos": Vector2(480, 312), "lines": ["Barley, lentils, dried peas. Every label in the same careful hand."]},
		{"id": "bread", "pos": Vector2(800, 312), "lines": ["Still warm. I know a certain café that must bake before sunrise."]},
		{"id": "honey", "pos": Vector2(835, 625), "lines": ["Honey from the hill, jam from the lane. The top jar is there on a dare, I think."]},
		{"id": "stand", "pos": Vector2(530, 590), "lines": ["Samuel's cabbages. He has polished them."]},
		{"id": "lanterns", "pos": Vector2(210, 480), "lines": ["Lanterns, rope and good wool blankets. Half a camping trip on one shelf."]},
		{"id": "parcels", "pos": Vector2(1470, 520), "lines": ["Parcels waiting to be fetched. One of them has been waiting a good while, by the dust."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "town_square"
	SCENE_ID = "emporium"
