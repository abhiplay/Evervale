extends "res://tests/playtest_lib.gd"
## Windowed QA driver: the Town Square with Elder Ashby and Rose in place, then talking to each with the portrait up.
## Usage: Godot --path . -s res://tests/playtest_npc_art.gd -- <output dir>.  Ends its own process.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else OUT
	if not out.ends_with("/"):
		out += "/"
	prefix = "npcart"
	await boot()
	settled_post_shed()
	save.state.pending_spawn = "from_map"
	await go_scene("res://scenes/TownSquare.tscn")
	await wait(1.0)
	_save(out, "square")
	var square = cur()
	for id in ["elder_ashby", "rose_west"]:
		var it := {}
		for i in square.interactables:
			if i.get("id", "") == id:
				it = i
		if it.is_empty():
			say("NO ITEM " + id)
			continue
		await click_walk(it.pos)
		await wait(0.5)
		_save(out, "near_" + id)
		if not dialogue_open():
			tap(KEY_E)
			await wait(0.6)
		await wait(1.6)
		_save(out, "talk_" + id)
		await read_dialogue(30.0, false, 0.4)
		await wait(0.8)
	finish()


func _save(out: String, label: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	root.get_texture().get_image().save_png(out + label + ".png")
	say("SHOT " + out + label + ".png")
