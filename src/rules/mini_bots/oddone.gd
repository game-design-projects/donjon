## Odd one's bot: the shortest way to the odd one by the aisles, round every other shape. Its slip (the WATCH card's mistake) walks
## onto the nearest of the others.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
static var _memo := {}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("shapes") or mem.won:
		return ""
	var id := "%s|%d|%s" % [run.soul, mem.odd, str(mem.shapes)]
	if not _memo.has(id):
		_memo[id] = _first(run, [mem.odd], mem.shapes.filter(func(k): return k != mem.odd))
	return _memo[id]


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("shapes") or mem.won:
		return ""
	var others: Array = mem.shapes.filter(func(k): return k != mem.odd)
	if others.is_empty():
		return ""
	return _first(run, others, [mem.odd])


## The first step of the shortest way to any square of `goals`, never across a square of `shut`.
static func _first(run, goals: Array, shut: Array) -> String:
	var from: Vector2i = run.soul
	var seen := {from: ""}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in NAMES:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y) or seen.has(n) or shut.has(Dodge.index(n.x, n.y)):
				continue
			seen[n] = seen[c] if c != from else NAMES[d]
			if goals.has(Dodge.index(n.x, n.y)):
				return seen[n]
			queue.append(n)
	return ""
