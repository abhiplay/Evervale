extends SceneTree
## The title card of a chapter (scripts/ui/chapter_card.gd): once for each chapter, in a quiet moment of a scene, and never over a talk, the opening or the title.
## Run: Godot --headless --path . -s res://tests/chapter_card_test.gd

var failures := 0
var save


func check(good: bool, what: String) -> void:
	print(("  ok   " if good else "  FAIL ") + what)
	if not good:
		failures += 1


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://chapter_card_test.json"
	save.state = save.new_game_state()
	var card = root.get_node("/root/Hud").find_child("ChapterCard", true, false)
	check(card != null and card.due() == 0 and card.mouse_filter == Control.MOUSE_FILTER_IGNORE, "nothing before the opening is over, and it takes no clicks")
	save.state.world_state["opening_stage"] = "done"
	check(card.due() == 1, "the first chapter is due then")
	var town = load("res://scenes/TownSquare.tscn").instantiate()
	root.add_child(town)
	current_scene = town
	town.scripted = true
	await create_timer(1.6).timeout
	check(not card.showing, "it waits while something is scripted")
	town.scripted = false
	town.scene_dialogue.say("Oliver", ["Well."])
	await create_timer(1.6).timeout
	check(not card.showing, "and while somebody talks")
	town.scene_dialogue.advance()
	await create_timer(1.8).timeout
	check(card.showing and card.visible and card.modulate.a > 0.5 and card._number.text == "Chapter One" and card._title.text == "The Arrival", "then it comes (%s, %s)" % [card._number.text, card._title.text])
	check(not town.scripted and card.size.x >= 900, "nobody is stopped by it")
	await create_timer(5.5).timeout
	check(not card.showing and not card.visible and card.due() == 0, "it goes, and does not come again")
	save.state["current_chapter"] = 4
	await create_timer(2.2).timeout
	check(card._number.text == "Chapter Four" and card._title.text == "Across the River", "the next chapter has its own")
	for chapter in range(1, 7):
		check(JSON.parse_string(FileAccess.get_file_as_string("res://data/hud.json")).chapters.get(str(chapter), "") != "", "chapter %d has a name" % chapter)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://chapter_card_test.json"))
	print("chapter_card_test: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(mini(failures, 1))
