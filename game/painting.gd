extends Node2D
## Reusable 1600 by 900 stage. All geometry is in stage coordinates.
const Board = preload("res://board.gd")
const cream = Color("fff0cf")
const honey = Color("ffda97")
const mint = Color("aff4be")
const amber = Color("ffb78e")
const ink = Color("28182e")
const white = Color.WHITE
const inkface = preload("res://assets/Caveat.ttf")
const interface_font = preload("res://assets/Nunito.ttf")
var title = FontVariation.new()
var body = FontVariation.new()
var note = FontVariation.new()


func set_type():
	for spec in [[title, inkface, 655], [note, inkface, 515], [body, interface_font, 580]]:
		spec[0].base_font = spec[1]
		spec[0].variation_opentype = {
			TextServerManager.get_primary_interface().name_to_tag("wght"): float(spec[2])
		}


var b
var now = 0.0
var art = {}
var level = 0
var last = {}
var since = 1.0
var tip = -1
var over = -1
var controls = []
var cycle = 0.0


func load_art():
	for key in [
		"sky",
		"icon",
		"emblem",
		"spark",
		"slab",
		"tower",
		"leaf",
		"leaf2",
		"flower",
		"glow",
		"ivy",
		"stone",
		"on",
		"off",
		"undo",
		"hint",
		"pause",
		"help",
		"arrow",
		"frame"
	]:
		art[key] = load("res://assets/" + key + ".png")
	for kind in 4:
		art["garden" + str(kind)] = load("res://assets/garden%d.png" % kind)
		for n in range(3, 6):
			var key = "edge%d%d" % [n, kind]
			art[key] = load("res://assets/" + key + ".png")
	for part in ["p", "t"]:
		for k in 73:
			art[part + str(k)] = load("res://assets/hand/%s%02d.png" % [part, k])
	art["sleeve"] = load("res://assets/hand/sleeve.png")


func ramp(x, a, d):
	var v = clampf((x - a) / d, 0, 1)
	return v * v * (3 - 2 * v)


func sprite(key, p, size, col = white):
	draw_texture_rect(art[key], Rect2(p - size * .5, size), false, col)


func halo(p, r, col):
	sprite("glow", p, Vector2.ONE * r * 2, col)


func glint(p, r, col = honey):
	sprite("spark", p, Vector2.ONE * r * 2, col)


func textline(s, x, y, sz, font = null, col = cream, shadow = true):
	if font == null:
		font = body
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var pos = Vector2(round(x - w * .5), round(y + (font.get_ascent(sz) - font.get_descent(sz)) * .5))
	if shadow:
		draw_string_outline(
			font,
			pos + Vector2(0, 2),
			s,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			sz,
			4,
			Color(.05, .02, .12, col.a * .25)
		)
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func lines(s, y, sz, font, dy, color = cream):
	var rows = s.split("\n")
	for i in rows.size():
		textline(rows[i], 800, y + dy * (i - (rows.size() - 1) * .5), sz, font, color)


func badge(s, y, op = 1.0):
	var d = body.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x / 2 + 22
	textline(s, 800, y, 20, body, Color(honey, op))
	for sign_x in [-1, 1]:
		draw_line(
			Vector2(800 + d * sign_x, y),
			Vector2(800 + (d + 68) * sign_x, y),
			Color(honey, .48 * op),
			1.4,
			true
		)


func haze(y, height, top, bottom):
	var pts = PackedVector2Array(
		[Vector2(0, y), Vector2(1600, y), Vector2(1600, y + height), Vector2(0, y + height)]
	)
	draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


func backdrop(which):
	var brightness = 1.0 if which == "home" else [1.0, .85, .73][level]
	if which == "ending":
		brightness = lerpf(.73, 1.0, ramp(cycle, .5, 2.2))
	sprite("sky", Vector2(800, 450), Vector2(1600, 900), Color(brightness, brightness, brightness))
	var shade = Color("0d091f")
	haze(545, 355, Color(shade, 0), Color(shade, .82 if which in ["play", "ending"] else .38))
	if which == "story":
		draw_rect(Rect2(0, 0, 1600, 900), Color(shade, .38))
		halo(Vector2(800, 454), 640, Color(shade, .91))
	elif which == "home":
		halo(Vector2(800, 410), 491, Color(shade, .34))
	for i in 62:
		var p = Vector2(
			fposmod(i * 371.63, 1600) + cos(i + now * .28) * 20,
			fposmod(i * 173.827, 900) + sin(i * 4 + now * .41) * 18
		)
		var k = .45 + .4 * sin(now * 1.43 + i * 32.38)
		halo(p, 7 + i % 11, Color(honey, .38 * k))
		draw_circle(p, .9 + i % 3 * .48, Color(honey, k), true, -1, true)


func show_edge(i, alpha, plain = false):
	if alpha < .005:
		return
	var e = b.edges[i]
	var choice = e.owner
	if not choice and not plain and b.turn == 1:
		if i == tip:
			choice = 3
		elif i == over:
			choice = 1
			alpha *= .72
	var portion = 1.0
	if not plain and last and i == last.id:
		portion = ramp(since, 0, .23)
	if portion < .001:
		return
	var key = "edge%d%d" % [b.n, choice]
	var tex = art[key]
	var h = 80 * b.pitch / (816.0 / (b.n - 1))
	draw_set_transform(e.p, e.axis.angle())
	draw_texture_rect_region(
		tex,
		Rect2(0, -h * .5, b.pitch * portion, h),
		Rect2(0, 0, tex.get_width() * portion, tex.get_height()),
		Color(white, alpha)
	)
	draw_set_transform(Vector2.ZERO)
	if choice == 3:
		halo(e.mid, 55, Color(honey, .47))
		glint(e.mid, 19 + sin(now * 4) * 3)


func junctions(opacity):
	if opacity <= 0:
		return
	for x in b.n:
		for y in b.n:
			var p = b.point(x, y)
			draw_circle(p, 12, Color(ink, opacity), true, -1, true)
			draw_circle(p, 9.9, Color("bf8c54", opacity), true, -1, true)
			draw_circle(p, 8.2, Color(honey, opacity), true, -1, true)
			draw_circle(p - Vector2(1, 1), 6, Color("fffde3", opacity), true, -1, true)


func tile(i):
	var who = b.cells[i].owner
	if who == 1:
		return "garden" + str(i % 4)
	return "tower" if who == 2 else "slab"


func board_view():
	sprite("frame", Vector2(800, 447), Vector2.ONE * 612.75)
	var size = b.pitch - 17.2
	for i in b.cells.size():
		var cell = b.cells[i]
		var p = cell.center
		var a = ramp(since, .12, .54) if last and i in last.taken else 1.0
		sprite(tile(i), p, Vector2.ONE * size)
		if cell.owner == 1:
			glint(p, size * (.16 + .024 * sin(now * 2 + i)), Color("fff8c5"))
			if a < 1:
				draw_set_transform(p + Vector2.DOWN * size * .35 * a, .21 * a)
				sprite("slab", Vector2.ZERO, Vector2.ONE * size * (1 - .22 * a), Color(white, 1 - a))
				draw_set_transform(Vector2.ZERO)
		if a < 1:
			for j in 14:
				glint(p + Vector2.from_angle(2.4 * j) * size * (.09 + a * .56), 10 * sin(PI * a))
	for i in b.edges.size():
		show_edge(i, 1)
	junctions(1)
	if last and last.taken.size() == 2 and since < 1.05:
		textline(
			"Two bricks opened!" if last.player == 1 else "Two bricks sealed",
			800,
			438 - 40 * since,
			46,
			title,
			Color(cream, 1 - ramp(since, .62, .43))
		)
