extends "res://interludes.gd"

const roman = ["I", "II", "III"]
const names = ["The First Crack", "A Little Higher", "The Last Wall"]
const goals = [
	"Choose a gap between two neighbouring dots.\nClose the fourth side to open a brick and grow again.",
	"One line can open two bricks at once. Look for a shared edge.",
	"Open a path through the last wall. Watch what grows through the cracks."
]
var save_file = "user://garden.cfg"
var page = "home"
var dialog = ""
var mouse = Vector2(-500, -500)
var gentler = false
var sound = true
var save_level = -1
var route = []
var completed = []
var music = AudioStreamPlayer.new()
var effect = AudioStreamPlayer.new()
var noises = []
var instruction_return = ""
var testing = false
var numerals = FontVariation.new()
var save_error = false


func _ready():
	Engine.max_fps = 60
	get_tree().auto_accept_quit = false
	load_art()
	set_type()
	numerals.base_font = interface_font
	numerals.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 665.0}
	DisplayServer.window_set_min_size(Vector2i(800, 450))
	add_child(music)
	music.stream = load("res://assets/garden.mp3")
	music.stream.loop = true
	music.volume_db = -9
	add_child(effect)
	add_child(dew)
	dew.stream = load("res://assets/dew.wav")
	for mode in 3:
		noises.append(noise(mode))
	testing = OS.get_cmdline_user_args().has("automated-test") and OS.has_feature("editor")
	if not testing:
		read_save()
	if sound:
		music.play()
	queue_redraw()


func noise(mode):
	# Short filtered-noise leaf, stone and crumbling effects. No samples.
	var stream = AudioStreamWAV.new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 158
	var data = PackedByteArray()
	var samples = int(22050 * [.28, .2, 2.13][mode])
	data.resize(samples * 2)
	var low = 0.0
	for i in samples:
		var t = i / float(samples)
		var n = rng.randf_range(-1, 1)
		low = lerpf(low, n, [.58, .23, .084][mode])
		var strength = .06 * sin(PI * t) * pow(1 - t, 2)
		if mode == 1:
			strength = .56 * pow(1 - t, 8)
		if mode == 2:
			strength = .19 * sin(PI * t)
			for j in [.0, .14, .22, .3, .37, .41, .49, .55, .57]:
				if t > j:
					strength += .48 * exp(-(t - j) * 44)
		data.encode_s16(2 * i, int(clampf(low * strength, -1, 1) * 32766))
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = data
	return stream


func play_fx(k):
	if sound:
		effect.stream = noises[k]
		effect.play()


func read_save():
	var c = ConfigFile.new()
	if c.load(save_file) != OK:
		return
	gentler = c.get_value("garden", "gentle", false) == true
	sound = c.get_value("garden", "sound", true) == true
	var idx = c.get_value("garden", "level", -1)
	var ids = c.get_value("garden", "moves", [])
	var end = c.get_value("garden", "end", [])
	var test = validate(2, end)
	if test and not test.turn and test.score[1] > test.score[2]:
		completed = end
	if validate(idx, ids):
		save_level = idx
		route = ids


func validate(idx, ids):
	if idx not in [0, 1, 2] or not ids is Array:
		return null
	var test = Board.new(3 + idx)
	for i in ids:
		if not i is int or not test.play(i):
			return null
	return test


func store():
	if testing:
		return
	var c = ConfigFile.new()
	for pair in [
		["level", save_level], ["moves", route], ["end", completed], ["sound", sound], ["gentle", gentler]
	]:
		c.set_value("garden", pair[0], pair[1])
	save_error = c.save(save_file) != OK


func go(next):
	page = next
	if next == "ending":
		last_note_seen = false
	dialog = ""

	controls.clear()
	tip = -1
	over = -1
	cycle = 0
	queue_redraw()


func intro(idx):
	begin_note(idx * 2)


func reveal_chapter(idx):
	level = idx
	save_level = level
	route = []
	store()
	go("story")


func start_game(ids = []):
	b = validate(level, ids)
	if not b:
		b = Board.new(3 + level)
	last = {}
	since = 0
	go("play")
	progress()


func progress():
	route = b.moves.duplicate()
	save_level = level
	store()


func open_end():
	completed = b.moves.duplicate()
	save_level = -1
	route = []
	store()
	fracture()
	play_fx(2)
	go("ending")


func play(i):
	var response = b.play(i)
	if not response:
		return
	last = response
	tip = -1
	over = -1
	since = 0
	play_fx(last.player - 1)
	progress()


func undo():
	if not b or not b.moves:
		return
	b.undo()
	last = {}
	since = 0
	tip = -1
	over = -1
	dialog = ""
	progress()


func _process(dt):
	tick(minf(dt, .10))


# Change pages at full black. This keeps mouse targets inert during the fade.
func advance_note(dt):
	var before = elapsed
	elapsed += dt
	if before < CUE_START and elapsed >= CUE_START and sound and skip_at < 0:
		dew.pitch_scale = dew_pitch()
		dew.volume_db = 0
		dew.play()
	if before < VEIL_IN and elapsed >= VEIL_IN:
		if passage % 2 == 0:
			reveal_chapter(passage >> 1)
		elif passage < 5:
			dialog = "result"
		else:
			last_note_seen = true
	music.volume_db = -9.0 - 13.0 * veil(elapsed)
	if skip_at >= 0:
		dew.volume_db = -55.0 * ramp(elapsed, skip_at, .36)
	if elapsed >= note_duration():
		music.volume_db = -9
		dew.stop()
		passage = -1
	queue_redraw()


func tick(dt):
	now += dt
	if passage >= 0:
		advance_note(dt)
		return
	if not dialog:
		cycle += dt
		since += dt
		if page == "ending" and cycle >= 8.4 and not last_note_seen:
			begin_note(5)
		if page == "play":
			if b.turn == 2 and since > (.98 if last and last.taken else .71):
				play(b.choose(.45 if gentler else [.30, .12, 0][level]))
			elif b.turn == 0 and since > 1.23:
				if b.score[1] > b.score[2]:
					if level == 2:
						open_end()
					else:
						begin_note(level * 2 + 1)
				else:
					dialog = "result"
	if page == "play" and not dialog and b.turn == 1:
		over = b.locate(mouse)
	else:
		over = -1
	queue_redraw()


func _draw():
	controls.clear()
	if passage >= 0 and veil(elapsed) >= 1.0:
		draw_note()
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return
	backdrop(page)
	match page:
		"home":
			home_screen()
		"story":
			chapter_screen()
		"play":
			play_screen()
		"ending":
			ending()
			if last_note_seen:
				action("Back to title", "title", 800, 803, 220)
	if page != "play":
		icon_button("on" if sound else "off", "sound", 1514, 61)
	if dialog:
		controls.clear()
		panel()
	if save_error:
		textline("Progress could not be saved", 800, 877, 16, body, amber)
	if passage >= 0:
		controls.clear()
		draw_note()
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return
	var hot = over >= 0 and not dialog
	for item in controls:
		if item.rect.has_point(mouse):
			hot = true
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hot else Input.CURSOR_ARROW)


func hotzone(id, x, y, w, h):
	var zone = Rect2(x - w / 2.0, y - h / 2.0, w, h)
	controls.append({"id": id, "rect": zone})
	return zone.has_point(mouse)


func box(x, y, w, h, bg, border, radius, width = 1):
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(radius)
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	draw_style_box(style, Rect2(x - w * .5, y - h * .5, w, h))


func action(label, id, x, y, w = 270, primary = false):
	var selected = hotzone(id, x, y, w, 62 if primary else 53)
	if primary:
		if selected:
			halo(Vector2(x, y), 182, Color(honey, .27))
		box(x, y, w + 5, 67, Color("281932"), Color("ebd9ad"), 23)
		box(x, y, w, 62, cream if selected else Color("ffe0a9"), cream, 21)
		textline(label, x - 17, y, 20, body, ink, false)
		sprite("arrow", Vector2(x + w * .5 - 38, y), Vector2.ONE * 23, ink)
	else:
		textline(label, x, y, 21, body, honey if selected else cream)
		if selected:
			draw_line(Vector2(x - w * .34, y + 21), Vector2(x + w * .34, y + 21), honey, 1.6, true)


func icon_button(key, id, x, y, available = true):
	var selected = available and hotzone(id, x, y, 56, 56)
	var p = Vector2(x, y)
	draw_circle(p, 25, Color("553b63") if selected else Color("161126cc"), true, -1, true)
	draw_arc(p, 25, 0, TAU, 60, Color(honey, .68 if available else .23), 1.3, true)
	sprite(key, p, Vector2.ONE * 24, Color(cream, 1 if available else .32))


func home_screen():
	sprite("emblem", Vector2(800, 230), Vector2(247, 118))
	textline("From the Inside", 800, 379, 148, title)
	textline("The wall grew taller. So did the ivy.", 800, 526, 32, body)
	action("Continue" if save_level != -1 else "Begin story", "begin", 800, 664, 238, true)
	if save_level != -1:
		action("New story", "new", 800, 742, 188)
	var buttons = [["How to play", "help"], ["Quit", "exit"]]
	if completed:
		buttons.insert(1, ["Watch ending", "watch"])
	for j in buttons.size():
		action(
			buttons[j][0],
			buttons[j][1],
			800 + (j - (buttons.size() - 1) * .5) * 198,
			817 if save_level != -1 else 772,
			190
		)


func need():
	return [3, 5, 9][level]


func chapter_screen():
	badge("Chapter " + roman[level] + " of III", 213)
	textline(names[level], 800, 320, 98, title)
	lines(goals[level], 462, 26, body, 37)
	textline(
		"Open %d of %d bricks to pass." % [need(), (level + 2) * (level + 2)], 800, 556, 23, body, honey
	)
	action("Grow the first vine" if level == 0 else "Keep climbing", "start", 800, 675, 292, true)
	action("How to play", "help", 800, 758)
	action("Back to title", "title", 150, 61, 200)


func medallion(who):
	var x = 367 if who == 1 else 1233
	var p = Vector2(x, 376)
	var col = mint if who == 1 else amber
	halo(Vector2(x, 465), 235, Color("100822cd"))
	if b.turn == who:
		halo(p, 92, Color(col, .5))
	draw_circle(p, 44, Color("19162eea"), true, -1, true)
	for r in [44, 51]:
		draw_arc(p, r, 0, TAU, 100, Color(col, 1 if r == 44 else .43), 1.6, true)
	sprite("ivy" if who == 1 else "stone", p, Vector2.ONE * 51, col)
	textline("You  ·  Ivy" if who == 1 else "The wall", x, 460, 23)
	textline(str(b.score[who]), x, 526, 67, numerals, col)


func play_screen():
	sprite("ivy", Vector2(71, 59), Vector2.ONE * 41, honey)
	textline("From the Inside", 213, 59, 37, title)
	if hotzone("menu", 178, 59, 274, 50):
		draw_line(Vector2(108, 83), Vector2(324, 83), honey)
	badge("Chapter " + roman[level] + " of III", 51)
	textline(names[level], 800, 96, 56, title)
	icon_button("on" if sound else "off", "sound", 1374, 59)
	icon_button("help", "help", 1444, 59)
	icon_button("pause", "menu", 1514, 59)
	medallion(1)
	medallion(2)
	board_view()
	icon_button("undo", "undo", 511, 814, not b.moves.is_empty())
	icon_button("hint", "hint", 1089, 814, b.turn == 1)
	var main = "Your turn"
	var goal = "Open %d more bricks" % (need() - b.score[1])
	if need() - b.score[1] == 1:
		goal = "Open one more brick"
	if not b.moves:
		goal = "Click a gap between two dots"
	elif b.score[1] >= need():
		goal = "You’ve won. Finish the last few edges."
	elif b.cells.size() - b.score[2] < need():
		goal = "Finish the board or undo a turn"
	if last and last.taken:
		main = "Grow again"
	var col = mint
	if tip != -1:
		col = honey
		main = "Press Enter to grow" if tip >= 0 else "Your turn"
		goal = "Take this brick" if b.value(tip) > 0 else "Follow the golden edge"
		if b.value(tip) == 2:
			goal = "Open two bricks at once"
	if b.turn == 2:
		col = amber
		main = "The wall builds again" if last and last.taken else "The wall’s turn"
	elif b.turn == 0:
		col = cream
		main = "The last move"
		goal = "%d opened · %d sealed" % [b.score[1], b.score[2]]
	textline(main, 800, 795, 40, title, col)
	textline(goal, 800, 840, 19)


func panel():
	draw_rect(Rect2(0, 0, 1600, 900), Color("08051bb0"))
	var success = dialog == "result" and b.score[1] > b.score[2]
	box(800, 450, 713, 512 if success else 664, Color("221b36"), Color("c6a37b"), 26)
	glint(Vector2(800, 243 if success else 169), 17)
	match dialog:
		"help":
			textline("How to play", 800, 229, 57, title)
			for x in [659, 868]:
				draw_polyline(
					PackedVector2Array(
						[Vector2(x, 355), Vector2(x, 286), Vector2(x + 72, 286), Vector2(x + 72, 355)]
					),
					amber,
					6,
					true
				)
				for j in 4:
					draw_circle(
						Vector2(x + 72 * (j % 2), 286 + 69 * floor(j * .5)), 7, honey, true, -1, true
					)
			draw_dashed_line(Vector2(660, 355), Vector2(730, 355), cream, 2, 6)
			sprite("arrow", Vector2(800, 322), Vector2.ONE * 32, honey)
			draw_line(Vector2(868, 355), Vector2(940, 355), mint, 6, true)
			glint(Vector2(904, 322), 23)
			lines(
				"You are the ivy. Click between two neighbouring dots.\nThen the wall adds a stone edge.",
				430,
				22,
				body,
				32
			)
			lines(
				"Whoever draws the fourth side claims the brick\nand plays again. Open more than half to win.",
				521,
				22,
				body,
				32,
				honey
			)
			lines(
				"H   Hint      U   Undo      Esc   Pause      F11   Full screen\nUse the arrow keys and Enter to play by keyboard.",
				612,
				18,
				body,
				30,
				mint
			)
			action("Got it", "dismiss", 800, 705, 210, true)
		"menu":
			textline("Paused", 800, 230, 53, title)
			action("Resume", "dismiss", 800, 329, 228, true)
			action("How to play", "help", 800, 423)
			action("Gentle mode   ·   " + ("On" if gentler else "Off"), "gentle", 800, 487)
			textline("In gentle mode the wall leaves more openings.", 800, 530, 17, body, mint)
			action("Restart chapter", "start", 800, 603)
			action("Save and return to title", "title", 800, 674)
		"new":
			textline("Begin again?", 800, 296, 59, title)
			lines("Starting over will replace your saved game.", 405, 22, body, 32)
			action("Begin again", "reset", 800, 540, 239, true)
			action("Cancel", "dismiss", 800, 646)
		"result":
			var won = b.score[1] > b.score[2]
			var tied = b.score[1] == b.score[2]
			var msg = (
				("A little light" if level == 0 else "Within reach")
				if won
				else ("Evenly matched" if tied else "The wall holds")
			)
			textline(msg, 800, 319 if won else 243, 59, title)
			badge("%d OPENED    ·    %d SEALED" % [b.score[1], b.score[2]], 400 if won else 319)
			if won:
				action("Next chapter", "advance", 800, 518, 260, true)
			else:
				lines(
					(
						"You need one more brick to pass."
						if tied
						else "Look for bricks with three sides.\nTaking one gives you another turn."
					),
					406,
					25,
					body,
					38
				)
				action("Try again", "start", 800, 524, 226, true)
				action("Undo last turn", "undo", 800, 612)
				if not gentler:
					action("Retry in gentle mode", "easy", 800, 672)
			action("Return to title", "title", 800, 625 if won else 728)


func command(id):
	controls.clear()
	match id:
		"exit":
			shut_down()
		"sound":
			sound = not sound
			if sound:
				if not music.playing:
					music.play()
				music.stream_paused = false
			else:
				music.stream_paused = true
				effect.stop()
				dew.stop()
			store()
		"begin":
			if save_level == -1:
				intro(0)
			elif route.is_empty():
				intro(save_level)
			else:
				level = save_level
				start_game(route)
		"new":
			dialog = "new"
		"reset":
			intro(0)
		"start":
			start_game()
		"advance":
			intro(level + 1)
		"hint":
			tip = b.choose()
		"undo":
			undo()
		"menu":
			if page == "play" and b.turn:
				dialog = "menu"
		"gentle":
			gentler = not gentler
			store()
		"easy":
			gentler = true
			start_game()
		"help":
			instruction_return = dialog
			dialog = "help"
		"title":
			go("home")
		"watch":
			b = validate(2, completed)
			if b:
				level = 2
				fracture()
				play_fx(2)
				go("ending")
		"dismiss":
			dialog = instruction_return if dialog == "help" else ""

	queue_redraw()


func key_edge(direction):
	if tip == -1:
		for i in b.edges.size():
			if b.edges[i].owner == 0:
				tip = i
				break
		return
	var start = b.edges[tip].mid
	var best = INF
	for i in b.edges.size():
		if b.edges[i].owner:
			continue
		var v = b.edges[i].mid - start
		var cost = v.dot(direction) + abs(v.cross(direction)) * 1.4
		if v.dot(direction) > 0 and cost < best:
			tip = i
			best = cost


func toggle_fullscreen():
	get_window().mode = (
		Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	)


func _input(event):
	if passage >= 0:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			shorten_note()
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
				shorten_note()
			elif event.keycode == KEY_M:
				command("sound")
			elif event.keycode == KEY_F11:
				toggle_fullscreen()
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		mouse = event.position
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for item in controls:
			if item.rect.has_point(mouse):
				command(item.id)
				return
		if page == "play" and not dialog and b.turn == 1:
			play(b.locate(mouse))
	elif event is InputEventKey and event.pressed and not event.echo:
		var key = event.keycode
		if key == KEY_F11:
			toggle_fullscreen()
			return
		if key == KEY_M:
			command("sound")
			return
		if dialog:
			if key == KEY_ESCAPE and dialog != "result":
				command("dismiss")
			if key == KEY_ENTER:
				if dialog == "result":
					command("advance" if b.score[1] > b.score[2] else "start")
				elif dialog == "new":
					command("reset")
				else:
					command("dismiss")
			return
		if page == "play":
			if key == KEY_ESCAPE:
				command("menu")
			elif key == KEY_U:
				undo()
			elif b.turn == 1:
				if key == KEY_H:
					command("hint")
				if key in [KEY_ENTER, KEY_SPACE]:
					play(tip)
				var dirs = {
					KEY_UP: Vector2.UP,
					KEY_DOWN: Vector2.DOWN,
					KEY_RIGHT: Vector2.RIGHT,
					KEY_LEFT: Vector2.LEFT
				}
				if key in dirs:
					key_edge(dirs[key])
		elif key in [KEY_ENTER, KEY_SPACE]:
			if page == "story":
				start_game()
			elif page == "home":
				command("begin")
			elif page == "ending" and last_note_seen:
				go("home")
		elif key == KEY_ESCAPE and page != "home":
			go("home")


var closing = false


func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		shut_down()


func shut_down():
	if closing:
		return
	closing = true
	set_process(false)
	set_process_input(false)
	music.stream_paused = false
	music.stop()
	effect.stop()
	dew.stop()
	dew.stream = null
	music.stream = null
	effect.stream = null
	# Allow the audio mixer to retire active voices before releasing the scene.
	await get_tree().create_timer(.18).timeout
	get_tree().quit()
