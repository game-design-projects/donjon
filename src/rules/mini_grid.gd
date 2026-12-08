## The 7x7 box as the monster games' rules and bots walk it: which squares are free, and the first key of a shortest walk round
## whatever is in the way. Cells are Vector2i; a set of cells is a Dictionary with the cells as keys.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")

const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


## Whether `c` is in the box and not in `walls`.
static func open(c: Vector2i, walls: Dictionary) -> bool:
	return Dodge.in_box(c.x, c.y) and not walls.has(c)


## `run.blocked` (square indexes) as a set of cells.
static func walls_of(run) -> Dictionary:
	var out := {}
	for k in run.blocked:
		out[Vector2i(int(k) % Dodge.COLS, int(k) / Dodge.COLS)] = true
	return out


## The square index of a cell.
static func idx(c: Vector2i) -> int:
	return Dodge.index(c.x, c.y)


## The first key of a shortest walk from `from` to any cell of `goals` round `walls` ("" when it is already on one, or none can
## be reached). A goal may be a wall's cell (it is where the walk ends).
static func first_key(from: Vector2i, goals: Dictionary, walls: Dictionary) -> String:
	if goals.has(from):
		return ""
	var first := {from: ""}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in DIRS:
			var n: Vector2i = c + d
			if first.has(n) or not Dodge.in_box(n.x, n.y):
				continue
			if walls.has(n) and not goals.has(n):
				continue
			var key: String = first[c] if first[c] != "" else NAMES[d]
			first[n] = key
			if goals.has(n):
				return key
			queue.append(n)
	return ""


## Steps from `from` to the nearest cell of `goals` round `walls`, or -1.
static func steps(from: Vector2i, goals: Dictionary, walls: Dictionary) -> int:
	if goals.has(from):
		return 0
	var seen := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in DIRS:
			var n: Vector2i = c + d
			if seen.has(n) or not Dodge.in_box(n.x, n.y):
				continue
			if walls.has(n) and not goals.has(n):
				continue
			seen[n] = int(seen[c]) + 1
			if goals.has(n):
				return seen[n]
			queue.append(n)
	return -1
