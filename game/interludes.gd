extends "res://ending.gd"
## One continuous shoot seen at six times. The camera recentres between
## passages, while each leaf keeps its location on the stem.
const PASSAGES = [
	[
		"I laid the first brick the day I stopped answering the door.",
		"By spring, I could barely see the sky."
	],
	["The first brick fell into my room.", "In the morning, I found a leaf on my pillow."],
	[
		"Every morning I added another row.",
		"Every evening I leaned over the edge to see how far you’d climbed."
	],
	["I should have filled the gaps.", "Instead, I left a saucer of water on the sill."],
	[
		"Last night the frost came.",
		"I spent an hour on my side of the wall, warming a single leaf between my hands."
	],
	["I thought you would eventually stop growing.", "I never thought I would be the one to let you in."]
]
const LENGTHS = [0.0, 187.0, 323.0, 459.0, 595.0, 731.0, 867.0]
const VEIL_IN = .78
const VEIL_OUT = .92
const CUE_START = .54
const DURATION = [9.65, 9.15, 10.20, 9.15, 10.65, 9.85]
const INK_BLACK = Color("000000")

var passage = -1
var elapsed = 0.0
var skip_at = -1.0
var last_note_seen = false
var dew = AudioStreamPlayer.new()


func begin_note(index):
	passage = index
	elapsed = 0.0
	skip_at = -1.0
	controls.clear()
	over = -1
	queue_redraw()


func shorten_note():
	if skip_at < 0 and elapsed < DURATION[passage] - 1.95:
		# Keep the underlying screen switch hidden even on an early click.
		skip_at = maxf(VEIL_IN, elapsed)


func note_duration():
	if skip_at >= 0:
		return minf(DURATION[passage], skip_at + .85)
	return DURATION[passage]


func veil(t):
	var d = note_duration()
	var release = VEIL_OUT if skip_at < 0 else .49
	return ramp(t, 0, VEIL_IN) * (1.0 - ramp(t, d - release, release))


func dew_pitch():
	return [1.0, .94, 1.04, .97, .91, 1.0][passage]


func tendril(u: float, end: float, t: float) -> Vector2:
	# The pale growing tip traces this same path as it unfolds.
	var y = 574.0 - 20 * sin(u * .021) + 10 * sin(.043 * u + .4)
	y += 4.0 * sin(t * .93 - u * .009) - 11.0 * u / end
	return Vector2(800 - end * .5 + u, y)


func ivy_leaf(at_point: Vector2, direction: float, length: float, warm: bool):
	if length < 1:
		return
	var stalk = Vector2.from_angle(direction)
	var attach = at_point + stalk * length * .25
	var leaf_tint = Color("bbeab9") if warm else Color("8cbaa7")
	draw_line(at_point, attach, Color("779358"), clampf(length * .05, .2, 2.1), true)
	draw_set_transform(attach, direction)
	sprite(
		"leaf" if warm else "leaf2", Vector2(length * .46, 0), Vector2(length, .85 * length), leaf_tint
	)
	draw_set_transform(Vector2.ZERO)


func curl(at_point, angle, extent):
	if extent < .06:
		return
	var pts = PackedVector2Array()
	for i in 25:
		var u = i / 24.0 * extent
		var p = Vector2(30 * u + 19 * sin(6 * u), 16 * sin(4.7 * u) + 23 * u)
		pts.append(at_point + p.rotated(angle))
	draw_polyline(pts, Color("91b285"), 1.35, true)


func grow_ivy(t):
	var end = LENGTHS[passage + 1]
	var progress = ramp(t, .95, DURATION[passage] - 2.77)
	var reach = lerpf(LENGTHS[passage], end, progress)
	var light = tendril(reach, end, t)
	var pulse = .52 + .48 * sin(t * 2.6)
	var prev = tendril(0, end, t)
	halo(Vector2(800, 568), maxf(180, end * .51), Color("1023194a"))
	for k in range(1, ceili(reach / 4.0) + 1):
		var u = minf(4.0 * k, reach)
		var p = tendril(u, end, t)
		var strength = ramp(reach - u, -7, 58)
		var width = 1.9 + 2.8 * strength
		draw_line(prev, p, Color("577149"), width, true)
		draw_circle(p, width * .50, Color("577149"), true, -1, true)
		draw_line(prev + Vector2.UP, p + Vector2.UP, Color("bbd38d"), 1.3, true)
		prev = p
	var sprigs = [27, 78, 128, 192, 248, 305, 365, 424, 480, 542, 599, 666, 719, 778, 822]
	for i in sprigs.size():
		var u = float(sprigs[i])
		if u > reach:
			break
		var p = tendril(u, end, t)
		var open = ramp(reach - u, 0, 49)
		var a = [-2.25, 1.22, -1.12, 2.1, -1.62, 1.23][i % 6]
		a += .075 * sin(t * 1.75 + i * .8) + (1.0 - open) * .57
		var size = open * (40 + 15 * sin(1.4 + i * 2.5))
		ivy_leaf(p, a, size, i % 2 == 0)
		if i % 4 == 1:
			curl(p, a - 2.35, open)
		if i % 3 == 0:
			ivy_leaf(p, a + 2.7, open * 22, false)
	# The last point of light leaves a small pale bloom in its place.
	var flower = ramp(progress, .77, .23) if passage == 5 else 0.0
	if flower > 0:
		sprite("flower", light + Vector2(-18, -17) * flower, Vector2.ONE * 48 * flower, Color("fff1d6"))
	halo(light, 95 + 11 * pulse, Color(1, .58, .19, .48))
	halo(light, 33 + 7 * pulse, Color(1, .79, .33, .88))
	halo(light, 12, Color(1, .95, .63, .9))
	draw_circle(light, 4.4 + 1.2 * pulse, Color("fffce4"), true, -1, true)


func draw_note():
	var t = elapsed
	draw_rect(Rect2(0, 0, 1600, 900), Color(INK_BLACK, veil(t)))
	if t < VEIL_IN:
		return
	var done = note_duration()
	var visible = ramp(t, .8, .82) * (1.0 - ramp(t, done - 1.95, .96))
	if skip_at >= 0:
		visible *= 1.0 - ramp(t, skip_at, .33)
	if visible <= .0001:
		return
	grow_ivy(t)
	var text = PASSAGES[passage]
	var second = text[1]
	if passage == 4:
		second = second.replace("wall, ", "wall,\n")
	var size = 48
	var y = 334 if passage == 4 else 360
	textline(text[0], 800, y, size, note, Color("fff1d5", ramp(t, 1.11, .94)), false)
	var shade = Color("fff1d5", ramp(t, 2.43, 1.08))
	var line_y = y + 64
	for row in second.split("\n"):
		textline(row, 800, line_y, size, note, shade, false)
		line_y += 58
	# Fade the text, plant and light together, preserving their soft edges.
	draw_rect(Rect2(0, 0, 1600, 900), Color(INK_BLACK, 1.0 - visible))
