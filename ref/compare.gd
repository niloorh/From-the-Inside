extends SceneTree


func _initialize():
	var board = load("res://board.gd")
	var data = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var checks = 0
	for trial in data:
		var b = board.new(int(trial[0]))
		for step in trial[1]:
			for i in b.edges.size():
				if b.edges[i].owner:
					continue
				if b.value(i) != int(step[1][i]):
					push_error("Move scores differ in " + str(b.moves))
					quit(1)
					return
				checks += 1
			b.play(int(step[0]))
	print(checks, " GDScript candidate scores matched the Python reference.")
	quit()
