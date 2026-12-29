extends SceneTree
## Packs the pieces that tools/compose_music.mjs wrote (WAV) into small looping sounds in assets/audio/music/ (about a fifth of the size).
## Run: Godot --headless --path . -s res://tools/pack_music.gd -- <folder>

const OUT := "res://assets/audio/music/"


func _initialize() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != "wav":
			continue
		var frames := AudioStreamWAV.load_from_file(folder.path_join(file), {"compress/mode": 0}).data.size() / 4 # 16 bit, stereo
		var piece := AudioStreamWAV.load_from_file(folder.path_join(file), {"compress/mode": 2}) # 2 is Quite OK Audio
		piece.loop_mode = AudioStreamWAV.LOOP_FORWARD
		piece.loop_begin = 0
		piece.loop_end = frames
		var path := OUT + file.get_basename() + ".res"
		var error := ResourceSaver.save(piece, path)
		print("%s  %.1f s  loop %d to %d  %d KB  %s" % [path, piece.get_length(), piece.loop_begin, piece.loop_end, FileAccess.get_file_as_bytes(path).size() / 1024, error_string(error)])
	quit()
