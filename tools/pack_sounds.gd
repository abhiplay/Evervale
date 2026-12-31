extends SceneTree
## Packs the WAVs of tools/cut_sounds.mjs into assets/audio/world/*.res (about a fifth of the size); those called loop_* go round.
## Run: Godot --headless --path . -s res://tools/pack_sounds.gd -- <folder>

const OUT := "res://assets/audio/world/"


func _initialize() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var total := 0
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != "wav":
			continue
		var frames := AudioStreamWAV.load_from_file(folder.path_join(file), {"compress/mode": 0}).data.size() / 2 # 16 bit, mono
		var sound := AudioStreamWAV.load_from_file(folder.path_join(file), {"compress/mode": 2}) # 2 is Quite OK Audio
		if file.begins_with("loop_"):
			sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sound.loop_begin = 0
			sound.loop_end = frames
		var path := OUT + file.get_basename() + ".res"
		var error := ResourceSaver.save(sound, path)
		total += FileAccess.get_file_as_bytes(path).size()
		print("%s  %.2f s  %s" % [path, sound.get_length(), error_string(error)])
	print("%d KB in all" % (total / 1024))
	quit()
