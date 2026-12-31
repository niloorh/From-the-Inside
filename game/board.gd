extends RefCounted
## Grid indices use the same order as Ai.moves in the supplied player.py.
var n: int
var pitch: float
var edges = []
var cells = []
var moves = []
var score = [0, 0, 0]
var turn = 1


func _init(size: int):
	n = size
	pitch = 500.0 / (n - 1)
	for y in n - 1:
		for x in n - 1:
			cells.append({"center": point(x + 0.5, y + 0.5), "sides": 0, "owner": 0})
	for x in n:
		for y in n:
			if x < n - 1:
				add_edge(x, y, Vector2.RIGHT)
			if y < n - 1:
				add_edge(x, y, Vector2.DOWN)


func point(x, y):
	return Vector2(550, 197) + Vector2(x, y) * pitch


func add_edge(x, y, axis):
	var a = []
	if x < n - 1 and y < n - 1:
		a.append(y * (n - 1) + x)
	if axis == Vector2.RIGHT and y > 0:
		a.append((y - 1) * (n - 1) + x)
	if axis == Vector2.DOWN and x > 0:
		a.append(y * (n - 1) + x - 1)
	edges.append(
		{"p": point(x, y), "axis": axis, "mid": point(x, y) + axis * pitch * .5, "adj": a, "owner": 0}
	)


func play(i):
	if turn == 0 or i < 0 or i >= edges.size() or edges[i].owner != 0:
		return null
	var player = turn
	edges[i].owner = player
	var taken = []
	moves.append(i)
	for k in edges[i].adj:
		cells[k].sides += 1
		if cells[k].sides == 4:
			taken.append(k)
			cells[k].owner = player
			score[player] += 1
	if moves.size() == edges.size():
		turn = 0
	elif taken.is_empty():
		turn = 3 - turn
	return {"player": player, "taken": taken, "id": i}


func undo():
	while moves:
		var id = moves.pop_back()
		var e = edges[id]
		for k in e.adj:
			var cell = cells[k]
			if cell.owner > 0:
				score[cell.owner] -= 1
			cell.sides -= 1
			cell.owner = 0
		turn = e.owner
		e.owner = 0
		if turn == 1:
			break


func value(i):
	var points = 0
	var cost = 0
	for k in edges[i].adj:
		if cells[k].sides == 3:
			points += 1
		elif cells[k].sides == 2:
			cost += 1
	return points if points else -cost


func choose(mercy = 0.0):
	var available = []
	var near = []
	for i in edges.size():
		if edges[i].owner:
			continue
		available.append(i)
		for j in edges[i].adj:
			if cells[j].sides > 0:
				near.append(i)
				break
	if not available:
		return -1
	if moves.size() <= 1 or randf() < mercy:
		return available.pick_random()
	var pool = near if moves.size() * 3 < edges.size() and near else available
	var best = -10
	var tied = []
	for i in pool:
		var v = value(i)
		if v > best:
			best = v
			tied.clear()
		if v == best:
			tied.append(i)
	return tied.pick_random()


func locate(p):
	for i in edges.size():
		var e = edges[i]
		var delta = (p - e.p) / pitch
		var along = delta.dot(e.axis)
		if along > .105 and along < .895 and abs(delta.cross(e.axis)) < .21:
			return i if e.owner == 0 else -1
	return -1
