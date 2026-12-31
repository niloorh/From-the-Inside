extends "res://painting.gd"
## The finale runs on the winning position. Time and geometry are shared
## by the pieces, the living shoot, the wrist and the two sets of fingers.
var shards = []
var root = Vector2(550, 590)
var delays = []
var dissolve = []
var touch = Vector2(800, 436)


func fracture():
	shards.clear()
	delays.clear()
	dissolve.clear()
	var rng = RandomNumberGenerator.new()
	rng.seed = 2729
	var best = INF
	for i in b.edges.size():
		var e = b.edges[i]
		var dist = e.mid.distance_to(Vector2(550, 597))
		if e.owner == 1 and dist < best:
			best = dist
			root = e.mid
	for i in b.edges.size():
		dissolve.append(.85 + b.edges[i].mid.distance_to(root) * .0016)
	for i in b.cells.size():
		var center = b.cells[i].center
		var delay = .38 + root.distance_to(center) * .00172 + rng.randf_range(0, .16)
		delays.append(delay)
		var radius = (b.pitch - 17.2) / 2.0
		var hit = Vector2(rng.randf_range(-15, 15), rng.randf_range(-15, 15))
		# Adjacent pieces share the exact same three vertices along each fracture.
		var seam = []
		for side in 4:
			for u in [-radius, rng.randf_range(-radius * .36, radius * .36)]:
				var outer = Vector2(u, -radius).rotated(PI * .5 * side)
				var mid = (
					hit.lerp(outer, .52)
					+ (outer - hit).normalized().orthogonal() * rng.randf_range(-5, 5)
				)
				seam.append([mid, outer])
		for j in 8:
			var left = seam[j]
			var right = seam[(j + 1) % 8]
			var centroid = (hit + left[1] + right[1]) / 3
			var poly = PackedVector2Array()
			var uv = PackedVector2Array()
			for p in [hit, left[0], left[1], right[1], right[0]]:
				poly.append(p - centroid)
				uv.append(p / (2 * radius) + Vector2(.5, .5))
			var v = (
				(centroid - hit).normalized() * rng.randf_range(80, 220)
				+ Vector2(0, -rng.randf_range(48, 182))
			)
			shards.append(
				{
					"i": i,
					"p": center + centroid,
					"v": v,
					"spin": rng.randf_range(-5.8, 5.8),
					"poly": poly,
					"uv": uv,
					"mass": rng.randf_range(.91, 1.11)
				}
			)


func pieces(t):
	var frame_fade = 1 - ramp(t, .55, .84)
	if frame_fade > 0:
		sprite("frame", Vector2(800, 447), Vector2.ONE * 612.75, Color(white, frame_fade))
	for i in b.cells.size():
		var p = b.cells[i].center
		var age = t - delays[i]
		if age <= 0:
			sprite(tile(i), p, Vector2.ONE * (b.pitch - 17.2))
		if age > -.12 and age < .68:
			var intensity = sin(PI * (age + .12) / .8)
			halo(p, 124, Color(honey, .58 * intensity))
			for j in 11:
				var v = Vector2.from_angle(j * 2.39 + i) * max(0, age) * (103 + 13 * j)
				glint(p + v + Vector2.DOWN * 100 * age * age, 8 * intensity)
	for s in shards:
		var dt = t - delays[s.i]
		if dt < -.25 or dt > 1.67:
			continue
		var crack = PackedVector2Array([s.poly[0], s.poly[1], s.poly[2]])
		if dt < 0:
			crack[2] = crack[1].lerp(crack[2], ramp(dt, -.13, .13))
			crack[1] = crack[0].lerp(crack[1], ramp(dt, -.25, .12))
			if dt < -.13:
				crack[2] = crack[1]
			draw_set_transform(s.p)
			draw_polyline(crack, Color("fff0b3"), 2.0, true)
		else:
			var pos = s.p + s.v * dt + Vector2.DOWN * 742 * dt * dt * s.mass
			if pos.y > 1000:
				continue
			var a = 1 - ramp(dt, .53, .66)
			if b.cells[s.i].owner == 1:
				a *= 1 - ramp(dt, .045, .42)
			draw_set_transform(pos, dt * s.spin, Vector2(1.0, 1.0 - .4 * sin(dt * 4.3)))
			draw_polygon(s.poly, PackedColorArray([Color(white, a)]), s.uv, art[tile(s.i)])
			draw_polyline(crack, Color(honey, .9 * a), 1.65, true)
		draw_set_transform(Vector2.ZERO)
	for i in b.edges.size():
		var e = b.edges[i]
		var a = (
			1 - ramp(t, dissolve[i] if e.owner == 1 else dissolve[i] - .53, .82 if e.owner == 1 else .43)
		)
		if e.owner == 1 and e.mid == root:
			a = 1 - ramp(t, 1.9, .8)
		show_edge(i, a, true)
	junctions(1 - ramp(t, .74, .91))


func vine_leaf(p, angle, length, lit):
	if length < 1:
		return
	draw_set_transform(p, angle)
	sprite("leaf" if lit else "leaf2", Vector2(.47 * length, 0), Vector2(length, .85 * length))
	draw_set_transform(Vector2.ZERO)


func segment(path, p0, p1, p2, p3):
	for i in range(1, 29):
		path.append(p0.bezier_interpolate(p1, p2, p3, i / 28.0))


func stem(path, fraction, size):
	if fraction < .01:
		return
	var cut = clampf(fraction, 0, 1) * (path.size() - 1)
	var pts = PackedVector2Array(path.slice(0, 1 + int(cut)))
	if cut < int(path.size() - 1):
		pts.append(path[int(cut)].lerp(path[1 + int(cut)], fmod(cut, 1.0)))
	if pts.size() <= 1:
		return
	draw_polyline(pts, Color("254338"), size + 2, true)
	draw_polyline(pts, Color("74ab5f"), size, true)
	for i in pts.size():
		pts[i].y -= size * .21
	draw_polyline(pts, Color("d4ed95"), size * .29, true)


func shoot(t, tip_point, lift):
	# The vine grows from a real player-owned edge. Its end follows the fingertips.
	var sw = sin(t * 1.7) * 6
	var base = root.lerp(Vector2(358, 583), ramp(t, 1.36, 2.74))
	var low = [base]
	var foot = Vector2(205, 954)
	segment(low, base, base + Vector2(-62, 91), Vector2(182, 717 + sw), foot)
	stem(low, ramp(t, .46, 1.43), 14)
	for j in range(3, 28, 5):
		vine_leaf(
			low[j],
			(2.99 if j % 2 else 1.15) + .077 * sin(j + 2 * t),
			(62 + j * 1.8) * ramp(t, .5 + j * .042, .54),
			j % 2 == 1
		)
	var path = [base]
	var elbow = Vector2(548 + sw, 463) - lift * .29
	var bend = Vector2(695, 418) - lift * .75
	segment(path, base, base + Vector2(48, -96), elbow + Vector2(-83, 28), elbow)
	segment(path, elbow, Vector2(644 + sw, 437) - lift * .52, bend - Vector2(64, 23), bend)
	segment(path, bend, bend + Vector2(48, 17), tip_point - Vector2(38, 0), tip_point + Vector2(9, 1))
	var progress = ramp(t, .73, 2.48)
	stem(path, progress, 8.5)
	# A small tapered tip beyond the point where the pads touch.
	if progress > .99:
		var tendril = tip_point + Vector2(8, 1)
		var grow = ramp(t, 3.11, .47)
		var prev = tendril
		for k in range(1, 13):
			var u = grow * k / 12.0
			var tip = (
				tendril
				+ Vector2.ZERO.bezier_interpolate(
					Vector2(12, 0), Vector2(19, -4), Vector2(25, -11 + sw * .27), u
				)
			)
			draw_line(prev, tip, Color("99ce76"), 7.8 - 6.6 * u, true)
			draw_circle(tip, 3.9 - 3.3 * u, Color("99ce76"), true, -1, true)
			prev = tip
	for i in [3, 9, 16, 22, 29, 36, 43, 51, 59, 67, 73]:
		var a = (i * .21 + 1.32) if i < 14 else (1.07 if i % 2 == 0 else -1.98)
		if i == 16:
			a = -2.37
		if i == 22:
			a = 1.27
		if i == 29:
			a = -1.76
		if i == 36:
			a = 1.23
		if i == 43:
			a = -1.95
		if i == 51:
			a = 1.07
		if i == 59:
			a = -1.02
		if i == 67:
			a = .97
		if i == 73:
			a = -1.3
		var growth = ramp(progress, i / 84.0, .16)
		vine_leaf(path[i], a + .062 * sin(t * 2 + i), growth * (74 - i * .69), i % 3 == 2)
	var bloom = ramp(t, 5.51, 1.0)
	var flower_pos = path[50] + Vector2(1, -44 * bloom)
	if bloom > 0:
		draw_line(path[50], flower_pos, Color("b8d983"), 4, true)
		halo(flower_pos, 105 * bloom, Color("ffb6639b"))
		for j in 6:
			var vec = Vector2.from_angle(j * TAU / 6.0 + t * .05)
			var s = ramp(t, 5.64 + .065 * j, .72)
			draw_set_transform(flower_pos + vec * 16 * s, vec.angle(), Vector2(1, .61))
			draw_circle(Vector2.ZERO, 17 * s, Color("fa91ad"), true, -1, true)
			draw_circle(Vector2(3, 0), 13 * s, Color("ffd7bd"), true, -1, true)
			draw_set_transform(Vector2.ZERO)
		glint(flower_pos, 21 * bloom, cream)
	if progress < 1 and progress > .01:
		var head = path[int(progress * (path.size() - 1))]
		halo(head, 69, Color("d4ff8188"))
		glint(head, 21)
	for i in [13, 24, 35, 46, 61]:
		var g = ramp(t, 5.9 + (60 - i) * .018, .51)
		if g:
			sprite("flower", path[i], Vector2.ONE * 27 * g)


func draw_hand(layer, anchor, rotation, frame):
	# The fingers are joint-driven cels. The wrist uses one transform
	# for both layers, so the pads stay together when the shoot lifts.
	draw_set_transform(anchor, rotation, Vector2.ONE * .745)
	if layer == 0:
		draw_texture(art["p" + str(frame)], Vector2(-144, -235))
		draw_texture(art["sleeve"], Vector2(297, -260))
	else:
		draw_texture(art["t" + str(frame)], Vector2(-62, -39))
	draw_set_transform(Vector2.ZERO)


func ending():
	var t = cycle
	if t < 3.45:
		pieces(t)
	# Approach along a shallow arc. Let the thumb settle first, then
	# close the index finger. Pause at contact before moving the stem.
	var arrive = ramp(t, 1.95, 2.62)
	var grip = ramp(t, 3.87, 1.33)
	var settle = ramp(t, 4.52, .65)
	var lift_t = ramp(t, 5.52, 1.62)
	var breath = sin((t - 7.14) * 1.43)
	var lift = Vector2(-20, 51 + breath * 3.0) * lift_t
	var target = touch - lift
	var approach = Vector2(894, 168) * (1 - arrive) + Vector2(-23, 62) * sin(PI * arrive)
	var pivot = target + approach + Vector2(6.3, 2.6) * (1 - settle)
	var readiness = ramp(t, 2.63, 1.24)
	var theta = (
		.38 - .35 * (1 - ramp(t, 2.51, 1.75)) - .041 * settle + .076 * lift_t + .007 * breath * lift_t
	)
	var frame = int(round(24 * readiness + grip * 48))
	if arrive > 0:
		draw_hand(0, pivot, theta, frame)
	shoot(t, target, lift)
	if arrive > 0:
		draw_hand(1, pivot, theta, frame)
	if t > 4.95:
		var light = ramp(t, 4.95, .54)
		halo(target, 86, Color(1, .74, .36, light * (.48 + .1 * sin(t * 3))))
		glint(target, light * (7.1 + 1.7 * sin(t * 2)), cream)
		for i in 23:
			var dt = fmod(t - 4.95 + i * .55, 3.2)
			var p = (
				target + Vector2.from_angle(2.4 * i) * dt * (22 + i) + Vector2(-41 * dt, -10 * dt * dt)
			)
			glint(p, (2 + i % 6) * sin(dt / 3.2 * PI) * light)
