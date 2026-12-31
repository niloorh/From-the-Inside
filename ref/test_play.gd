extends SceneTree
var g
var count = 0


func _initialize():
	call_deferred("run")


func check(value, label):
	if not value:
		push_error("FAILED: " + label)
		quit(1)
	count += 1


func key(k):
	var e = InputEventKey.new()
	e.keycode = k
	e.pressed = true
	g._input(e)


func click(p):
	var e = InputEventMouseButton.new()
	e.position = p
	e.pressed = true
	e.button_index = MOUSE_BUTTON_LEFT
	g._input(e)


func check_passage(index):
	check(g.passage == index, "passage %d starts" % index)
	check(g.LENGTHS[index + 1] > g.LENGTHS[index], "vine extends")
	g.tick(.55)
	check(g.music.volume_db < -9, "duck music")
	g.tick(2.94)
	check(g.passage == index and g.veil(g.elapsed) == 1.0, "solid black behind words")
	check(g.dew.stream != null, "chime")
	await RenderingServer.frame_post_draw
	check(g.controls.is_empty(), "no controls during scene")
	for row in g.PASSAGES[index]:
		for line in row.replace("wall, ", "wall,\n").split("\n"):
			check(g.note.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x < 1460, "text bounds")
	g.tick(g.DURATION[index] - g.elapsed - .41)
	check(g.veil(g.elapsed) > 0.0 and g.veil(g.elapsed) < 1.0, "end fade")
	g.tick(.52)
	check(g.passage == -1 and g.music.volume_db == -9, "restore volume and controls")


func run():
	if DisplayServer.get_name() == "headless":
		push_error("Run the UI tests with a display. Use --audio-driver Dummy without --headless.")
		quit(1)
		return
	seed(239)
	g = load("res://garden.tscn").instantiate()
	g.save_file = "user://test_session_%s.cfg" % OS.get_process_id()
	root.add_child(g)
	g.set_process(false)
	await process_frame
	await process_frame
	print("Ready, dimensions ", root.size)
	for ctrl in g.controls:
		check(ctrl.id in ["begin", "help", "exit", "new", "watch", "sound"], "title actions")
	click(Vector2(800, 670))
	await check_passage(0)
	check(g.page == "story", "begin")
	key(KEY_ENTER)
	check(g.page == "play" and g.b.n == 3, "story")
	click(g.b.edges[0].mid)
	check(g.b.moves == [0], "click")
	key(KEY_ESCAPE)
	g.tick(3)
	check(g.b.moves == [0] and g.dialog == "menu", "pause")
	g.command("gentle")
	key(KEY_ESCAPE)
	g.tick(2)
	check(g.b.moves.size() == 2, "opponent")
	key(KEY_U)
	check(not g.b.moves and g.b.turn == 1, "undo")
	key(KEY_H)
	key(KEY_ENTER)
	check(g.b.moves.size() == 1, "hint")
	g.command("title")
	g.route = []
	g.save_level = -1
	g.read_save()
	g.command("begin")
	check(g.b.moves.size() == 1 and g.page == "play", "save and restore")
	for l in 3:
		check(g.level == l, "progress")
		for tries in 25:
			for move in 50:
				if g.b.turn == 1:
					key(KEY_H)
					click(g.b.edges[g.tip].mid)
				elif g.b.turn == 2:
					g.tick(1.1)
				else:
					break
			check(g.b.turn == 0 and g.b.score[1] + g.b.score[2] == g.b.cells.size(), "total")
			g.tick(2)
			if g.b.score[1] > g.b.score[2]:
				break
			check(g.dialog == "result", "retry")
			key(KEY_ENTER)
		print("Level ", l + 1, " score ", g.b.score)
		if l < 2:
			await check_passage(2 * l + 1)
			check(g.dialog == "result", "win")
			key(KEY_ENTER)
			await check_passage(2 * l + 2)
			check(g.page == "story", "new story")
			key(KEY_ENTER)
		else:
			check(g.page == "ending" and g.shards.size() == 128, "full finale")
			g.tick(8.5)
			await check_passage(5)
			await RenderingServer.frame_post_draw
			var back = 0
			for action in g.controls:
				check(action.id in ["sound", "title"], "no replay button at final scene")
				if action.id == "title":
					back += 1
			check(back == 1, "one return control")
			click(Vector2(800, 803))
			check(g.page == "home", "back to title")
			g.command("watch")
			check(g.page == "ending" and g.b.turn == 0, "replay")
			g.tick(9)
			g.tick(2)
			click(Vector2(800, 430))
			g.tick(1)
			check(g.passage == -1, "click skips")
			key(KEY_ENTER)
			check(g.page == "home", "return")
	g.command("begin")
	key(KEY_M)
	key(KEY_SPACE)
	g.tick(2)
	check(g.page == "story" and g.passage == -1 and not g.sound, "muted early skip")
	key(KEY_M)
	g.command("start")
	for trial in 4:
		g.command("sound")
		g.tick(.3)
	for n in range(3, 6):
		var grid = load("res://board.gd")
		for run_id in 500:
			var b = grid.new(n)
			while b.turn:
				var move = b.choose(.4)
				var old = b.turn
				var old_moves = b.moves.duplicate()
				var v = b.value(move)
				var result = b.play(move)
				check(result.taken.size() == maxi(0, v), "side count")
				check(b.play(move) == null, "already taken")
				if b.turn:
					check(b.turn == (3 - old if v <= 0 else old), "bonus turn")
				if old == 1:
					b.undo()
					check(b.moves == old_moves and b.turn == 1, "revert")
					b.play(move)
			check(b.score[1] + b.score[2] == (n - 1) * (n - 1), "full board")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_file))
	print("Completed checks ", count)
	g.command("exit")
